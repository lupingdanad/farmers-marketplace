
A blockchain-based platform connecting local farmers directly with consumers through transparent, peer-to-peer transactions.

## Overview

This smart contract enables farmers to list their fresh produce on-chain with complete price transparency. Consumers can browse available products, place orders, and complete purchases using STX tokens. The system tracks inventory, manages order fulfillment, and provides dispute resolution mechanisms.

## Core Features

### For Farmers
- **Product Listings**: Register farm products with descriptions, quantities, and pricing
- **Inventory Management**: Track available stock in real-time
- **Order Processing**: Receive and fulfill customer orders
- **Earnings Tracking**: Monitor sales revenue and withdrawal history
- **Profile Management**: Maintain verified farmer credentials

### For Consumers
- **Product Discovery**: Browse all available farm products with detailed information
- **Direct Purchases**: Buy fresh produce directly from farmers
- **Order History**: Track past purchases and delivery status
- **Review System**: Rate completed transactions

### Platform Features
- **Transparent Pricing**: All prices visible on-chain
- **Escrow Protection**: Funds held securely until delivery confirmation
- **Dispute Resolution**: Administrative oversight for problematic transactions
- **Performance Metrics**: Track farmer reliability and product quality
- **Dynamic Inventory**: Automatic stock updates after each sale

## Smart Contract Functions

### Farmer Operations
- Register as a verified farmer
- Add new products with pricing and quantity
- Update product availability and pricing
- Mark orders as delivered
- Withdraw earned funds

### Consumer Operations
- Place product orders
- Confirm successful delivery
- Cancel pending orders
- Rate completed transactions

### Administrative
- Verify farmer accounts
- Resolve transaction disputes
- Remove fraudulent listings
- Update platform parameters

## Data Structures

### Products
- Unique product ID
- Farmer principal
- Name, description, and category
- Price per unit (in microSTX)
- Available quantity
- Total sales count
- Average rating

### Orders
- Order ID
- Buyer and seller principals
- Product reference
- Quantity and total price
- Status (pending/delivered/cancelled/disputed)
- Timestamps

### Farmer Profiles
- Verification status
- Total products listed
- Completed orders
- Average rating
- Total earnings

## Security Features

- Principal-based authentication
- Status validation for all state transitions
- Balance verification before withdrawals
- Owner-only administrative functions
- Overflow protection in calculations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet check
```

### Testing
```bash
clarinet test
```

## Usage Examples

### Register as Farmer
```clarity
(contract-call? .farmers-marketplace register-farmer)
```

### List Product
```clarity
(contract-call? .farmers-marketplace add-product 
  "Organic Tomatoes" 
  "Fresh vine-ripened tomatoes" 
  "Vegetables" 
  u5000000 
  u100)
```

### Place Order
```clarity
(contract-call? .farmers-marketplace place-order u1 u5)
```

## Technical Specifications

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Uses STX as native payment token
- Supports atomic transactions
- Immutable transaction history

## License

MIT License
