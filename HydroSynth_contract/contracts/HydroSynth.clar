;; title: HydroSynth
;; version: 1.0.0
;; summary: Freshwater scarcity derivative platform
;; description: Tokenizes water treatment technology adoption, groundwater management
;;              efficiency, and hydration security infrastructure development

;; traits
;;

;; token definitions
(define-fungible-token hydro-token)
(define-non-fungible-token water-derivative uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-DERIVATIVE-NOT-FOUND (err u103))
(define-constant ERR-DERIVATIVE-EXPIRED (err u104))
(define-constant ERR-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-PARAMETERS (err u106))
(define-constant ERR-PROJECT-NOT-FOUND (err u107))
(define-constant ERR-TRANSFER-FAILED (err u108))

;; Derivative types
(define-constant DERIVATIVE-TYPE-TREATMENT u1)    ;; Water treatment technology
(define-constant DERIVATIVE-TYPE-GROUNDWATER u2)  ;; Groundwater management
(define-constant DERIVATIVE-TYPE-INFRASTRUCTURE u3) ;; Hydration security infrastructure

;; data vars
(define-data-var derivative-nonce uint u0)
(define-data-var project-nonce uint u0)
(define-data-var total-staked uint u0)
(define-data-var platform-fee-rate uint u25) ;; 0.25% fee (basis points / 100)

;; data maps

;; Water derivative structure
(define-map derivatives
    uint
    {
        owner: principal,
        derivative-type: uint,
        underlying-project-id: uint,
        strike-value: uint,
        notional-amount: uint,
        expiry-block: uint,
        is-call: bool,
        is-exercised: bool,
        created-at: uint
    }
)

;; Water infrastructure projects
(define-map water-projects
    uint
    {
        name: (string-ascii 64),
        project-type: uint,
        location-hash: (buff 32),
        efficiency-score: uint,
        capacity-liters: uint,
        registered-by: principal,
        verified: bool,
        active: bool
    }
)

;; User positions and staking
(define-map user-stakes
    principal
    {
        staked-amount: uint,
        stake-block: uint,
        rewards-claimed: uint
    }
)

;; Project efficiency metrics (oracle-fed data)
(define-map project-metrics
    uint
    {
        current-efficiency: uint,
        water-saved-liters: uint,
        last-updated: uint,
        oracle-signature: (buff 65)
    }
)

;; Authorized oracles for price feeds
(define-map authorized-oracles principal bool)

;; public functions

;; Initialize contract and mint initial supply
(define-public (initialize (initial-supply uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> initial-supply u0) ERR-INVALID-AMOUNT)
        (try! (ft-mint? hydro-token initial-supply CONTRACT-OWNER))
        (ok true)
    )
)

;; Register a new water infrastructure project
(define-public (register-project
    (name (string-ascii 64))
    (project-type uint)
    (location-hash (buff 32))
    (capacity-liters uint))
    (let
        (
            (project-id (+ (var-get project-nonce) u1))
        )
        (asserts! (or (is-eq project-type DERIVATIVE-TYPE-TREATMENT)
                     (is-eq project-type DERIVATIVE-TYPE-GROUNDWATER)
                     (is-eq project-type DERIVATIVE-TYPE-INFRASTRUCTURE))
                 ERR-INVALID-PARAMETERS)
        (asserts! (> capacity-liters u0) ERR-INVALID-PARAMETERS)

        (map-set water-projects project-id {
            name: name,
            project-type: project-type,
            location-hash: location-hash,
            efficiency-score: u0,
            capacity-liters: capacity-liters,
            registered-by: tx-sender,
            verified: false,
            active: true
        })

        (var-set project-nonce project-id)
        (ok project-id)
    )
)

