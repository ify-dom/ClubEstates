# ClubEstates

A smart contract for managing exclusive club venues with membership management, access control, and event hosting capabilities on the Stacks blockchain.

## Overview

ClubEstates enables the creation and management of private, member-only venues with comprehensive access control and event hosting features. Built on the Stacks blockchain using Clarity, this contract provides a decentralized solution for exclusive clubs, private communities, and members-only organizations.

## Features

- **Venue Management**: Create and manage private venues with customizable member capacity
- **Membership Control**: Add, remove, and track members with tiered membership levels and expiration dates
- **Access Control**: Role-based permissions with venue owners and administrators
- **Event Hosting**: Create and manage events with attendance tracking and capacity limits
- **Member-Only Events**: Restrict event access to verified venue members
- **Attendance Tracking**: Register attendees and check-in functionality for event management
- **Flexible Permissions**: Venue owners can delegate administrative privileges
- **Expiration Management**: Time-based membership with automatic expiration checking

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Architecture

The contract consists of four primary data structures:

1. **Venues**: Core venue information including name, owner, capacity, and status
2. **Memberships**: Member tracking with tiers, expiration dates, and active status
3. **Events**: Event details including venue association, timing, and capacity
4. **Event Attendance**: Attendee registration and check-in status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a command line tool
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ClubEstates
```

2. Navigate to the contract directory:
```bash
cd ClubEstates_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage

### Creating a Venue

Create a new private venue with a specified maximum member capacity:

```clarity
(contract-call? .ClubEstates create-venue "Elite Club" u100)
```

**Parameters**:
- `name`: Venue name (string-ascii 100, max 100 characters)
- `max-members`: Maximum number of members allowed (uint)

**Returns**: Venue ID (uint)

### Adding Members

Add a member to a venue with a specific tier and duration:

```clarity
(contract-call? .ClubEstates add-member u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM "gold" u52560)
```

**Parameters**:
- `venue-id`: ID of the venue (uint)
- `member`: Principal address of the member
- `tier`: Membership tier (string-ascii 20, e.g., "gold", "silver", "platinum")
- `duration`: Membership duration in blocks (uint)

**Permissions**: Venue admins only

### Creating Events

Create an event at a venue:

```clarity
(contract-call? .ClubEstates create-event
    u1
    "Annual Gala"
    u1000
    u2000
    u50
    true)
```

**Parameters**:
- `venue-id`: ID of the venue hosting the event (uint)
- `name`: Event name (string-ascii 100)
- `start-time`: Event start time in block height (uint)
- `end-time`: Event end time in block height (uint)
- `max-attendees`: Maximum number of attendees (uint)
- `members-only`: Whether event is restricted to members (bool)

**Returns**: Event ID (uint)

**Permissions**: Venue admins only

### Registering for Events

Register as an attendee for an event:

```clarity
(contract-call? .ClubEstates register-for-event u1)
```

**Parameters**:
- `event-id`: ID of the event (uint)

**Requirements**:
- Event must be active
- Event must have available capacity
- If members-only, caller must be a valid venue member
- Caller must not be already registered

### Event Check-In

Check in an attendee at an event:

