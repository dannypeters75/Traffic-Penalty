# Traffic Penalty Management System

A decentralized smart contract system for issuing, tracking, and collecting traffic violation fines on the Stacks blockchain. This contract enables authorized law enforcement officers to issue citations with automated penalty calculations and provides transparent payment tracking and driver history management.

## Overview

The Traffic Penalty Management System is a blockchain-based solution for managing traffic violations, providing transparency, immutability, and automated enforcement of traffic penalties. The system includes features for officer authorization, violation type management, automated late fee calculations, and comprehensive driver record tracking.

## Key Features

- Decentralized violation issuance and tracking
- Automated late payment penalty calculations
- Authorized officer management system
- Configurable violation types with associated fines
- Driver history and record tracking
- Emergency pause functionality
- Transparent payment processing
- Fine collection and withdrawal mechanisms

## Contract Constants

### Fine Parameters
- Minimum fine amount: 1,000,000 microSTX (1 STX)
- Maximum fine amount: 100,000,000 microSTX (100 STX)
- Fine expiry period: 144,000 blocks (approximately 100 days)
- Late penalty rate: 10% per day overdue
- Blocks per day: 1,440 blocks

### Validation Boundaries
- License plate: 3-10 characters
- Badge number: 1-20 characters
- Department name: 1-50 characters
- Violation type name: 1-50 characters
- Description: 1-200 characters
- Location: 1-100 characters

## Error Codes

### Access Control
- `u1001`: Unauthorized access
- `u1007`: Officer not authorized

### Violation Management
- `u1002`: Violation not found
- `u1006`: Invalid violation type
- `u1005`: Violation already paid
- `u1009`: Fine expired

### Payment Processing
- `u1003`: Invalid amount
- `u1004`: Payment failed
- `u1010`: Insufficient balance

### Data Validation
- `u1008`: Invalid license plate
- `u1011`: Invalid input
- `u1012`: Empty string

### Contract State
- `u1013`: Contract paused

## Data Structures

### Violations Map
Stores individual traffic violation records with the following fields:
- Officer ID (principal)
- License plate (string-ascii 10)
- Violation type (string-ascii 50)
- Fine amount (uint)
- Location (string-ascii 100)
- Timestamp (uint)
- Payment status (bool)
- Payment timestamp (optional uint)
- Block height (uint)

### Authorized Officers Map
Registry of law enforcement officers authorized to issue citations:
- Active status (bool)
- Badge number (string-ascii 20)
- Department (string-ascii 50)

### Violation Types Map
Catalog of violation types with associated fines:
- Base fine amount (uint)
- Active status (bool)
- Description (string-ascii 200)

### Driver Records Map
Historical records for each vehicle:
- Total violations count (uint)
- Total fines paid (uint)
- Last violation block height (uint)

## Pre-configured Violation Types

The contract initializes with six common violation types:

1. **Speeding**: 5,000,000 microSTX (5 STX) - Exceeding posted speed limit
2. **Parking**: 2,500,000 microSTX (2.5 STX) - Illegal parking violation
3. **Red Light**: 7,500,000 microSTX (7.5 STX) - Running a red traffic light
4. **Stop Sign**: 6,000,000 microSTX (6 STX) - Failure to stop at stop sign
5. **Reckless Driving**: 15,000,000 microSTX (15 STX) - Reckless or dangerous driving
6. **No Insurance**: 10,000,000 microSTX (10 STX) - Driving without valid insurance

## Public Functions

### Administrative Functions (Owner Only)

#### add-authorized-officer
Registers a new law enforcement officer in the system.

Parameters:
- `officer-id` (principal): Officer's blockchain address
- `badge-number` (string-ascii 20): Officer's badge number
- `department` (string-ascii 50): Officer's department name

Returns: `(response bool uint)`

#### deactivate-officer
Revokes authorization for an existing officer.

Parameters:
- `officer-id` (principal): Officer's blockchain address

Returns: `(response bool uint)`

#### add-violation-type
Creates a new violation type with associated fine amount.

Parameters:
- `type-name` (string-ascii 50): Name of the violation type
- `base-fine` (uint): Base fine amount in microSTX
- `description` (string-ascii 200): Description of the violation

Returns: `(response bool uint)`

#### deactivate-violation-type
Disables a violation type from being used for new citations.

Parameters:
- `type-name` (string-ascii 50): Name of the violation type

Returns: `(response bool uint)`

#### emergency-pause
Temporarily disables all contract operations.

Returns: `(response bool uint)`

