# ProseDAO

A dynamic literature voting platform for creative prose development that enables reader participation in narrative determinations and chapter prioritization through token-weighted voting on the Stacks blockchain.

## Overview

ProseDAO is a decentralized autonomous organization (DAO) designed to democratize creative writing by allowing readers to actively participate in the development of narratives. Authors submit chapters, and readers use governance tokens to vote on chapters and narrative proposals, creating a collaborative storytelling experience.

## Features

- **Token-Based Governance**: Prose governance tokens enable weighted voting on chapters and narrative proposals
- **Chapter Submission System**: Authors can submit chapters with IPFS content references
- **Multi-Tiered Voting**: Vote on individual chapters and broader narrative proposals
- **User Reputation System**: Track contributor statistics including chapters submitted, votes cast, and reputation scores
- **Time-Bound Proposals**: Narrative proposals with configurable voting periods
- **Status Management**: Chapter approval/rejection workflow based on community votes
- **Transparent Vote Tracking**: All votes are permanently recorded on-chain
- **Token Distribution**: Contract owner can distribute tokens to community members
- **Fungible Token Standard**: Full SIP-010 compatible governance token implementation

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Token Standard**: SIP-010 Fungible Token
- **Initial Token Supply**: 1,000,000 PROSE (with 6 decimals precision)
- **Contract Version**: 1.0.0

### Data Structures

The contract maintains several key data structures:

- **Chapters**: Store author, title, IPFS content hash, vote count, creation timestamp, and status
- **Proposals**: Track narrative proposals with for/against votes, voting deadlines, and execution status
- **Chapter Votes**: Record individual user votes on chapters with voting weight
- **Proposal Votes**: Track user votes on proposals (for/against) with weight
- **User Statistics**: Monitor contributor activity, reputation, and engagement metrics

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProseDAO
```

2. Install dependencies:
```bash
cd ProseDAO_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Run tests in watch mode:
```bash
npm run test:watch
```

## Usage Examples

### Initialize the Contract

The contract must be initialized to mint the initial token supply:

```clarity
(contract-call? .ProseDAO initialize)
```

### Distribute Tokens to Users

Only the contract owner can distribute tokens:

```clarity
(contract-call? .ProseDAO distribute-tokens 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100000000)
```

### Submit a Chapter

Authors submit chapters with a title and IPFS content hash:

```clarity
(contract-call? .ProseDAO submit-chapter "Chapter 1: The Beginning" "QmX1Y2Z3...")
```

### Vote on a Chapter

Readers vote using their token balance as voting weight:

```clarity
(contract-call? .ProseDAO vote-on-chapter u1 u50000000)
```

### Create a Narrative Proposal

Create a proposal for narrative direction with a voting period (in blocks):

```clarity
(contract-call? .ProseDAO create-proposal
  "Should the protagonist choose the mysterious path?"
  u1
  u144) ;; ~24 hours at 10-minute blocks
```

### Vote on a Proposal

Vote for or against a proposal with token weight:

```clarity
;; Vote FOR (true)
(contract-call? .ProseDAO vote-on-proposal u1 true u25000000)

;; Vote AGAINST (false)
(contract-call? .ProseDAO vote-on-proposal u1 false u25000000)
```

### Update Chapter Status

Authors or contract owner can update chapter status:

```clarity
(contract-call? .ProseDAO update-chapter-status u1 "approved")
```

### Execute a Proposal

After voting period ends, mark proposal as executed:

```clarity
(contract-call? .ProseDAO execute-proposal u1)
```

### Transfer Tokens

Users can transfer tokens to other users:

```clarity
(contract-call? .ProseDAO transfer
  u10000000
  tx-sender
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Mints the initial token supply to the contract owner. Should be called once after deployment.

**Returns**: `(response bool uint)`

#### `distribute-tokens(recipient principal, amount uint)`
Distributes tokens from contract owner to specified recipient.

**Parameters**:
- `recipient`: Principal address to receive tokens
- `amount`: Number of tokens to distribute (with 6 decimals)

**Returns**: `(response bool uint)`

**Errors**: `err-owner-only (u100)`

#### `submit-chapter(title (string-ascii 100), content-hash (string-ascii 64))`
Submits a new chapter to the platform.

**Parameters**:
- `title`: Chapter title (max 100 characters)
- `content-hash`: IPFS hash or similar content identifier (max 64 characters)

**Returns**: `(response uint uint)` - Returns the new chapter ID

#### `vote-on-chapter(chapter-id uint, vote-weight uint)`
Casts a vote on a chapter using token-weighted voting.

**Parameters**:
- `chapter-id`: ID of the chapter to vote on
- `vote-weight`: Number of tokens to use as vote weight

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)` - Chapter doesn't exist
- `err-already-voted (u102)` - User already voted on this chapter
- `err-insufficient-balance (u103)` - Insufficient token balance

#### `create-proposal(description (string-ascii 500), related-chapter uint, voting-duration uint)`
Creates a new narrative proposal.

**Parameters**:
- `description`: Proposal description (max 500 characters)
- `related-chapter`: ID of related chapter
- `voting-duration`: Duration in blocks for voting period

**Returns**: `(response uint uint)` - Returns the new proposal ID

**Errors**: `err-invalid-chapter (u104)`

#### `vote-on-proposal(proposal-id uint, vote-for bool, vote-weight uint)`
Votes on a narrative proposal.