;; Create a water derivative contract
(define-public (create-derivative
    (derivative-type uint)
    (underlying-project-id uint)
    (strike-value uint)
    (notional-amount uint)
    (blocks-until-expiry uint)
    (is-call bool))
    (let
        (
            (derivative-id (+ (var-get derivative-nonce) u1))
            (project (unwrap! (map-get? water-projects underlying-project-id) ERR-PROJECT-NOT-FOUND))
            (fee (/ (* notional-amount (var-get platform-fee-rate)) u10000))
        )
        ;; Validate inputs
        (asserts! (get active project) ERR-PROJECT-NOT-FOUND)
        (asserts! (> notional-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> blocks-until-expiry u0) ERR-INVALID-PARAMETERS)

        ;; Transfer fee
        (try! (ft-transfer? hydro-token fee tx-sender CONTRACT-OWNER))

        ;; Mint derivative NFT
        (try! (nft-mint? water-derivative derivative-id tx-sender))

        ;; Store derivative data
        (map-set derivatives derivative-id {
            owner: tx-sender,
            derivative-type: derivative-type,
            underlying-project-id: underlying-project-id,
            strike-value: strike-value,
            notional-amount: notional-amount,
            expiry-block: (+ stacks-block-height blocks-until-expiry),
            is-call: is-call,
            is-exercised: false,
            created-at: stacks-block-height
        })

        (var-set derivative-nonce derivative-id)
        (ok derivative-id)
    )
)

;; Exercise a derivative
(define-public (exercise-derivative (derivative-id uint))
    (let
        (
            (derivative (unwrap! (map-get? derivatives derivative-id) ERR-DERIVATIVE-NOT-FOUND))
            (metrics (unwrap! (map-get? project-metrics (get underlying-project-id derivative)) ERR-PROJECT-NOT-FOUND))
            (current-value (get current-efficiency metrics))
            (strike (get strike-value derivative))
            (notional (get notional-amount derivative))
        )
        ;; Validate ownership and status
        (asserts! (is-eq (get owner derivative) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-exercised derivative)) ERR-DERIVATIVE-EXPIRED)
        (asserts! (<= stacks-block-height (get expiry-block derivative)) ERR-DERIVATIVE-EXPIRED)

        ;; Check if in-the-money
        (asserts! (if (get is-call derivative)
                     (> current-value strike)
                     (< current-value strike))
                 ERR-INVALID-PARAMETERS)

        ;; Calculate payout
        (let
            (
                (payout (if (get is-call derivative)
                           (/ (* (- current-value strike) notional) u100)
                           (/ (* (- strike current-value) notional) u100)))
            )
            ;; Mark as exercised
            (map-set derivatives derivative-id (merge derivative { is-exercised: true }))

            ;; Transfer payout
            (try! (ft-mint? hydro-token payout tx-sender))
            (ok payout)
        )
    )
)

;; Stake HYDRO tokens
(define-public (stake-tokens (amount uint))
    (let
        (
            (current-stake (default-to
                { staked-amount: u0, stake-block: u0, rewards-claimed: u0 }
                (map-get? user-stakes tx-sender)))
        )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Transfer tokens to contract
        (try! (ft-transfer? hydro-token amount tx-sender (as-contract tx-sender)))

        ;; Update stake record
        (map-set user-stakes tx-sender {
            staked-amount: (+ (get staked-amount current-stake) amount),
            stake-block: stacks-block-height,
            rewards-claimed: (get rewards-claimed current-stake)
        })

        ;; Update total staked
        (var-set total-staked (+ (var-get total-staked) amount))
        (ok true)
    )
)

;; Unstake HYDRO tokens
(define-public (unstake-tokens (amount uint))
    (let
        (
            (current-stake (unwrap! (map-get? user-stakes tx-sender) ERR-INSUFFICIENT-BALANCE))
        )
        (asserts! (>= (get staked-amount current-stake) amount) ERR-INSUFFICIENT-BALANCE)

        ;; Transfer tokens back
        (try! (as-contract (ft-transfer? hydro-token amount tx-sender (unwrap-panic (element-at? (list tx-sender) u0)))))

        ;; Update stake record
        (map-set user-stakes tx-sender {
            staked-amount: (- (get staked-amount current-stake) amount),
            stake-block: (get stake-block current-stake),
            rewards-claimed: (get rewards-claimed current-stake)
        })

        ;; Update total staked
        (var-set total-staked (- (var-get total-staked) amount))
        (ok true)
    )
)

