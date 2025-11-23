# TasteChain

A decentralized supply chain protocol built on the Stacks blockchain that tokenizes food product data and provenance information, securing authenticity and safety proofs on-chain. TasteChain enables transparent tracking of food products from origin to consumer, ensuring food safety, authenticity, and supply chain integrity.

## Overview

TasteChain provides a comprehensive solution for managing food supply chains through blockchain technology. By recording product registrations, provenance records, and safety certifications on-chain, TasteChain creates an immutable and transparent audit trail that can be verified by all stakeholders in the food supply chain.

## Features

### Product Management
- **Product Registration**: Register food products with detailed information including name, origin, category, and producer
- **Producer Verification**: Multi-tier producer registration and verification system
- **Product Lifecycle Management**: Activate or deactivate products as needed

### Supply Chain Tracking
- **Provenance Records**: Track each step of a product's journey through the supply chain
- **Location Tracking**: Record geographic location data for each supply chain event
- **Action Logging**: Document handling actions with timestamps and detailed notes
- **Handler Authorization**: Role-based access control for supply chain participants

### Safety Certification
- **Digital Certifications**: Store safety and quality certifications on-chain
- **Certificate Verification**: Contract owner can verify the authenticity of certifications
- **Expiration Tracking**: Monitor certification validity periods
- **Document Hashing**: Store cryptographic hashes of certification documents

### Access Control
- **Owner Privileges**: Contract owner controls producer verification and certification validation
- **Authorized Handlers**: Flexible authorization system for supply chain participants
- **Producer Rights**: Producers maintain control over their registered products

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Name**: TasteChain
- **Version**: 1.0.0

### Data Structures

#### Products
```clarity
{
  product-id: uint,
  name: string-ascii 100,
  producer: principal,
  origin: string-ascii 100,
  category: string-ascii 50,
  created-at: uint,
  active: bool
}
```

#### Provenance Records
```clarity
{
  record-id: uint,
  product-id: uint,
  handler: principal,
  location: string-ascii 100,
  timestamp: uint,
  action: string-ascii 50,
  notes: string-ascii 200
}
```

#### Safety Certifications
```clarity
{
  product-id: uint,
  cert-id: uint,
  cert-type: string-ascii 50,
  issuer: principal,
  issued-at: uint,
  expires-at: uint,
  cert-hash: buff 32,
  verified: bool
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource not found |
| u102 | err-unauthorized | Caller lacks required permissions |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-status | Invalid status provided |
| u105 | err-invalid-producer | Producer not registered |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TasteChain
```

2. Navigate to the contract directory:
```bash
cd TasteChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Register as a Producer

```clarity
(contract-call? .TasteChain register-producer "Organic Farms Co.")
```

### Register a Product

```clarity
(contract-call? .TasteChain register-product
  "Organic Tomatoes"
  "California, USA"
  "Vegetables")
```

### Add Provenance Record

```clarity
(contract-call? .TasteChain add-provenance-record
  u1
  "Distribution Center, New York"
  "Received"
  "Temperature controlled shipment received in good condition")
