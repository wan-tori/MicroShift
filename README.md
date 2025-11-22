# MicroShift

A decentralized micromobility protocol built on the Stacks blockchain that tokenizes last-mile transportation trends, e-scooter adoption, and shared mobility infrastructure growth.

## Overview

MicroShift is a Clarity smart contract that creates an incentivized ecosystem for micromobility services. The protocol rewards users for completing rides, station operators for providing infrastructure, and tracks comprehensive metrics about shared mobility usage patterns. By tokenizing participation in the micromobility ecosystem, MicroShift encourages sustainable urban transportation solutions.

## Features

- **Fungible Token System**: Native MSHIFT token with 6 decimal precision for rewarding ecosystem participants
- **Station Registry**: Decentralized registry for micromobility hubs with location tracking and capacity management
- **Vehicle Management**: Track individual e-scooters, e-bikes, and other micromobility vehicles
- **Ride Recording**: Comprehensive ride history with distance, duration, and station tracking
- **Reward Distribution**: Automated token minting for rides, station setup, and ongoing station operations
- **User Statistics**: Track individual user metrics including total rides, distance traveled, and tokens earned
- **Operator Analytics**: Monitor station operator performance and rewards
- **Protocol Governance**: Owner-controlled pause mechanism for emergency situations
- **Global Metrics**: Real-time protocol statistics including total rides, stations, and distance traveled

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Token Standard**: SIP-010 compatible fungible token
- **Contract Name**: MicroShift
- **Token Symbol**: MSHIFT
- **Token Decimals**: 6

### Token Economics

- **Ride Reward**: 1 MSHIFT token per completed ride
- **Station Setup Reward**: 5 MSHIFT tokens for registering a new station
- **Daily Station Reward**: 0.1 MSHIFT tokens per block for active stations

### Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Invalid amount provided
- `u104`: Insufficient balance
- `u105`: Unauthorized operation
- `u106`: Station is inactive
- `u107`: Invalid ride parameters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MicroShift
```

2. Navigate to the contract directory:
```bash
cd MicroShift_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### For Station Operators

#### Register a New Station

```clarity
(contract-call? .MicroShift register-station
  "hash-of-gps-coordinates"
  u50) ;; capacity of 50 vehicles
```

Returns the new station ID and mints 5 MSHIFT tokens as a setup reward.

#### Register a Vehicle

```clarity
(contract-call? .MicroShift register-vehicle
  u1        ;; station-id
  "e-scooter") ;; vehicle-type
```

#### Claim Station Rewards

Station operators earn 0.1 MSHIFT per block for active stations:

```clarity
(contract-call? .MicroShift claim-station-rewards u1) ;; station-id
```

#### Toggle Station Status

```clarity
(contract-call? .MicroShift toggle-station-status u1) ;; station-id
```

### For Riders

#### Record a Ride

```clarity
(contract-call? .MicroShift record-ride
  u1   ;; vehicle-id
  u1   ;; start-station
  u2   ;; end-station
  u5   ;; distance in km
  u15) ;; duration in minutes
```

Automatically mints 1 MSHIFT token to the rider and updates all relevant statistics.

#### Check Your Stats

```clarity
(contract-call? .MicroShift get-user-stats tx-sender)
```

Returns:
- Total rides completed
- Total distance traveled
- Tokens earned
- Membership start date

### Token Operations

#### Check Token Balance

```clarity
(contract-call? .MicroShift get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Transfer Tokens

```clarity
(contract-call? .MicroShift transfer
  u1000000                                          ;; 1 MSHIFT (6 decimals)
  tx-sender                                          ;; sender
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM      ;; recipient
  (some 0x01))                                       ;; optional memo
