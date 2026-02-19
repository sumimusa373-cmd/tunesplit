
## Overview

Traditional music royalty distribution involves intermediaries, delays, and opacity. TuneSplit eliminates these issues by providing a trustless, transparent system where:

- Multiple collaborators can be assigned specific ownership percentages
- Royalty payments are split automatically according to predefined shares
- All transactions are recorded immutably on the blockchain
- Contributors can claim their earnings at any time
- Track metadata and split information is permanently stored

## Core Features

### Track Registration
Artists can register new tracks with complete metadata including title, artist name, release date, and IPFS content hash for verification.

### Collaborator Management
Each track supports multiple collaborators with customizable percentage splits. The contract ensures total allocation equals 100% before accepting the configuration.

### Automated Payment Distribution
When royalties arrive, the contract automatically calculates each collaborator's share and makes funds available for withdrawal.

### Withdrawal System
Contributors can withdraw their accumulated earnings at any time without requiring approval from other parties.

### Track Analytics
Query total earnings, payment history, and collaborator information for complete transparency.

## Smart Contract Architecture

The contract maintains several key data structures:

- **Tracks Map**: Stores track metadata and configuration
- **Collaborators Map**: Records ownership percentages for each contributor
- **Earnings Map**: Tracks accumulated but unclaimed earnings
- **Payment History**: Maintains complete audit trail of all distributions

## Use Cases

1. **Band Collaborations**: Split streaming revenue among band members
2. **Producer Splits**: Automatically pay producers their agreed percentage
3. **Songwriter Royalties**: Distribute publishing rights payments
4. **Sample Clearances**: Handle ongoing sample usage payments
5. **Remix Contributions**: Split earnings between original artist and remixer

## Security Features

- Owner-only track registration to prevent unauthorized modifications
- Validation of percentage totals to ensure fair distribution
- Reentrancy protection on withdrawal functions
- Immutable track records once registered
- Balance verification before withdrawals

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
cd tunesplit
clarinet check
clarinet test
```

### Deploying a Track

1. Register track with metadata
2. Add collaborators with their respective percentages
3. Verify total allocation equals 100%
4. Submit royalty payments as they arrive
5. Collaborators withdraw earnings independently

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Contract Size**: ~200+ lines
- **Gas Optimization**: Efficient data structures and minimal storage reads

## Future Enhancements

- Multi-currency support beyond STX
- Automated royalty collection from streaming platforms
- Dispute resolution mechanisms
- Time-locked vesting schedules
- Historical analytics and reporting

## License

MIT License - Open source for the music community

## Contact

Built for musicians, by blockchain developers who believe in fair compensation for creative work.
