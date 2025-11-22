# WorkGov

Workplace democracy protocol enabling secure union contract ratification and employment decision voting through on-chain member verification and batch vote aggregation.

## Overview

WorkGov is a decentralized governance protocol built on the Stacks blockchain using Clarity smart contracts. It provides workplace organizations with a transparent, secure, and efficient system for conducting democratic votes on union contracts, employment decisions, and other workplace governance matters.

The protocol emphasizes member verification, flexible voting power allocation, and gas-efficient batch vote aggregation to support organizations of various sizes.

## Features

- **Member Registry System**: Secure on-chain registration and verification of union members
- **Verified Member Governance**: Only verified members can create proposals and cast votes
- **Flexible Voting Power**: Customizable voting power per member to support different governance models
- **Dual Proposal Types**: Support for both contract ratification and employment decision voting
- **Configurable Quorum**: Adjustable quorum requirements (default 51%)
- **Batch Vote Aggregation**: Gas-efficient vote processing for large-scale participation
- **Time-Bound Voting**: Proposals with configurable voting duration and automatic expiration
- **Transparent Results**: On-chain vote tallying with verifiable outcomes
- **Vote Immutability**: Prevents double-voting and vote manipulation
- **Automated Finalization**: Clear proposal execution and result recording

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Contract Name**: WorkGov
- **Version**: 1.0.0

### Contract Architecture

The WorkGov contract implements four primary data structures:

1. **Members Map**: Stores member verification status, join date, and voting power
2. **Proposals Map**: Contains proposal metadata, vote counts, and execution status
3. **Votes Map**: Records individual vote choices with timestamps
4. **Batch Votes Map**: Aggregates votes in batches for efficiency

### Key Parameters

