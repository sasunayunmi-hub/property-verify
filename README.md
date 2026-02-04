A decentralized system for verifying real estate ownership through NFT-backed property listings, eliminating fraud in property transactions.

## Overview

Property Verify creates an immutable record of property ownership on the blockchain. Each verified property is represented as a unique NFT with metadata containing property details, ownership history, and verification status. This prevents fraudulent listings and ensures buyers can confirm legitimate ownership before transactions.

## Core Features

### Property Registration
- Register properties with unique identifiers
- Store property metadata (address, size, type, value)
- Mint NFT representing property ownership
- Track registration timestamps

### Ownership Verification
- Transfer property ownership through NFT transfers
- Maintain complete ownership history
- Verify current owner before listing
- Prevent unauthorized property claims

### Listing Management
- Create verified listings only by proven owners
- Set listing prices and terms
- Update listing status (active, sold, withdrawn)
- Track listing history per property

### Fraud Prevention
- Ownership validation before any listing
- Immutable property records
- Transparent ownership chain
- Verification badges for authenticated properties

## Contract Functions

### Administrative
- `initialize-contract` - Set up contract parameters
- `update-verification-fee` - Adjust registration costs
- `pause-registrations` - Emergency controls

### Property Management
- `register-property` - Create new property record with NFT
- `update-property-metadata` - Modify property details
- `transfer-property-ownership` - Transfer NFT to new owner
- `revoke-property` - Admin removal of fraudulent entries

### Listing Operations
- `create-listing` - List verified property for sale
- `update-listing-price` - Change asking price
- `complete-sale` - Finalize property transfer
- `cancel-listing` - Remove active listing

### Query Functions
- `get-property-details` - Retrieve property information
- `get-property-owner` - Check current owner
- `get-listing-info` - View listing details
- `get-ownership-history` - Full transfer history
- `verify-property-authenticity` - Validation check

## Data Structures

### Property Record
- property-id (uint)
- owner (principal)
- property-address (string)
- square-footage (uint)
- property-type (string)
- assessed-value (uint)
- registration-date (uint)
- verification-status (bool)

### Listing Record
- listing-id (uint)
- property-id (uint)
- seller (principal)
- list-price (uint)
- listing-date (uint)
- status (string)

## Usage

1. **Register Property**: Owner registers with proof documents, receives NFT
2. **Verify Ownership**: System validates ownership through NFT possession
3. **Create Listing**: Verified owner lists property with price
4. **Complete Sale**: Buyer purchases, NFT transfers, ownership updates
5. **History Tracking**: All transactions recorded immutably

## Security Features

- Only NFT holder can create listings
- Admin controls for fraudulent removal
- Pausable registrations for emergencies
- Fee requirements prevent spam
- Ownership history immutable

## Technical Stack

- Language: Clarity
- Development: Clarinet CLI
- Network: Stacks Blockchain
- Standard: SIP-009 NFT

## Setup

```bash
clarinet console
clarinet check
clarinet test
```

## Testing

Run verification tests:
```bash
clarinet test
```

## License

MIT
