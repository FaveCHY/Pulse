# Pulse Protocol

A Bitcoin-powered protocol for decentralized consensus and transparent community action built on Stacks.

## Overview

Pulse is a smart contract system that enables communities to manage participatory decision-making through a transparent, bond-weighted governance mechanism. Members can submit community referendums, bond STX tokens for voting strength, and participate in governance decisions that shape resource allocation and community direction.

## Features

- **Community Referendums**: Members with sufficient bonds can submit governance referendums
- **Bond-Weighted Voting**: Voting strength is proportional to STX tokens bonded in the contract
- **Multiple Referendum Categories**: Support for community grants, development funds, and ecosystem support initiatives
- **Time-Bound Voting**: Referendums have a defined voting window (~7 days)
- **Transparent Results**: All positions and outcomes are recorded on-chain
- **Flexible Bonding**: Members can bond and withdraw tokens while managing voting strength

## Key Constants

- `REFERENDUM-WINDOW`: 1008 blocks (~7 days)
- `MIN-MEMBER-BOND`: 1,000,000 microSTX (1 STX) minimum to submit referendums

## Core Functions

### Public Functions

#### `submit-community-referendum`
Submit a new community referendum with a subject, description, and category.

```clarity
(submit-community-referendum 
  (subject (string-ascii 256)) 
  (description (string-ascii 1024)) 
  (category (string-ascii 32)))
```

**Referendum Categories**: `community-grant`, `development-fund`, `ecosystem-support`

#### `register-member-bond`
Bond STX tokens to gain voting strength in the protocol.

```clarity
(register-member-bond (amount uint))
```

#### `cast-position`
Cast a position on an open referendum with either "endorse" or "reject".

```clarity
(cast-position (referendum-number uint) (position-type (string-ascii 8)))
```

#### `finalize-referendum-window`
Close a referendum after the voting window expires and determine the outcome.

```clarity
(finalize-referendum-window (referendum-number uint))
```

#### `withdraw-member-bond`
Withdraw bonded tokens from the protocol.

```clarity
(withdraw-member-bond (amount uint))
```

### Read-Only Functions

- `get-referendum-data`: Retrieve full details of a community referendum
- `get-member-position`: Check how a member voted on a specific referendum
- `get-member-bond`: View a member's current bonded voting strength
- `get-total-bonded`: See total STX bonded in the protocol
- `get-total-referendums`: Get the total number of referendums submitted

## Referendum Lifecycle

1. **Submission**: A member with ≥1 STX bonded submits a community referendum
2. **Voting Window**: Members cast positions during the ~7 day window
3. **Finalization**: After expiration, anyone can finalize to determine approval/rejection
4. **Outcome**: Referendums are marked as "approved" or "rejected" based on vote totals

## Error Codes

- `u100`: Permission denied
- `u101`: Referendum not found
- `u102`: Voting window expired
- `u103`: Member already cast position
- `u104`: Insufficient member bond
- `u105`: Invalid referendum category

## Security Considerations

- Voting strength is locked during the bonding period
- One position per member per referendum
- Referendums cannot be modified after submission
- Time-based restrictions prevent premature finalization
- All token transfers are secured through Clarity's built-in STX transfer mechanism

## Development

### Prerequisites
- Clarinet CLI
- Stacks blockchain node or testnet access

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

### Local Development
```bash
clarinet console
```

## Architecture

Pulse uses a streamlined architecture for efficient governance:

- **Community Referendums**: Core governance mechanism for participatory decisions
- **Bond System**: STX-backed voting strength ensuring aligned incentives
- **Position Tracking**: Immutable record of all member positions
- **Vault Integration**: Foundation for community-managed resources

## Use Cases

### Community Governance
- **Grant Distribution**: Allocate funds to community projects
- **Development Priorities**: Vote on protocol development roadmap
- **Ecosystem Growth**: Coordinate resources for ecosystem expansion
- **Strategic Decisions**: Make collective decisions on protocol direction

### Resource Management
- **Budget Approval**: Approve spending from community vault
- **Partnership Decisions**: Vote on strategic partnerships
- **Incentive Programs**: Design and approve reward structures
- **Emergency Actions**: Coordinate rapid response to critical issues

## Integration Examples

### Querying Referendum Status
```clarity
(contract-call? .pulse get-referendum-data u1)
```

### Checking Member Bond
```clarity
(contract-call? .pulse get-member-bond 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Submitting a Referendum
```clarity
(contract-call? .pulse submit-community-referendum 
  "Fund Developer Conference" 
  "Proposal to allocate 25,000 STX for annual developer conference" 
  "community-grant")
```
