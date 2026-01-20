# HydroSynth

Freshwater scarcity derivative platform tokenizing water treatment technology adoption, groundwater management efficiency, and hydration security infrastructure development.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

HydroSynth is a decentralized finance (DeFi) platform built on the Stacks blockchain that enables the creation, trading, and exercise of water infrastructure derivatives. The platform bridges real-world water management metrics with blockchain-based financial instruments, allowing stakeholders to hedge against or speculate on water infrastructure efficiency outcomes.

The platform supports three primary derivative types:
- **Water Treatment Technology** - Derivatives linked to water purification and treatment facility performance
- **Groundwater Management** - Derivatives tied to aquifer management and groundwater sustainability metrics
- **Hydration Security Infrastructure** - Derivatives connected to water distribution and access infrastructure

## Features

### Token System
- **HYDRO Token (Fungible)**: Native platform token used for fees, staking, and rewards
- **Water Derivative NFTs**: Non-fungible tokens representing individual derivative contracts

### Derivative Trading
- Create call and put options on water infrastructure project performance
- Exercise derivatives when in-the-money before expiration
- Transfer derivative ownership between parties
- Automatic expiration tracking based on Stacks block height

### Staking Mechanism
- Stake HYDRO tokens to participate in platform governance
- Earn rewards based on staking duration and amount
- Flexible unstaking with real-time balance tracking

### Project Registry
- Register water infrastructure projects with type classification
- Location hashing for privacy-preserving geographic data
- Capacity tracking in liters for standardized metrics
- Admin verification system for project legitimacy

### Oracle Integration
- Authorized oracle system for real-world data feeds
- Efficiency metrics updates with cryptographic signatures
- Water savings tracking in liters

### Administrative Controls
- Platform fee management (configurable up to 10%)
- Oracle authorization management
- Project verification capabilities

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Contract Version | 1.0.0 |
| Token Standard | SIP-010 (Fungible), SIP-009 (NFT) |
| Default Platform Fee | 0.25% (25 basis points) |
| Maximum Platform Fee | 10% (1000 basis points) |

### Derivative Types

| Type ID | Description |
|---------|-------------|
| `u1` | Water Treatment Technology |
| `u2` | Groundwater Management |
| `u3` | Hydration Security Infrastructure |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| `u100` | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| `u101` | ERR-INVALID-AMOUNT | Invalid token amount specified |
| `u102` | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| `u103` | ERR-DERIVATIVE-NOT-FOUND | Derivative ID does not exist |
| `u104` | ERR-DERIVATIVE-EXPIRED | Derivative has expired or been exercised |
| `u105` | ERR-ALREADY-EXISTS | Resource already exists |
| `u106` | ERR-INVALID-PARAMETERS | Invalid function parameters |
| `u107` | ERR-PROJECT-NOT-FOUND | Project ID does not exist |
| `u108` | ERR-TRANSFER-FAILED | Token transfer operation failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/HydroSynth.git
cd HydroSynth
```

2. Install dependencies:
```bash
npm install
```

3. Run Clarinet console for local testing:
```bash
cd HydroSynth_contract
clarinet console
```

4. Run tests:
```bash
npm test
```

### Project Structure

```
HydroSynth/
├── HydroSynth_contract/
│   ├── contracts/
│   │   └── HydroSynth.clar    # Main smart contract
│   ├── tests/                  # Test files
│   ├── settings/               # Deployment configurations
│   ├── Clarinet.toml          # Clarinet configuration
│   └── vitest.config.js       # Test configuration
├── README.md
└── package.json
```

## Usage Examples

### Initialize Contract (Admin Only)

```clarity
;; Initialize with 1,000,000 HYDRO tokens
(contract-call? .HydroSynth initialize u1000000000000)
```

### Register a Water Project

```clarity
;; Register a water treatment facility
(contract-call? .HydroSynth register-project
    "Municipal Water Treatment Plant Alpha"  ;; name
    u1                                        ;; project-type (treatment)
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; location-hash
    u5000000                                  ;; capacity-liters
)
```

### Create a Derivative

```clarity
;; Create a call option on project efficiency
(contract-call? .HydroSynth create-derivative
    u1          ;; derivative-type
    u1          ;; underlying-project-id
    u80         ;; strike-value (80% efficiency)
    u10000      ;; notional-amount
    u4320       ;; blocks-until-expiry (~30 days)
    true        ;; is-call (true for call, false for put)
)
```

### Stake Tokens

```clarity
;; Stake 1000 HYDRO tokens
(contract-call? .HydroSynth stake-tokens u1000)

;; Unstake 500 HYDRO tokens
(contract-call? .HydroSynth unstake-tokens u500)
```

### Exercise a Derivative

```clarity
;; Exercise derivative when in-the-money
(contract-call? .HydroSynth exercise-derivative u1)
```

### Transfer Derivative Ownership

```clarity
;; Transfer derivative to another address
(contract-call? .HydroSynth transfer-derivative
    u1                                    ;; derivative-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
)
```

### Query Contract State

```clarity
;; Get derivative details
(contract-call? .HydroSynth get-derivative u1)

