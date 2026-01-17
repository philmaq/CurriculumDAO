# CurriculumDAO

Academic governance contract for curriculum voting and teaching methodology approval through faculty participation and transparent educational policy decision-making.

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

CurriculumDAO is a decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain using the Clarity programming language. It provides a transparent and democratic framework for academic institutions to manage curriculum decisions, teaching methodologies, and educational policies through faculty-driven governance.

The contract enables registered faculty members to create proposals, participate in voting, and execute approved changes, ensuring that academic decisions reflect the collective will of the educational community.

## Features

### Faculty Management
- **Faculty Registration**: Contract owner can register new faculty members with name and department information
- **Faculty Deactivation/Reactivation**: Ability to manage faculty membership status without losing historical data
- **Active Status Tracking**: Only active faculty members can participate in governance activities

### Proposal System
- **Three Proposal Types**:
  - Curriculum proposals (type 1) - For course content and program structure changes
  - Methodology proposals (type 2) - For teaching approach and pedagogical changes
  - Policy proposals (type 3) - For institutional educational policy changes
- **Configurable Voting Duration**: Proposals can have voting periods between 24 hours and 30 days
- **Automatic Proposal ID Assignment**: Sequential tracking of all proposals

### Voting Mechanism
- **One Vote Per Faculty Member**: Prevents duplicate voting on proposals
- **Binary Voting**: Faculty can vote for or against proposals
- **Block-Based Timing**: Voting periods determined by Stacks block height
- **Vote Tracking**: Individual votes are recorded with timestamps

### Execution and Quorum
- **51% Quorum Requirement**: Proposals require participation from at least 51% of registered faculty
- **Majority Rule**: Proposals pass when votes-for exceed votes-against (with quorum met)
- **Execution Protection**: Proposals can only be executed once, after voting ends

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Minimum Voting Period | 144 blocks (~24 hours) |
| Maximum Voting Period | 4320 blocks (~30 days) |
| Quorum Percentage | 51% |
| Block Time Assumption | ~10 minutes per block |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller is not the contract owner |
| u101 | ERR_NOT_FACULTY | Caller is not a registered faculty member |
| u102 | ERR_PROPOSAL_NOT_FOUND | Specified proposal does not exist |
| u103 | ERR_ALREADY_VOTED | Faculty member has already voted on this proposal |
| u104 | ERR_VOTING_CLOSED | Voting period has ended |
| u105 | ERR_VOTING_ACTIVE | Voting period is still active |
| u106 | ERR_INVALID_PROPOSAL_TYPE | Proposal type must be 1, 2, or 3 |
| u107 | ERR_INSUFFICIENT_QUORUM | Not enough votes to meet quorum |
| u108 | ERR_ALREADY_EXECUTED | Proposal has already been executed |
| u109 | ERR_FACULTY_EXISTS | Faculty member is already registered |
| u110 | ERR_INVALID_DURATION | Voting duration outside allowed range |
| u111 | ERR_PROPOSAL_REJECTED | Proposal did not receive majority approval |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/CurriculumDAO.git
cd CurriculumDAO
```

2. Navigate to the contract directory:
```bash
cd CurriculumDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the Clarinet configuration:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Registering Faculty Members (Contract Owner Only)

```clarity
;; Register a new faculty member
(contract-call? .CurriculumDAO register-faculty
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "Dr. Jane Smith"
    "Computer Science")
```

### Creating a Proposal (Faculty Only)

```clarity
;; Create a curriculum proposal with 1-week voting period (1008 blocks)
(contract-call? .CurriculumDAO create-proposal
    "Add Machine Learning Course"
    "Proposal to add an introductory machine learning course to the CS curriculum, covering fundamental algorithms, neural networks, and practical applications."
    u1    ;; PROPOSAL_TYPE_CURRICULUM
    u1008 ;; ~7 days in blocks
)
```

### Voting on a Proposal (Faculty Only)

```clarity
;; Vote in favor of proposal #1
(contract-call? .CurriculumDAO vote u1 true)

;; Vote against proposal #1
(contract-call? .CurriculumDAO vote u1 false)
```

### Executing a Proposal (After Voting Ends)

```clarity
;; Execute proposal #1 after voting period ends
(contract-call? .CurriculumDAO execute-proposal u1)
```

