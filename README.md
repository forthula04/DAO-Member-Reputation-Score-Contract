# 🏆 DAO Member Reputation Score Contract

A gamified smart contract system that tracks and rewards DAO member participation through reputation scoring, achievements, and leveling mechanics.

## 🌟 Features

### 🎮 Core Gamification
- **Reputation Points**: Earn points for various DAO activities
- **Member Levels**: Progress from Novice to Champion (5 levels)
- **Achievement System**: Unlock badges for milestones
- **Participation Streaks**: Bonus rewards for consistent activity
- **Weighted Voting**: Higher reputation = more voting power

### 📊 Member Tracking
- Vote casting history and statistics
- Proposal creation and management
- Activity logging with timestamps
- Streak tracking and bonuses
- Comprehensive member profiles

### 🗳️ Proposal System
- Create and manage DAO proposals
- Weighted voting based on reputation
- Activity-based voting power calculation
- Proposal lifecycle management

## 🚀 Quick Start

### Deploy the Contract
```bash
clarinet deploy
```

### Join the DAO
```clarity
(contract-call? .dao-member-reputation-score-contract join-dao)
```

### Create a Proposal
```clarity
(contract-call? .dao-member-reputation-score-contract create-proposal "Increase DAO treasury allocation")
```

### Vote on Proposals
```clarity
(contract-call? .dao-member-reputation-score-contract vote-on-proposal u1 true)
```

## 🎯 Reputation System

### 💎 Point Values
- **Voting**: 10 points per vote
- **Creating Proposals**: 25 points per proposal
- **General Participation**: 15 points per activity
- **Streak Bonus**: 5 additional points (after 5+ consecutive activities)

### 🏅 Member Levels
| Level | Name | Reputation Required | Benefits |
|-------|------|-------------------|----------|
| 1 | 🌱 Novice | 0-49 | Basic voting rights |
| 2 | 👤 Member | 50-199 | Enhanced voting weight |
| 3 | 🔧 Contributor | 200-499 | Proposal privileges |
| 4 | 👑 Leader | 500-999 | Advanced governance |
| 5 | 🏆 Champion | 1000+ | Maximum influence |

### 🏆 Achievements
- **First Steps**: Join the DAO
- **Century Club**: Reach 100 reputation points
- **Active Voter**: Cast 10+ votes
- **Power User**: Reach 500 reputation points

## 📖 Contract Functions

### 📝 Public Functions

#### Member Management
- `join-dao()` - Register as a new DAO member
- `participate-in-activity(activity-name)` - Log general participation

#### Proposals
- `create-proposal(title)` - Submit new proposal for voting
- `vote-on-proposal(proposal-id, vote)` - Cast weighted vote
- `close-proposal(proposal-id)` - Finalize proposal voting

#### Administrative
- `set-contract-owner(new-owner)` - Transfer contract ownership
- `emergency-reset-member(member)` - Reset member data (admin only)

### 🔍 Read-Only Functions

#### Member Information
- `get-member-info(member)` - Retrieve complete member profile
- `get-member-level(reputation)` - Calculate level from reputation
- `is-member(member)` - Check DAO membership status
- `calculate-voting-weight(member)` - Get member's voting power

#### DAO Statistics
- `get-dao-stats()` - Overall DAO metrics
- `get-contract-owner()` - Current contract administrator

#### Proposal Data
- `get-proposal-info(proposal-id)` - Proposal details and voting results
- `get-member-vote(proposal-id, member)` - Individual voting records

#### Activity Tracking
- `get-activity-log(member, activity-id)` - Historical activity records

## 🛠️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Testing
```bash
clarinet test
```

### Local Development
```bash
clarinet console
```

## 🎲 Example Usage Flow

1. **Join the DAO** 🎯
   ```clarity
   (contract-call? .dao-member-reputation-score-contract join-dao)
   ```

2. **Create Your First Proposal** 📋
   ```clarity
   (contract-call? .dao-member-reputation-score-contract create-proposal "Fund new marketing initiative")
   ```

3. **Vote on Active Proposals** 🗳️
   ```clarity
   (contract-call? .dao-member-reputation-score-contract vote-on-proposal u1 true)
   ```

4. **Track Your Progress** 📈
   ```clarity
   (contract-call? .dao-member-reputation-score-contract get-member-info tx-sender)
   ```

5. **Log Additional Activities** ⚡
   ```clarity
   (contract-call? .dao-member-reputation-score-contract participate-in-activity "community-call")
   ```

## 🔒 Security Features

- **Access Control**: Owner-only administrative functions
- **Input Validation**: Comprehensive error handling
- **State Management**: Atomic updates and data integrity
- **Membership Verification**: Activity restrictions for non-members

## 📊 Data Structures

### Member Profile
```clarity
{
    reputation-score: uint,
    member-level: uint,
    votes-cast: uint,
    proposals-made: uint,
    participation-streak: uint,
    last-activity-block: uint,
    member-since: uint,
    achievements: (list 10 (string-ascii 32))
}
```

### Activity Log
```clarity
{
    activity-type: (string-ascii 32),
    reputation-earned: uint,
    block-height: uint,
    bonus-applied: bool
}
```

## 🎉 Contributing

This contract demonstrates gamified DAO participation tracking. Feel free to extend with additional features like:
- 💰 Token rewards for high reputation
- 🎖️ More complex achievement trees  
- 📅 Time-based reputation decay
- 🤝 Delegation mechanisms
- 📱 Integration with external platforms

---

**Built with ❤️ for the Stacks ecosystem**