```

### Add Safety Certification

```clarity
(contract-call? .TasteChain add-safety-certification
  u1
  "USDA Organic"
  u52560
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Query Product Information

```clarity
(contract-call? .TasteChain get-product u1)
```

### Query Provenance Records

```clarity
;; Get total provenance count
(contract-call? .TasteChain get-provenance-count u1)

;; Get specific provenance record
(contract-call? .TasteChain get-product-provenance u1 u0)
```

### Query Safety Certifications

```clarity
;; Get certification count
(contract-call? .TasteChain get-certification-count u1)

;; Get specific certification
(contract-call? .TasteChain get-certification u1 u0)
```

## Contract Functions Documentation

### Public Functions

#### Producer Management

**register-producer**
```clarity
(register-producer (name (string-ascii 100)))
```
Registers a new producer in the system. Returns success on registration.
- **Parameters**: Producer name
- **Returns**: `(ok bool)`
- **Errors**: `err-already-exists` if producer already registered

**verify-producer** (Owner Only)
```clarity
(verify-producer (producer principal))
```
Verifies a registered producer, granting them trusted status.
- **Parameters**: Producer principal address
- **Returns**: `(ok bool)`
- **Errors**: `err-owner-only`, `err-not-found`

#### Product Management

**register-product**
```clarity
(register-product
  (name (string-ascii 100))
  (origin (string-ascii 100))
  (category (string-ascii 50)))
```
Registers a new product in the supply chain. Only registered producers can register products.
- **Parameters**: Product name, origin location, category
- **Returns**: `(ok uint)` - Product ID
- **Errors**: `err-invalid-producer` if caller is not a registered producer

**deactivate-product**
```clarity
(deactivate-product (product-id uint))
```
Deactivates a product. Only the product's producer can deactivate it.
- **Parameters**: Product ID
- **Returns**: `(ok bool)`
- **Errors**: `err-not-found`, `err-unauthorized`

#### Provenance Tracking

**add-provenance-record**
```clarity
(add-provenance-record
  (product-id uint)
  (location (string-ascii 100))
  (action (string-ascii 50))
  (notes (string-ascii 200)))
```
Adds a new provenance record to track product movement or handling.
- **Parameters**: Product ID, location, action type, notes
- **Returns**: `(ok uint)` - Record ID
- **Authorization**: Producer or authorized handler only
- **Errors**: `err-not-found`, `err-unauthorized`

#### Safety Certification

**add-safety-certification**
```clarity
(add-safety-certification
  (product-id uint)
  (cert-type (string-ascii 50))
  (expires-at uint)
  (cert-hash (buff 32)))
```
Adds a safety certification to a product.
- **Parameters**: Product ID, certification type, expiration block height, certificate document hash
- **Returns**: `(ok uint)` - Certification ID
- **Authorization**: Producer or authorized handler only
- **Errors**: `err-not-found`, `err-unauthorized`

**verify-certification** (Owner Only)
```clarity
(verify-certification (product-id uint) (cert-id uint))
```
Verifies the authenticity of a safety certification.
- **Parameters**: Product ID, certification ID
- **Returns**: `(ok bool)`
- **Errors**: `err-owner-only`, `err-not-found`

#### Handler Authorization

**authorize-handler** (Owner Only)
```clarity
(authorize-handler (handler principal))
```
Authorizes a principal to add provenance records and certifications.
- **Parameters**: Handler principal address
- **Returns**: `(ok bool)`
- **Errors**: `err-owner-only`

**revoke-handler** (Owner Only)
```clarity
(revoke-handler (handler principal))
```
Revokes handler authorization.
- **Parameters**: Handler principal address
- **Returns**: `(ok bool)`
- **Errors**: `err-owner-only`

### Read-Only Functions

**get-product**
```clarity
(get-product (product-id uint))
```
Retrieves product information.
- **Returns**: `(ok (optional product-data))`

**get-provenance-record**
```clarity
(get-provenance-record (record-id uint))
```
Retrieves a specific provenance record by ID.
- **Returns**: `(ok (optional record-data))`

**get-product-provenance**
```clarity
(get-product-provenance (product-id uint) (index uint))
```
Retrieves a provenance record by product ID and index.
- **Returns**: `(ok (optional record-data))`

**get-provenance-count**
```clarity
(get-provenance-count (product-id uint))
```
Returns the total number of provenance records for a product.
- **Returns**: `(ok (optional {count: uint}))`

**get-certification**
```clarity
(get-certification (product-id uint) (cert-id uint))
```
Retrieves a specific safety certification.
- **Returns**: `(ok (optional cert-data))`

**get-certification-count**
```clarity
(get-certification-count (product-id uint))
```
Returns the total number of certifications for a product.
- **Returns**: `(ok (optional {count: uint}))`

**is-authorized-handler**
```clarity
(is-authorized-handler (handler principal))
```
Checks if a principal is an authorized handler.
- **Returns**: `(ok bool)`

**get-producer**
```clarity
(get-producer (producer principal))
```
Retrieves producer information.
- **Returns**: `(ok (optional producer-data))`

**get-contract-owner**
```clarity
(get-contract-owner)
```
Returns the contract owner principal.
- **Returns**: `(ok principal)`

**get-product-count**
```clarity
(get-product-count)
```
Returns the total number of products registered.
- **Returns**: `(ok uint)`

**get-total-provenance-count**
```clarity
(get-total-provenance-count)
```
Returns the total number of provenance records across all products.
- **Returns**: `(ok uint)`

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
::deploy_contract TasteChain
```

3. Test contract functions:
```clarity
(contract-call? .TasteChain register-producer "Test Producer")
```

### Testing

Run the test suite:
```bash
clarinet test
```

Run specific tests:
```bash
clarinet test --filter test_name
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate a testnet deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Audit the contract thoroughly before deployment

3. Generate a mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

## Security Notes

### Access Control
- **Contract Owner**: The deployer becomes the contract owner with exclusive rights to verify producers, verify certifications, and manage handler authorizations
- **Producer Verification**: Only verified producers can register products, adding a layer of trust
- **Handler Authorization**: Supply chain handlers must be explicitly authorized by the contract owner

### Best Practices

1. **Producer Verification**: Always verify producers before they register critical products
2. **Handler Management**: Regularly audit authorized handlers and revoke access when no longer needed
3. **Certificate Validation**: Store certificate document hashes (SHA-256) for verification purposes
4. **Expiration Monitoring**: Track certification expiration dates and update as needed
5. **Provenance Completeness**: Ensure all supply chain steps are recorded for complete traceability

### Security Considerations

- **Immutability**: Once written, data cannot be deleted, only marked inactive
- **Block Height**: Timestamps use Stacks block height for tamper-proof time recording
- **Hash Verification**: Certificate hashes should be verified off-chain against actual documents
- **Authorization Checks**: All write operations verify caller permissions
- **Data Validation**: Input length limits prevent data overflow attacks

### Auditing

Before deploying to mainnet:
1. Conduct a thorough security audit of the contract code
2. Test all functions extensively on testnet
3. Review access control mechanisms
4. Validate error handling for edge cases
5. Test with multiple producer and handler accounts
6. Verify provenance record indexing logic
7. Test certification expiration edge cases

### Known Limitations

- No built-in token economics or incentive mechanisms
- No automated certification renewal
- Limited to ASCII string encoding (100-200 character limits)
- No built-in dispute resolution mechanism
- Requires off-chain verification of certificate hashes

## Use Cases

### Food Safety Compliance
Track certifications and inspections throughout the supply chain to ensure regulatory compliance.

### Provenance Verification
Verify the origin and journey of premium or organic food products to prevent fraud.

### Recall Management
Quickly identify and trace affected products in case of safety recalls.

### Consumer Transparency
Enable end consumers to verify product authenticity and supply chain history via QR codes or web interfaces.

### Supply Chain Optimization
Analyze provenance data to identify bottlenecks and optimize logistics.

## License

This project is provided as-is for educational and commercial purposes. Review the license file for specific terms and conditions.

## Contributing

Contributions are welcome. Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## Support

For issues, questions, or contributions, please open an issue in the repository issue tracker.

## Roadmap

Future enhancements under consideration:
- Integration with IoT sensors for automated provenance recording
- Multi-signature authorization for critical operations
- Token-based incentive mechanisms for supply chain participants
- Enhanced querying capabilities for complex supply chain analytics
- Mobile SDK for easy integration with supply chain applications
- Off-chain data storage integration (IPFS/Arweave) for large documents
