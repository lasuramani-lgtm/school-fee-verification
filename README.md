
A blockchain-based platform that guarantees tuition payments reach verified educational institutions directly, eliminating intermediaries and ensuring transparency in educational funding.

## Overview

This smart contract system creates a trustless environment where parents, students, and schools can interact with confidence. Every payment is recorded on-chain, schools must be verified before receiving funds, and all transactions are transparent and auditable.

## Core Features

### School Registration & Verification
- Educational institutions register with official documentation
- Verification authority approves legitimate schools
- Schools maintain on-chain profiles with payment addresses

### Secure Payment Processing
- Parents/guardians deposit tuition payments for specific students
- Funds are held until school confirms enrollment
- Automatic release to verified school accounts
- Payment history tracked per student

### Enrollment Confirmation
- Schools confirm student enrollment on-chain
- Multi-signature support for institutional accounts
- Payment release triggered by confirmation

### Refund Mechanism
- Disputed payments can be challenged
- Refunds processed for invalid or rejected enrollments
- Automated refund logic with timelock protections

### Payment Tracking
- Complete payment history per student
- School-wide payment records
- Verification status monitoring
- Audit trail for all transactions

## System Architecture

The contract manages three primary entities:
1. **Schools** - Verified educational institutions
2. **Payments** - Tuition payment records
3. **Students** - Enrollment and payment associations

## Security Features

- Only verified schools can receive payments
- Payment disputes require authority intervention
- Timelock mechanisms prevent premature withdrawals
- Role-based access control for administrative functions

## Use Cases

- Parents paying tuition for primary/secondary education
- Scholarship organizations disbursing funds directly
- Government education subsidies with verification
- International student fee management

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Testing**: Clarinet
- **Development**: Clarinet CLI

## Getting Started

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
clarinet test
```

## Contract Functions

### Administrative
- `initialize` - Set up contract with verification authority
- `register-school` - Register new educational institution
- `verify-school` - Approve school for receiving payments
- `revoke-school` - Remove school verification

### Payment Operations
- `submit-payment` - Parent submits tuition payment
- `confirm-enrollment` - School confirms student enrollment
- `release-payment` - Transfer funds to verified school
- `request-refund` - Initiate refund for disputed payment
- `process-refund` - Authority processes refund request

### Query Functions
- `get-school-info` - Retrieve school details
- `get-payment-details` - View payment information
- `get-student-payments` - List all payments for student
- `get-school-balance` - Check school's pending funds
- `is-school-verified` - Check verification status

## Payment Flow

1. School registers and gets verified by authority
2. Parent submits payment with student details
3. School confirms student enrollment
4. Payment automatically releases to school
5. All parties can audit transaction history

## License

MIT License
