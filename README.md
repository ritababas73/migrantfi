
A portable payroll system built on the Stacks blockchain using Clarity smart contracts, designed specifically for migrant workers to manage their earnings across borders.

## Overview

MigrantFi provides a decentralized wallet system that enables migrant workers to:
- Receive payroll payments directly on-chain
- Maintain verified worker identity and employment records
- Transfer funds securely across borders
- Track payment history and earnings
- Manage emergency contacts and beneficiaries

## Features

### Core Functionality
- **Worker Registration**: Secure identity verification and profile creation
- **Payroll Management**: Direct employer-to-worker payment processing
- **Fund Transfers**: Secure cross-border money transfers
- **Payment History**: Complete transaction and earnings tracking
- **Emergency Contacts**: Beneficiary management for fund access
- **Multi-Currency Support**: Handle various payment denominations

### Smart Contract Functions

#### Worker Management
- `register-worker`: Create new worker profile
- `update-worker-info`: Modify worker details
- `verify-worker-identity`: Identity verification process
- `get-worker-info`: Retrieve worker profile data

#### Payroll Operations
- `add-employer`: Register new employer
- `process-payroll`: Execute salary payments
- `set-payment-schedule`: Configure recurring payments
- `get-payment-history`: View transaction records

#### Transfer System
- `transfer-funds`: Send money to other workers or addresses
- `request-withdrawal`: Initiate fund withdrawal
- `add-beneficiary`: Set emergency contact/recipient
- `emergency-transfer`: Special transfer for emergencies

#### Financial Tracking
- `get-balance`: Check current wallet balance
- `calculate-earnings`: Compute total earnings over period
- `generate-statement`: Create financial summary
- `track-remittances`: Monitor cross-border transfers

## Project Structure

```
migrantfi/
├── contracts/
│   └── migrant-wallet.clar    # Main smart contract
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd migrantfi
   ```

2. Check contract syntax:
   ```bash
   clarinet check
   ```

3. Run tests:
   ```bash
   clarinet test
   ```

### Usage

#### Register as a Worker
```clarity
(contract-call? .migrant-wallet register-worker 
  "John Doe" 
  "Construction Worker" 
  "passport-hash-123")
```

#### Employer Adds Payroll
```clarity
(contract-call? .migrant-wallet process-payroll 
  'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE 
  u1000000)
```

#### Transfer Funds
```clarity
(contract-call? .migrant-wallet transfer-funds 
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG 
  u500000)
```

## Security Features

- Identity verification requirements
- Multi-signature emergency access
- Transparent transaction logging
- Immutable payment records
- Secure fund custody

## Development

### Contract Development
The main smart contract is located in `contracts/migrant-wallet.clar` and implements all core functionality using pure Clarity code without external dependencies.

### Testing
Run the test suite with:
```bash
clarinet test
```

### Deployment
Deploy to different networks using the configuration files in the `settings/` directory.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure they pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions, please open an issue in the GitHub repository.

---

**MigrantFi** - Empowering migrant workers through blockchain technology 🌍