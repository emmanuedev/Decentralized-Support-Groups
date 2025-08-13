# Decentralized Anonymous Support Groups

A privacy-preserving peer support platform built on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract enables the creation and management of anonymous support groups where individuals can seek and provide peer support while maintaining their privacy. The platform uses cryptographic hashing for message content and anonymous identities to protect user privacy.

## Features

### Core Functionality
- **Anonymous Group Creation**: Create support groups with customizable categories and privacy settings
- **Privacy-Preserving Messaging**: Messages are stored as SHA256 hashes to protect content privacy
- **Reputation System**: Users earn reputation through helpful interactions and community support
- **Moderation Tools**: Group creators become moderators with management capabilities
- **Support Mechanism**: Members can show support for helpful messages

### Privacy Features
- **Anonymous Identities**: Users can choose anonymous names within groups
- **Content Hashing**: Message content is hashed before storage on-chain
- **Selective Privacy**: Users choose whether to post anonymously or with their reputation
- **No Personal Data Storage**: No personally identifiable information stored on-chain

### Security Features
- **Access Control**: Only group members can post and view messages
- **Spam Prevention**: Message length limits and reputation requirements
- **Emergency Pause**: Contract owner can pause groups if needed
- **Member Limits**: Configurable maximum group sizes

## Contract Architecture

### Data Structures

#### Support Groups
```clarity
{
  name: (string-utf8 100),
  description: (string-utf8 300),
  category: (string-utf8 50),
  creator: principal,
  member-count: uint,
  is-private: bool,
  created-at: uint,
  is-active: bool
}
```

#### Group Members
```clarity
{
  joined-at: uint,
  anonymous-id: (string-utf8 20),
  reputation: uint,
  is-moderator: bool
}
```

#### Support Messages
```clarity
{
  group-id: uint,
  sender: principal,
  content-hash: (buff 32),
  timestamp: uint,
  support-count: uint,
  is-anonymous: bool
}
```

## Function Reference

### Public Functions

#### Group Management
- `create-support-group(name, description, category, is-private)` - Create a new support group
- `join-support-group(group-id, anonymous-id)` - Join an existing support group
- `deactivate-group(group-id)` - Deactivate a group (moderator only)

#### Messaging
- `post-message(group-id, content-hash, is-anonymous)` - Post a message to a group
- `support-message(message-id)` - Show support for a message

#### Administration
- `set-platform-fee(new-fee)` - Update platform fee (owner only)
- `set-max-group-size(new-size)` - Update maximum group size (owner only)
- `emergency-pause(group-id)` - Emergency pause a group (owner only)

### Read-Only Functions

- `get-group-info(group-id)` - Retrieve group information
- `get-member-info(group-id, member)` - Get member details
- `get-message-info(message-id)` - Retrieve message information
- `get-user-profile(user)` - Get user profile data
- `is-group-member(group-id, user)` - Check group membership
- `get-support-status(message-id, user)` - Check if user supported a message

## Usage Examples

### Creating a Support Group
```clarity
(contract-call? .support-groups create-support-group 
  u"Anxiety Support" 
  u"A safe space for those dealing with anxiety" 
  u"Mental Health" 
  false)
```

### Joining a Group
```clarity
(contract-call? .support-groups join-support-group 
  u1 
  u"AnonymousHelper")
```

### Posting a Message
```clarity
;; Content should be hashed client-side before posting
(contract-call? .support-groups post-message 
  u1 
  0x1234567890abcdef... ;; SHA256 hash of message content
  true) ;; Post anonymously
```

## Privacy Considerations

### Message Privacy
- Message content is never stored in plain text on-chain
- Only SHA256 hashes are stored, requiring off-chain storage for full content
- Messages can be posted anonymously or with reputation attached

### User Privacy
- Users choose anonymous identities within groups
- No personal information is required or stored
- Reputation is tied to the user's address but can be displayed anonymously

### Group Privacy
- Groups can be set as private during creation
- Only members can access group content and member lists
- Moderators control group access and content

## Error Codes

- `u100` - Owner only operation
- `u101` - Resource not found
- `u102` - Resource already exists
- `u103` - Unauthorized operation
- `u104` - Invalid input parameters
- `u105` - Group is full
- `u106` - User is not a group member
- `u107` - Message exceeds length limit

## Security Considerations

### Access Control
- All sensitive operations require proper authorization
- Group membership is verified before allowing message posting
- Moderation actions are restricted to authorized users

### Input Validation
- All user inputs are validated for length and format
- Hash integrity is maintained throughout the system
- Member limits prevent spam and maintain group quality

### Emergency Controls
- Contract owner can pause groups in emergency situations
- Configurable limits can be updated as needed
- Reputation system prevents spam and rewards quality contributions

## Deployment Instructions

1. Deploy the contract to Stacks testnet or mainnet
2. Set initial configuration parameters
3. Configure off-chain components for message storage
4. Implement client-side hashing for message privacy
5. Set up monitoring and analytics systems

## Integration Guide

### Client-Side Implementation
```javascript
// Hash message content before posting
const messageHash = crypto.createHash('sha256')
  .update(messageContent)
  .digest();

// Post message with hash
await contractCall({
  contractName: 'support-groups',
  functionName: 'post-message',
  functionArgs: [groupId, messageHash, isAnonymous]
});
```

### Off-Chain Storage
- Implement IPFS or similar for message content storage
- Store mapping between hashes and content locations
- Ensure proper access controls for private groups

## Testing

Run the test suite using Clarinet:
```bash
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Submit a pull request with detailed description

## License

MIT License - see LICENSE file for details

## Support

For technical support or questions:
- Create an issue on GitHub
- Join our Discord community
- Check the documentation wiki

## Roadmap

- [ ] Enhanced reputation algorithms
- [ ] Group discovery and search
- [ ] Message reactions and threading
- [ ] Integration with identity providers
- [ ] Mobile SDK development
- [ ] Analytics dashboard
- [ ] Multi-language support