**Parameters**:
- `proposal-id`: ID of the proposal
- `vote-for`: true for yes, false for no
- `vote-weight`: Number of tokens to use as vote weight

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`
- `err-voting-closed (u106)`
- `err-insufficient-balance (u103)`
- `err-already-voted (u102)`

#### `update-chapter-status(chapter-id uint, new-status (string-ascii 20))`
Updates the status of a chapter. Only callable by chapter author or contract owner.

**Parameters**:
- `chapter-id`: ID of the chapter
- `new-status`: New status (e.g., "active", "approved", "rejected")

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`
- `err-unauthorized (u105)`

#### `execute-proposal(proposal-id uint)`
Marks a proposal as executed after voting period ends.

**Parameters**:
- `proposal-id`: ID of the proposal

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`
- `err-voting-closed (u106)`
- `err-unauthorized (u105)`

#### `transfer(amount uint, sender principal, recipient principal)`
Transfers tokens between users.

**Parameters**:
- `amount`: Number of tokens to transfer
- `sender`: Sender's principal address (must be tx-sender)
- `recipient`: Recipient's principal address

**Returns**: `(response bool uint)`

**Errors**: `err-unauthorized (u105)`

### Read-Only Functions

#### `get-chapter(chapter-id uint)`
Retrieves chapter information.

**Returns**: `(optional { author: principal, title: (string-ascii 100), content-hash: (string-ascii 64), votes: uint, created-at: uint, status: (string-ascii 20) })`

#### `get-proposal(proposal-id uint)`
Retrieves proposal information.

**Returns**: `(optional { proposer: principal, description: (string-ascii 500), related-chapter: uint, votes-for: uint, votes-against: uint, created-at: uint, voting-ends: uint, executed: bool })`

#### `get-chapter-vote(chapter-id uint, voter principal)`
Gets a user's vote on a specific chapter.

**Returns**: `(optional { weight: uint })`

#### `get-proposal-vote(proposal-id uint, voter principal)`
Gets a user's vote on a specific proposal.

**Returns**: `(optional { vote: bool, weight: uint })`

#### `get-user-stats(user principal)`
Retrieves user statistics.

**Returns**: `(optional { chapters-submitted: uint, total-votes-cast: uint, reputation: uint })`

#### `get-balance(account principal)`
Gets the token balance of an account.

**Returns**: `(response uint uint)`

#### `get-total-supply()`
Gets the total supply of governance tokens.

**Returns**: `(response uint uint)`

#### `get-chapter-count()`
Gets the total number of chapters submitted.

**Returns**: `(response uint uint)`

#### `get-proposal-count()`
Gets the total number of proposals created.

**Returns**: `(response uint uint)`

#### `is-proposal-active(proposal-id uint)`
Checks if a proposal is still in the voting period.

**Returns**: `(response bool uint)`

#### `get-proposal-result(proposal-id uint)`
Determines if a proposal passed based on votes.

**Returns**: `(response bool uint)` - Returns true if votes-for > votes-against

## Deployment Guide

### Using Clarinet

1. Configure your deployment settings in `Clarinet.toml`

2. Check the contract:
```bash
clarinet check
```

3. Test in console:
```bash
clarinet console
```

4. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

5. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Steps

1. Call `initialize()` to mint the initial token supply
2. Distribute tokens to initial community members using `distribute-tokens()`
3. Set up off-chain infrastructure for IPFS content storage
4. Configure frontend application to interact with the deployed contract

## Security Notes

### Access Control

- **Contract Owner Privileges**: Only the contract owner can distribute tokens and update certain settings
- **Author Rights**: Chapter authors can update their chapter status
- **Voter Restrictions**: Users can only vote once per chapter/proposal and must have sufficient token balance

### Voting Security

- **Double-Voting Prevention**: The contract prevents users from voting multiple times on the same chapter or proposal
- **Balance Verification**: All votes verify that the voter has sufficient token balance before recording the vote
- **Time-Bound Proposals**: Proposals have explicit voting deadlines to prevent indefinite voting periods
- **Execution Controls**: Proposals can only be executed after the voting period ends

### Best Practices

1. **IPFS Content Hashing**: Store chapter content on IPFS and only reference the hash on-chain to minimize costs
2. **Token Weight Validation**: Always ensure vote weights don't exceed user token balances
3. **Proposal Duration**: Set reasonable voting durations (typically 144-1008 blocks for 1-7 days)
4. **Status Updates**: Only update chapter status after sufficient voting participation
5. **Test Thoroughly**: Use Clarinet's testing framework to verify all contract functionality before deployment

### Known Limitations

- Chapter and proposal IDs are sequential and start from 1
- Votes cannot be changed once cast
- Token transfers are permanent and irreversible
- Chapter content must be stored off-chain (only hash stored on-chain)
- String lengths are limited (titles: 100 chars, descriptions: 500 chars)

## Error Codes

- `u100` - `err-owner-only`: Operation restricted to contract owner
- `u101` - `err-not-found`: Requested chapter or proposal not found
- `u102` - `err-already-voted`: User has already voted on this item
- `u103` - `err-insufficient-balance`: Insufficient token balance for operation
- `u104` - `err-invalid-chapter`: Referenced chapter does not exist
- `u105` - `err-unauthorized`: User not authorized for this operation
- `u106` - `err-voting-closed`: Voting period has ended or not yet started

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the repository.