;; Get project information
(contract-call? .HydroSynth get-project u1)

;; Check if derivative is in-the-money
(contract-call? .HydroSynth is-in-the-money u1)

;; Get user stake information
(contract-call? .HydroSynth get-user-stake tx-sender)

;; Get total staked amount
(contract-call? .HydroSynth get-total-staked)

;; Get HYDRO token balance
(contract-call? .HydroSynth get-balance tx-sender)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `initialize` | `initial-supply: uint` | Initialize contract with initial token supply (admin only) |
| `register-project` | `name: string-ascii, project-type: uint, location-hash: buff, capacity-liters: uint` | Register a new water infrastructure project |
| `create-derivative` | `derivative-type: uint, underlying-project-id: uint, strike-value: uint, notional-amount: uint, blocks-until-expiry: uint, is-call: bool` | Create a new water derivative contract |
| `exercise-derivative` | `derivative-id: uint` | Exercise an in-the-money derivative |
| `stake-tokens` | `amount: uint` | Stake HYDRO tokens |
| `unstake-tokens` | `amount: uint` | Unstake HYDRO tokens |
| `transfer-derivative` | `derivative-id: uint, recipient: principal` | Transfer derivative ownership |
| `update-project-metrics` | `project-id: uint, efficiency: uint, water-saved: uint, signature: buff` | Update project metrics (oracle only) |
| `verify-project` | `project-id: uint` | Verify a registered project (admin only) |
| `add-oracle` | `oracle: principal` | Add an authorized oracle (admin only) |
| `remove-oracle` | `oracle: principal` | Remove an authorized oracle (admin only) |
| `set-platform-fee` | `new-fee: uint` | Update platform fee rate (admin only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-derivative` | `derivative-id: uint` | Derivative details or none |
| `get-project` | `project-id: uint` | Project details or none |
| `get-project-metrics` | `project-id: uint` | Project metrics or none |
| `get-user-stake` | `user: principal` | User stake information or none |
| `get-total-staked` | - | Total staked HYDRO tokens |
| `get-balance` | `account: principal` | HYDRO token balance |
| `is-derivative-expired` | `derivative-id: uint` | Boolean indicating expiration status |
| `is-in-the-money` | `derivative-id: uint` | Boolean indicating if derivative is profitable |
| `get-derivative-count` | - | Total number of derivatives created |
| `get-project-count` | - | Total number of projects registered |
| `get-platform-fee` | - | Current platform fee rate |
| `is-oracle-authorized` | `oracle: principal` | Boolean indicating oracle authorization |
| `get-derivative-owner` | `derivative-id: uint` | NFT owner principal or none |

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
cd HydroSynth_contract
clarinet console
```

2. Deploy and test interactively in the REPL environment.

### Testnet Deployment

1. Configure deployment settings in `settings/Testnet.toml`

2. Ensure you have testnet STX tokens for deployment fees

3. Deploy using Clarinet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure deployment settings in `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment:
```bash
clarinet deployments generate --mainnet
```

3. Review the generated deployment plan

4. Execute deployment:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

1. **Initialize the contract** with the desired initial HYDRO token supply
2. **Add authorized oracles** for project metrics updates
3. **Register initial water projects** to enable derivative creation
4. **Verify legitimate projects** through admin verification

## Security Notes

### Access Control
- The contract implements role-based access control with `CONTRACT-OWNER` for administrative functions
- Oracle functions are restricted to addresses explicitly added to the `authorized-oracles` map
- Derivative operations validate ownership before allowing transfers or exercises

### Token Security
- HYDRO tokens are minted only during initialization and derivative exercise payouts
- Token transfers use Clarity's built-in SIP-010 compliant functions
- Staked tokens are held by the contract principal

### Derivative Safeguards
- Derivatives cannot be exercised after expiration
- Double-exercise is prevented by the `is-exercised` flag
- In-the-money validation prevents unprofitable exercises

### Oracle Trust Model
- The platform relies on authorized oracles for real-world efficiency data
- Oracle signatures are stored but verification logic should be implemented off-chain
- Consider implementing multi-oracle consensus for production deployments

### Recommendations for Production
1. **Audit Required**: This contract should undergo professional security audit before mainnet deployment
2. **Oracle Decentralization**: Implement multiple oracle sources to reduce single-point-of-failure risk
3. **Timelock**: Consider adding timelock mechanisms for administrative functions
4. **Upgradability**: Plan for contract upgrade paths through proxy patterns if needed
5. **Rate Limiting**: Monitor and potentially implement rate limiting for derivative creation
6. **Emergency Pause**: Consider adding circuit breaker functionality for emergency situations

### Known Limitations
- Reward calculation is simplified and may need enhancement for production
- Oracle signature verification is stored but not validated on-chain
- No slashing mechanism for malicious oracle behavior

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

Built with Clarity on Stacks blockchain.