### Reading Proposal Information

```clarity
;; Get proposal details
(contract-call? .CurriculumDAO get-proposal u1)

;; Get voting results
(contract-call? .CurriculumDAO get-voting-results u1)

;; Check if voting is active
(contract-call? .CurriculumDAO check-voting-active u1)
```

## Contract Functions

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `register-faculty` | Owner | Register a new faculty member with name and department |
| `deactivate-faculty` | Owner | Deactivate a faculty member (removes voting rights) |
| `reactivate-faculty` | Owner | Reactivate a previously deactivated faculty member |

### Proposal Functions

| Function | Access | Description |
|----------|--------|-------------|
| `create-proposal` | Faculty | Create a new governance proposal |
| `vote` | Faculty | Cast a vote on an active proposal |
| `execute-proposal` | Public | Execute a proposal after voting ends |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-proposal` | optional proposal | Get full proposal details by ID |
| `get-faculty-member` | optional faculty | Get faculty member information |
| `is-active-faculty` | bool | Check if address is active faculty |
| `get-vote` | optional vote | Get vote details for voter and proposal |
| `get-proposal-count` | uint | Get total number of proposals |
| `get-faculty-count` | uint | Get number of active faculty members |
| `check-voting-active` | bool | Check if voting is currently active |
| `check-voting-ended` | bool | Check if voting period has ended |
| `get-proposal-type-name` | optional string | Get human-readable proposal type |
| `get-voting-results` | optional results | Get comprehensive voting statistics |
| `get-contract-owner` | principal | Get the contract owner address |

## Deployment Guide

### Local Development (Clarinet Devnet)

1. Start the Clarinet console:
```bash
cd CurriculumDAO_contract
clarinet console
```

2. The contract is automatically deployed in the console session.

3. Test contract functions interactively in the REPL.

### Testnet Deployment

1. Configure your deployment wallet in `settings/Testnet.toml`

2. Ensure you have testnet STX tokens for deployment fees

3. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your deployment wallet in `settings/Mainnet.toml`

2. Ensure you have mainnet STX tokens for deployment fees

3. Review all contract code and test thoroughly before mainnet deployment

4. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Register initial faculty members:
```clarity
(contract-call? .CurriculumDAO register-faculty <faculty-address> "<name>" "<department>")
```

2. Verify the contract owner:
```clarity
(contract-call? .CurriculumDAO get-contract-owner)
```

3. Confirm faculty registration:
```clarity
(contract-call? .CurriculumDAO get-faculty-count)
```

## Security Notes

### Access Control

- **Contract Owner**: Only the deploying address has administrative privileges (faculty management)
- **Faculty-Only Actions**: Proposal creation and voting restricted to active faculty members
- **Immutable Ownership**: The contract owner is set at deployment and cannot be changed

### Voting Integrity

- **Single Vote Enforcement**: Each faculty member can only vote once per proposal
- **Time-Locked Voting**: Votes can only be cast during the active voting period
- **Execution Protection**: Proposals can only be executed after voting ends and only once

### Important Considerations

1. **Quorum Dependency**: The quorum calculation depends on the current faculty count. Deactivating faculty members during an active vote can affect quorum requirements.

2. **Block Time Variability**: Voting periods are based on block heights. Actual time may vary based on network conditions (~10 minutes per block is an estimate).

3. **No Proposal Cancellation**: Once created, proposals cannot be cancelled or modified. Faculty should carefully review proposal details before submission.

4. **Single Owner Model**: The contract uses a single owner model. Consider implementing a multi-sig or DAO-based ownership for production deployments.

5. **Data Immutability**: All proposal and vote data is permanently stored on-chain. Consider privacy implications for your institution.

### Recommended Practices

- Thoroughly test all functionality on testnet before mainnet deployment
- Maintain an up-to-date registry of active faculty members
- Establish clear governance procedures for proposal creation and execution
- Document voting outcomes and executed proposals off-chain for institutional records
- Consider implementing proposal thresholds or sponsorship requirements to prevent spam

## License

This project is open source. Please check the repository for specific license terms.

---

Built on [Stacks](https://www.stacks.co/) using [Clarity](https://clarity-lang.org/)