;; Transfer derivative ownership
(define-public (transfer-derivative (derivative-id uint) (recipient principal))
    (let
        (
            (derivative (unwrap! (map-get? derivatives derivative-id) ERR-DERIVATIVE-NOT-FOUND))
        )
        (asserts! (is-eq (get owner derivative) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-exercised derivative)) ERR-DERIVATIVE-EXPIRED)

        ;; Transfer NFT
        (try! (nft-transfer? water-derivative derivative-id tx-sender recipient))

        ;; Update derivative owner
        (map-set derivatives derivative-id (merge derivative { owner: recipient }))
        (ok true)
    )
)

;; Oracle: Update project metrics
(define-public (update-project-metrics
    (project-id uint)
    (efficiency uint)
    (water-saved uint)
    (signature (buff 65)))
    (begin
        (asserts! (default-to false (map-get? authorized-oracles tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? water-projects project-id)) ERR-PROJECT-NOT-FOUND)

        (map-set project-metrics project-id {
            current-efficiency: efficiency,
            water-saved-liters: water-saved,
            last-updated: stacks-block-height,
            oracle-signature: signature
        })
        (ok true)
    )
)

;; Admin: Verify a project
(define-public (verify-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? water-projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set water-projects project-id (merge project { verified: true }))
        (ok true)
    )
)

;; Admin: Add authorized oracle
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-oracles oracle true)
        (ok true)
    )
)

;; Admin: Remove authorized oracle
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-oracles oracle false)
        (ok true)
    )
)

;; Admin: Update platform fee
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-fee u1000) ERR-INVALID-PARAMETERS) ;; Max 10%
        (var-set platform-fee-rate new-fee)
        (ok true)
    )
)

;; read only functions

;; Get derivative details
(define-read-only (get-derivative (derivative-id uint))
    (map-get? derivatives derivative-id)
)

;; Get project details
(define-read-only (get-project (project-id uint))
    (map-get? water-projects project-id)
)

;; Get project metrics
(define-read-only (get-project-metrics (project-id uint))
    (map-get? project-metrics project-id)
)

;; Get user stake info
(define-read-only (get-user-stake (user principal))
    (map-get? user-stakes user)
)

;; Get total staked
(define-read-only (get-total-staked)
    (var-get total-staked)
)

;; Get HYDRO token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance hydro-token account))
)

;; Check if derivative is expired
(define-read-only (is-derivative-expired (derivative-id uint))
    (match (map-get? derivatives derivative-id)
        derivative (> stacks-block-height (get expiry-block derivative))
        true
    )
)

;; Check if derivative is in-the-money
(define-read-only (is-in-the-money (derivative-id uint))
    (match (map-get? derivatives derivative-id)
        derivative
            (match (map-get? project-metrics (get underlying-project-id derivative))
                metrics
                    (if (get is-call derivative)
                        (> (get current-efficiency metrics) (get strike-value derivative))
                        (< (get current-efficiency metrics) (get strike-value derivative)))
                false)
        false
    )
)

;; Get current derivative nonce
(define-read-only (get-derivative-count)
    (var-get derivative-nonce)
)

;; Get current project nonce
(define-read-only (get-project-count)
    (var-get project-nonce)
)

;; Get platform fee rate
(define-read-only (get-platform-fee)
    (var-get platform-fee-rate)
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)

;; Get derivative owner
(define-read-only (get-derivative-owner (derivative-id uint))
    (nft-get-owner? water-derivative derivative-id)
)

;; private functions

;; Calculate staking rewards (internal helper)
(define-private (calculate-rewards (user principal))
    (match (map-get? user-stakes user)
        stake
            (let
                (
                    (blocks-staked (- stacks-block-height (get stake-block stake)))
                    (base-reward (/ (* (get staked-amount stake) blocks-staked) u100000))
                )
                base-reward
            )
        u0
    )
)