#### emergency-resume
Re-enables contract operations after a pause.

Returns: `(response bool uint)`

#### withdraw-funds
Transfers collected fines to a specified recipient.

Parameters:
- `amount` (uint): Amount to withdraw in microSTX
- `recipient` (principal): Recipient's blockchain address

Returns: `(response bool uint)`

### Officer Functions

#### issue-violation
Records a new traffic violation citation. Only authorized officers can call this function.

Parameters:
- `license-plate` (string-ascii 10): Vehicle's license plate number
- `violation-type` (string-ascii 50): Type of violation
- `location` (string-ascii 100): Location where violation occurred

Returns: `(response uint uint)` - Returns the new violation ID on success

### Public Payment Functions

#### pay-violation
Processes payment for an outstanding violation. Calculates and applies late penalties if applicable.

Parameters:
- `violation-id` (uint): ID of the violation to pay

Returns: `(response uint uint)` - Returns the total amount paid on success

## Read-Only Functions

### get-violation
Retrieves complete details of a specific violation.

Parameters:
- `violation-id` (uint): ID of the violation

Returns: Complete violation record or none

### get-officer-info
Fetches information about an authorized officer.

Parameters:
- `officer-id` (principal): Officer's blockchain address

Returns: Officer information or none

### get-violation-type
Returns details for a specific violation type.

Parameters:
- `type-name` (string-ascii 50): Name of the violation type

Returns: Violation type details or none

### get-driver-record
Retrieves violation history for a license plate.

Parameters:
- `license-plate` (string-ascii 10): Vehicle's license plate

Returns: Driver record or none

### get-violation-counter
Returns the current violation ID counter value.

Returns: `uint`

### get-total-fines-collected
Returns the cumulative amount of fines collected.

Returns: `uint`

### is-contract-active
Checks if the contract is currently operational.

Returns: `bool`

### is-violation-expired
Determines if a violation has passed its payment deadline.

Parameters:
- `violation-id` (uint): ID of the violation

Returns: `bool`

### calculate-fine-with-penalty
Calculates the total fine including late payment penalties.

Parameters:
- `violation-id` (uint): ID of the violation

Returns: `uint` - Total amount due in microSTX

## Usage Examples

### For Contract Owner

#### Authorizing a New Officer
```clarity
(contract-call? .traffic-penalty add-authorized-officer
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "BADGE12345"
  "Traffic Division")
```

#### Adding a New Violation Type
```clarity
(contract-call? .traffic-penalty add-violation-type
  "seat-belt"
  u3000000
  "Failure to wear seat belt")
```

### For Authorized Officers

#### Issuing a Violation
```clarity
(contract-call? .traffic-penalty issue-violation
  "ABC1234"
  "speeding"
  "Highway 101, Mile Marker 45")
```

### For Drivers

#### Paying a Violation
```clarity
(contract-call? .traffic-penalty pay-violation u1)
```

#### Checking Violation Details
```clarity
(contract-call? .traffic-penalty get-violation u1)
```

#### Viewing Driver Record
```clarity
(contract-call? .traffic-penalty get-driver-record "ABC1234")
```

#### Calculating Total Amount Due
```clarity
(contract-call? .traffic-penalty calculate-fine-with-penalty u1)
```

## Security Features

- Owner-only administrative functions with strict access control
- Officer authorization system prevents unauthorized citation issuance
- Input validation for all string and numeric parameters
- Protection against zero address and burn address usage
- Emergency pause mechanism for critical situations
- Balance verification before payment processing
- Immutable violation records after issuance

## Late Payment Penalties

The system automatically calculates late payment penalties based on:
- Violations expire after 144,000 blocks (approximately 100 days)
- After expiration, a 10% penalty is added per day overdue
- Penalties are calculated automatically when checking amount due
- Penalties are applied during payment processing

Formula: `Total Due = Base Fine + (Base Fine × Days Overdue × 10%)`

## Deployment Considerations

1. The contract owner is set to the deployer's address (`tx-sender`)
2. Six common violation types are pre-configured at deployment
3. Contract starts in active state
4. No officers are authorized by default - must be added post-deployment
5. Violation counter starts at 0

## Best Practices

1. Regularly review and update violation types and fine amounts
2. Maintain accurate officer authorization records
3. Use emergency pause only when necessary
4. Implement proper off-chain systems for license plate verification
5. Maintain backup records of all violations for legal compliance
6. Regularly withdraw collected fines to designated treasury
7. Monitor for expired violations and follow up with drivers
8. Ensure officers understand proper violation type selection