- **Default Quorum**: 51% of total members
- **Maximum Title Length**: 100 ASCII characters
- **Maximum Description Length**: 500 UTF-8 characters
- **Proposal Type Length**: 20 ASCII characters
- **Batch Size Limit**: 50 voters per batch
- **Default Voting Power**: 1 per member

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WorkGov
```

2. Navigate to the contract directory:
```bash
cd WorkGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet console to interact with the contract:
```bash
clarinet console
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Member Management

#### Register a New Member

```clarity
(contract-call? .WorkGov register-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Verify a Member

```clarity
(contract-call? .WorkGov verify-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Update Member Voting Power

```clarity
(contract-call? .WorkGov update-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u2)
```

#### Check Member Status

```clarity
(contract-call? .WorkGov is-verified-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Proposal Creation and Voting

#### Create a Contract Ratification Proposal

```clarity
(contract-call? .WorkGov create-proposal
  "New Collective Bargaining Agreement"
  "Vote to ratify the new CBA with 5% wage increase and improved benefits"
  "contract"
  u144) ;; voting duration in blocks (~24 hours)
```

#### Create an Employment Decision Proposal

```clarity
(contract-call? .WorkGov create-proposal
  "Hire Additional Safety Officer"
  "Proposal to create and fill a new safety officer position"
  "employment"
  u288) ;; voting duration in blocks (~48 hours)
```

#### Cast a Vote

```clarity
(contract-call? .WorkGov cast-vote u0 true) ;; Vote yes on proposal 0
(contract-call? .WorkGov cast-vote u1 false) ;; Vote no on proposal 1
```

#### Check Voting Status

```clarity
(contract-call? .WorkGov has-voted u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
(contract-call? .WorkGov get-vote u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Finalize a Proposal

```clarity
(contract-call? .WorkGov finalize-proposal u0)
```

### Administrative Functions

#### Set Quorum Percentage

```clarity
(contract-call? .WorkGov set-quorum-percentage u60) ;; Set to 60%
```

#### Check Current Quorum

```clarity
(contract-call? .WorkGov get-quorum-percentage)
(contract-call? .WorkGov calculate-quorum-votes)
```

#### Get Total Members

```clarity
(contract-call? .WorkGov get-total-members)
```

### Batch Vote Aggregation

For processing large numbers of votes efficiently:

```clarity
(contract-call? .WorkGov aggregate-batch-votes
  u0  ;; proposal-id
  u1  ;; batch-id
  (list 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
        'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC))
```

## Contract Functions Documentation

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-member` | `principal` | `(optional {verified: bool, joined-at: uint, voting-power: uint})` | Retrieves member data |
| `is-member` | `principal` | `bool` | Checks if address is registered |
| `is-verified-member` | `principal` | `bool` | Checks if member is verified |
| `get-proposal` | `uint` | `(optional proposal-data)` | Retrieves proposal details |
| `get-vote` | `uint, principal` | `(optional vote-data)` | Retrieves specific vote record |
| `has-voted` | `uint, principal` | `bool` | Checks if member has voted |
| `get-total-members` | - | `uint` | Returns total member count |
| `get-quorum-percentage` | - | `uint` | Returns current quorum percentage |
| `calculate-quorum-votes` | - | `uint` | Calculates votes needed for quorum |
| `check-proposal-passed` | `uint` | `bool` | Checks if proposal passed quorum |

### Public Functions

#### Member Management

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `register-member` | `principal` | Owner only | Registers new member (unverified) |
| `verify-member` | `principal` | Owner only | Verifies registered member |
| `update-voting-power` | `principal, uint` | Owner only | Updates member voting power |

#### Proposal Management

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `create-proposal` | `title, description, type, duration` | Verified members | Creates new proposal |
| `cast-vote` | `proposal-id, vote-yes` | Verified members | Casts vote on proposal |
| `aggregate-batch-votes` | `proposal-id, batch-id, voters` | Any | Aggregates votes in batch |
| `finalize-proposal` | `proposal-id` | Any | Finalizes proposal after voting ends |

#### Administrative

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `set-quorum-percentage` | `uint` | Owner only | Sets quorum requirement (0-100) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-member` | Caller is not a verified member |
| u102 | `err-already-member` | Member already registered |
| u103 | `err-proposal-not-found` | Proposal ID does not exist |
| u104 | `err-proposal-expired` | Voting period has ended |
| u105 | `err-proposal-not-expired` | Voting period still active |
| u106 | `err-already-voted` | Member has already voted |
| u107 | `err-invalid-vote` | Invalid vote parameters |
| u108 | `err-proposal-active` | Proposal already executed |

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract (automatically deployed in console):
```clarity
::get_contracts_info
```

3. Test contract functions in the console environment

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment on Stacks Explorer

### Mainnet Deployment

1. Review and audit contract code thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify contract on Stacks Explorer

5. Document deployed contract address

### Post-Deployment Steps

1. Register initial members using `register-member`
2. Verify members using `verify-member`
3. Set appropriate quorum percentage if different from default
4. Test proposal creation and voting with small group
5. Document contract address and provide to stakeholders

## Security Notes

### Access Control

- **Contract Owner**: The deploying address has privileged access to member management and quorum settings
- **Verified Members**: Only verified members can create proposals and vote
- **Public Functions**: Proposal finalization is publicly callable after voting ends

### Best Practices

1. **Member Verification**: Always verify members before allowing voting participation
2. **Proposal Review**: Review proposal details before voting periods begin
3. **Quorum Settings**: Set quorum requirements appropriate for organization size
4. **Voting Duration**: Configure voting periods long enough for member participation
5. **Double-Vote Prevention**: Contract prevents double-voting automatically
6. **Time Validation**: Proposals cannot be voted on after expiration
7. **Finalization**: Only finalize proposals after voting period ends

### Known Limitations

1. **No Vote Delegation**: Members cannot delegate their voting power
2. **No Vote Changes**: Votes cannot be changed once cast
3. **No Partial Votes**: Members vote with full voting power assigned
4. **Owner Dependency**: Member registration and verification require owner action
5. **No Member Removal**: Contract does not support member deregistration
6. **Fixed Proposal Fields**: Proposal structure cannot be extended post-deployment

### Security Recommendations

1. **Multi-Signature Owner**: Consider using multi-sig wallet for contract owner
2. **Regular Audits**: Conduct periodic security audits
3. **Member Verification Process**: Establish off-chain verification procedures
4. **Proposal Guidelines**: Create governance guidelines for proposal creation
5. **Communication Channels**: Maintain off-chain communication for coordination
6. **Backup Records**: Keep off-chain records of proposals and votes
7. **Testing**: Thoroughly test on testnet before mainnet deployment

### Audit Status

This contract has not undergone a formal security audit. Users should conduct their own security review and testing before production use.

## Support and Contribution

For issues, questions, or contributions, please refer to the project repository and documentation.

## License

Please refer to the LICENSE file in the repository for licensing information.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
