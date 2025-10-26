# TaskMarket 📋⚡

A decentralized task marketplace built on the Stacks blockchain, enabling permissionless connections between requesters and performers with Bitcoin-secured escrow payments.

## Overview

TaskMarket reimagines the task economy by removing centralized gatekeepers through smart contract automation. Requesters post tasks with escrowed rewards, performers submit offers with competitive pricing, and payments are automatically disbursed upon resolution—all anchored to Bitcoin's security.

## Features

### For Requesters
- **Post Tasks** - Create task listings with detailed descriptions and reward pools
- **Automatic Escrow** - Funds securely locked in smart contract at posting
- **Review Offers** - Evaluate performer applications and pricing
- **Select Performers** - Choose the most qualified candidate
- **Resolve Tasks** - Mark tasks complete and trigger automatic payout
- **Withdraw & Refund** - Cancel available tasks and receive immediate refund

### For Performers
- **Register Profile** - Create your on-chain professional presence
- **Browse Tasks** - Explore available opportunities
- **Submit Offers** - Send applications with custom pricing
- **Earn STX** - Receive payments directly in STX tokens
- **Build Portfolio** - Track completed tasks and cumulative earnings on-chain

### Platform Features
- **Trustless Escrow** - Smart contract custody eliminates counterparty risk
- **Transparent Fees** - 2.5% platform revenue share (adjustable by owner)
- **On-Chain Analytics** - Track completed tasks, earnings, and performance scores
- **Bitcoin Security** - Immutable transaction records via Stacks
- **Permissionless** - No centralized authority or censorship

## Smart Contract Functions

### Performer Management
- `register-performer` - Create profile with handle and bio
- `retrieve-performer-profile` - Query performer information

### Task Lifecycle
- `post-task` - Create new task with escrow
- `retrieve-task` - Fetch task details
- `withdraw-task` - Cancel task and refund escrow (available tasks only)
- `resolve-task` - Complete task and disburse payment

### Offer System
- `submit-offer` - Submit application with pricing
- `retrieve-offer` - Fetch offer details
- `confirm-offer-exists` - Verify performer has submitted offer
- `select-performer` - Choose winning performer (requesters only)

### Platform Operations
- `retrieve-revenue-share` - View current platform fee
- `adjust-revenue-share` - Update platform fee (owner only)

## Task Workflow

1. **Requester posts task** → STX locked in escrow
2. **Performers submit offers** → Applications with competitive pricing
3. **Requester selects performer** → Task stage changes to "Assigned"
4. **Work is delivered** → Requester marks task resolved
5. **Funds disbursed** → Performer receives payout minus 2.5% fee
6. **Profile updated** → Performer's stats updated on-chain

## Task Stages

- `STAGE-AVAILABLE (1)` - Accepting performer offers
- `STAGE-ASSIGNED (2)` - Performer selected, work in progress
- `STAGE-RESOLVED (3)` - Task completed, payment disbursed
- `STAGE-WITHDRAWN (4)` - Task cancelled by requester

## Usage Examples

### Creating a Performer Profile

```clarity
(contract-call? .taskmarket register-performer "alex-coder" u"Blockchain developer with Clarity expertise")
```

### Posting a Task

```clarity
;; Post task with 1200 STX reward, target completion at block 115000
(contract-call? .taskmarket post-task 
  "NFT Marketplace UI" 
  u"Build responsive React frontend for NFT marketplace"
  u1200000000 ;; 1200 STX in micro-STX
  u115000)
```

### Submitting an Offer

```clarity
(contract-call? .taskmarket submit-offer 
  u1 
  u"Experienced React developer with 5+ NFT marketplace projects" 
  u1000000000) ;; Offering to do it for 1000 STX
```

### Resolving a Task

```clarity
;; Requester releases payment to performer
(contract-call? .taskmarket resolve-task u1)
```

## Security Considerations

- **Escrow Protection** - Funds locked until task resolution
- **Authorization Guards** - Only requesters can resolve/withdraw their tasks
- **Duplicate Prevention** - Performers cannot submit multiple offers per task
- **Fee Limitations** - Platform revenue share capped at 10%
- **Immutable Ledger** - All transactions permanently recorded on Bitcoin

## Roadmap

- [ ] Milestone-based payment releases
- [ ] Decentralized dispute arbitration system
- [ ] Performer rating and review mechanism
- [ ] Task category taxonomies
- [ ] NFT-based achievement system
- [ ] Cross-chain payment integration (Bitcoin L1)
- [ ] DAO governance for platform parameters

## Contributing

Community contributions are welcomed! To contribute:

1. Fork the repository
2. Create feature branch (`git checkout -b feature/innovative-addition`)
3. Commit changes (`git commit -m 'Add innovative addition'`)
4. Push to branch (`git push origin feature/innovative-addition`)
5. Open Pull Request
