A decentralized blockchain solution connecting donors directly with verified humanitarian aid requests in real time. This platform enables transparent, traceable, and efficient distribution of resources to those in need.

## Overview

This smart contract system powers a transparent humanitarian aid ecosystem where:

- Aid organizations register verified relief requests with specific needs
- Donors browse active requests and contribute directly to causes
- All transactions are recorded immutably on the blockchain
- Request status updates reflect real-time fulfillment progress
- Complete transparency ensures accountability for all parties

## Core Features

### Aid Request Management
- Organizations create detailed relief requests with specific resource needs
- Each request includes target amount, category, location, and urgency level
- Requests track current funding status and fulfillment progress
- Automatic status updates when funding goals are reached

### Direct Donor Matching
- Donors search and filter requests by category, location, or urgency
- Contribute any amount to specific verified requests
- View complete contribution history and impact metrics
- Receive confirmation of successful donations

### Verification System
- Organizations undergo verification before posting requests
- Moderators validate request authenticity
- Track verified vs. unverified entities
- Request status updates require authorization

### Transparency & Accountability
- All contributions permanently recorded on-chain
- Public audit trail for every transaction
- Real-time funding progress visible to all users
- Historical data accessible for analysis

## Technical Architecture

### Data Structures

**Organizations**
- Unique identifier and name
- Wallet address for receiving funds
- Verification status and timestamp
- Total requests created
- Total funds received

**Aid Requests**
- Sequential request identifier
- Associated organization
- Detailed description and category
- Target funding amount
- Current funding status
- Location and urgency level
- Creation timestamp
- Active/fulfilled/cancelled status

**Donations**
- Unique donation identifier
- Donor and recipient details
- Contribution amount
- Associated request
- Timestamp

### Security Model

- Owner-controlled platform operations
- Organization registration requires approval
- Request verification by authorized moderators
- Protected fund transfers with error handling
- Immutable contribution records

## Usage

### For Organizations
1. Register organization profile
2. Wait for verification approval
3. Create aid requests with detailed needs
4. Receive direct contributions
5. Update request status as goals are met

### For Donors
1. Browse active aid requests
2. Filter by category, location, or urgency
3. Contribute to specific requests
4. Track donation impact
5. View complete contribution history

### For Platform Administrators
1. Verify organization legitimacy
2. Moderate request content
3. Monitor platform statistics
4. Ensure system integrity

## Contract Functions

### Public Functions
- `register-organization`: Sign up as aid organization
- `create-aid-request`: Post new relief request
- `contribute-to-request`: Donate to specific request
- `update-request-status`: Change request state
- `verify-organization`: Approve organization (moderator only)

### Read-Only Functions
- `get-organization`: Retrieve organization details
- `get-request`: Fetch specific request information
- `get-donation`: View donation details
- `get-organization-requests`: List all requests from organization
- `get-donor-contributions`: View donor's contribution history
- `get-platform-stats`: Access overall platform metrics

## Configuration

Smart contract deployed on Stacks blockchain using Clarity language. Configuration details available in `Clarinet.toml`.

## Development

Built with Clarinet development environment for Clarity smart contracts.

### Prerequisites
- Clarinet CLI
- Stacks blockchain knowledge
- Clarity language familiarity

### Testing
```bash
clarinet check
clarinet test
```

## Impact Metrics

The platform tracks:
- Total organizations registered
- Total aid requests created
- Total donations made
- Total funds distributed
- Average donation size
- Request fulfillment rate
- Geographic distribution of aid

## Future Enhancements

- Multi-token support beyond STX
- Milestone-based fund release
- Organization reputation scores
- Donor recognition system
- Mobile application integration
- Real-time notification system
- Advanced analytics dashboard

## License

Open source humanitarian aid platform built on Stacks blockchain.