```clarity
(contract-call? .ClubEstates check-in-event u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Parameters**:
- `event-id`: ID of the event (uint)
- `attendee`: Principal address of the attendee

**Permissions**: Venue admins only

## Contract Functions Documentation

### Public Functions

#### Venue Management

**`create-venue`**
- Creates a new venue
- Returns: `(ok venue-id)` or error
- Automatically sets creator as owner and admin

**`deactivate-venue`**
- Deactivates a venue
- Parameters: `venue-id`
- Permissions: Venue owner only
- Returns: `(ok true)` or error

**`add-venue-admin`**
- Grants admin privileges to a user
- Parameters: `venue-id`, `admin`
- Permissions: Venue owner only
- Returns: `(ok true)` or error

#### Membership Management

**`add-member`**
- Adds a new member to a venue
- Parameters: `venue-id`, `member`, `tier`, `duration`
- Permissions: Venue admins only
- Validates: Venue capacity, no duplicate memberships
- Returns: `(ok true)` or error

**`remove-member`**
- Removes a member from a venue
- Parameters: `venue-id`, `member`
- Permissions: Venue admins only
- Returns: `(ok true)` or error

#### Event Management

**`create-event`**
- Creates a new event at a venue
- Parameters: `venue-id`, `name`, `start-time`, `end-time`, `max-attendees`, `members-only`
- Permissions: Venue admins only
- Validates: Time constraints, capacity requirements
- Returns: `(ok event-id)` or error

**`register-for-event`**
- Registers caller for an event
- Parameters: `event-id`
- Validates: Event capacity, membership (if required)
- Returns: `(ok true)` or error

**`check-in-event`**
- Checks in an attendee at an event
- Parameters: `event-id`, `attendee`
- Permissions: Venue admins only
- Returns: `(ok true)` or error

**`cancel-event`**
- Cancels an active event
- Parameters: `event-id`
- Permissions: Event organizer or venue admins
- Returns: `(ok true)` or error

### Read-Only Functions

**`get-venue`**
- Retrieves venue information
- Parameters: `venue-id`
- Returns: Venue data or none

**`get-membership`**
- Retrieves membership information
- Parameters: `venue-id`, `member`
- Returns: Membership data or none

**`get-event`**
- Retrieves event information
- Parameters: `event-id`
- Returns: Event data or none

**`get-attendance`**
- Retrieves attendance record
- Parameters: `event-id`, `attendee`
- Returns: Attendance data or none

**`is-venue-admin`**
- Checks if a user is a venue admin
- Parameters: `venue-id`, `user`
- Returns: `true` or `false`

**`is-valid-member`**
- Checks if a user is an active, non-expired member
- Parameters: `venue-id`, `member`
- Returns: `true` or `false`

**`get-venue-nonce`**
- Returns the current venue ID counter
- Returns: uint

**`get-event-nonce`**
- Returns the current event ID counter
- Returns: uint

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action restricted to venue owner |
| u101 | `err-not-found` | Requested resource not found |
| u102 | `err-unauthorized` | User lacks required permissions |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-invalid-params` | Invalid function parameters |
| u105 | `err-venue-full` | Venue has reached maximum capacity |
| u106 | `err-event-full` | Event has reached maximum attendees |
| u107 | `err-not-member` | User is not a venue member |
| u108 | `err-membership-expired` | Membership has expired |
| u109 | `err-event-ended` | Event has already ended |

## Deployment

### Local Testing (Devnet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
(contract-call? .ClubEstates create-venue "Test Venue" u50)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

**Warning**: Mainnet deployments are permanent and irreversible. Ensure comprehensive testing and auditing before deploying.

## Security Notes

### Access Control

- **Venue Owner**: Has ultimate control over venue, can add/remove admins
- **Venue Admins**: Can manage members, create events, and check in attendees
- **Members**: Can access member-only events based on active membership status
- **Public Users**: Can register for public events (members-only flag set to false)

### Best Practices

1. **Membership Duration**: Set appropriate duration values based on expected subscription periods (blocks, not timestamps)
2. **Capacity Planning**: Configure realistic `max-members` and `max-attendees` values
3. **Admin Management**: Carefully vet users before granting admin privileges
4. **Event Timing**: Use block heights for event timing; consider Stacks block time (~10 minutes)
5. **Membership Validation**: Always verify membership status before granting access to restricted resources

### Known Limitations

- No built-in payment or fee collection mechanism
- Membership renewals require manual re-adding
- No bulk operations for member management
- Event cancellation does not notify attendees on-chain
- Block height-based timing may not align perfectly with real-world time

### Audit Status

This contract has not undergone a formal security audit. Use at your own risk in production environments.

## Development

### Project Structure

```
ClubEstates/
├── ClubEstates_contract/
│   ├── contracts/
│   │   └── ClubEstates.clar          # Main contract
│   ├── settings/
│   │   ├── Devnet.toml                # Local development config
│   │   ├── Testnet.toml               # Testnet config
│   │   └── Mainnet.toml               # Mainnet config
│   ├── Clarinet.toml                  # Project configuration
│   └── package.json                   # Dependencies
└── README.md                          # Documentation
```

### Testing

Create test files in the `tests/` directory:

```bash
clarinet test
```

### Code Quality

Run the Clarity checker:

```bash
clarinet check
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is available for use under standard open-source licensing terms. Please review the LICENSE file for details.

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging the security and decentralization of Bitcoin.