```

### Read-Only Queries

#### Get Station Details

```clarity
(contract-call? .MicroShift get-station u1)
```

#### Get Vehicle Information

```clarity
(contract-call? .MicroShift get-vehicle u1)
```

#### Get Ride Details

```clarity
(contract-call? .MicroShift get-ride u1)
```

#### Get Protocol Statistics

```clarity
(contract-call? .MicroShift get-protocol-stats)
```

Returns global metrics including total rides, stations, distance traveled, token supply, and pause status.

#### Get Operator Statistics

```clarity
(contract-call? .MicroShift get-operator-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `register-station`
**Parameters:**
- `location-hash`: (string-ascii 64) - Hash of GPS coordinates
- `capacity`: uint - Maximum number of vehicles

**Returns:** Station ID

**Description:** Registers a new micromobility station and mints 5 MSHIFT tokens as setup reward.

---

#### `register-vehicle`
**Parameters:**
- `station-id`: uint - ID of the station
- `vehicle-type`: (string-ascii 20) - Type of vehicle (e.g., "e-scooter", "e-bike")

**Returns:** Vehicle ID

**Description:** Registers a vehicle at a station. Only callable by station operator.

---

#### `record-ride`
**Parameters:**
- `vehicle-id`: uint - ID of the vehicle used
- `start-station`: uint - Starting station ID
- `end-station`: uint - Ending station ID
- `distance-km`: uint - Distance traveled in kilometers
- `duration-minutes`: uint - Ride duration in minutes

**Returns:** Ride ID

**Description:** Records a completed ride and mints 1 MSHIFT token to the rider.

---

#### `claim-station-rewards`
**Parameters:**
- `station-id`: uint - ID of the station

**Returns:** Amount of tokens claimed

**Description:** Claims accumulated rewards for operating an active station (0.1 MSHIFT per block).

---

#### `toggle-station-status`
**Parameters:**
- `station-id`: uint - ID of the station

**Returns:** New active status

**Description:** Toggles a station between active and inactive. Only callable by station operator.

---

#### `transfer`
**Parameters:**
- `amount`: uint - Amount to transfer (in micro-tokens)
- `sender`: principal - Sender address
- `recipient`: principal - Recipient address
- `memo`: (optional (buff 34)) - Optional memo

**Returns:** Boolean success

**Description:** Transfers MSHIFT tokens between addresses.

---

#### `pause-protocol`
**Parameters:** None

**Returns:** Boolean success

**Description:** Pauses the protocol (owner only). Prevents station registration, vehicle registration, and ride recording.

---

#### `unpause-protocol`
**Parameters:** None

**Returns:** Boolean success

**Description:** Unpauses the protocol (owner only).

---

### Read-Only Functions

#### `get-balance`
Returns the MSHIFT token balance for an account.

#### `get-total-supply`
Returns the total supply of MSHIFT tokens.

#### `get-name`
Returns "MicroShift Token".

#### `get-symbol`
Returns "MSHIFT".

#### `get-decimals`
Returns u6.

#### `get-token-uri`
Returns the token metadata URI.

#### `get-station`
Returns station details for a given station ID.

#### `get-vehicle`
Returns vehicle details for a given vehicle ID.

#### `get-ride`
Returns ride details for a given ride ID.

#### `get-user-stats`
Returns user statistics including total rides, distance, and tokens earned.

#### `get-operator-stats`
Returns station operator statistics.

#### `get-protocol-stats`
Returns global protocol metrics.

#### `is-paused`
Returns whether the protocol is currently paused.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .MicroShift get-protocol-stats)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the generated deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

6. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Implemented Security Features

- **Access Control**: Station-specific operations restricted to station operators
- **Owner Privileges**: Protocol pause/unpause restricted to contract owner
- **Input Validation**: All public functions validate inputs before execution
- **State Consistency**: Atomic updates ensure consistent state transitions
- **Overflow Protection**: Clarity's built-in integer overflow protection
- **No Reentrancy**: Clarity's design prevents reentrancy attacks

### Best Practices for Users

1. **Station Operators**:
   - Securely store your private keys
   - Regularly claim station rewards to avoid large unclaimed balances
   - Monitor your stations and toggle status if maintenance is needed
   - Verify location hashes before registration

2. **Riders**:
   - Ensure ride parameters are accurate before submission
   - Verify station IDs exist before recording rides
   - Check token balances regularly

3. **Token Holders**:
   - Use hardware wallets for large MSHIFT holdings
   - Verify recipient addresses before transfers
   - Double-check transfer amounts (remember 6 decimal places)

### Known Considerations

- **Reward Economics**: Token emission is uncapped; long-term economics should be monitored
- **Location Privacy**: Station locations are hashed but not encrypted on-chain
- **Ride Validation**: The contract trusts ride data input; consider integrating off-chain verification
- **Station Capacity**: No enforcement mechanism for physical capacity limits
- **Governance**: Single owner model; consider multi-sig or DAO governance for production

### Audit Recommendations

Before mainnet deployment, consider:
- Professional smart contract audit
- Economic model review
- Stress testing with high transaction volumes
- Integration testing with frontend applications
- Review of token distribution strategy

## Development

### Project Structure

```
MicroShift_contract/
├── contracts/
│   └── MicroShift.clar       # Main contract
├── settings/
│   ├── Devnet.toml           # Local development config
│   ├── Testnet.toml          # Testnet config
│   └── Mainnet.toml          # Mainnet config
├── tests/                     # Test files
├── Clarinet.toml             # Project configuration
└── package.json              # Node.js dependencies
```

### Running Tests

```bash
# Run all tests
clarinet test

# Run with coverage
npm test

# Check contract syntax
clarinet check
```

### Contributing

Contributions are welcome! Please ensure:
- All tests pass
- Code follows Clarity best practices
- Documentation is updated
- Security implications are considered

## License

This project is provided as-is for educational and commercial use.

## Resources

- [Clarity Language Documentation](https://docs.stacks.co/clarity)
- [Stacks Blockchain](https://www.stacks.co/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [SIP-010 Fungible Token Standard](https://github.com/stacksgov/sips/blob/main/sips/sip-010/sip-010-fungible-token-standard.md)

## Support

For issues, questions, or contributions, please open an issue in the repository.
