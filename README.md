# Feature Flag Archaeologist

A Clarity smart contract system for managing, analyzing, and safely removing legacy feature flags that have been in production for extended periods.

## Overview

Feature Flag Archaeologist is a decentralized system built on the Stacks blockchain that helps development teams identify, assess, and remove ancient feature flags. The system provides two core contracts that work together to manage feature flag lifecycle and risk assessment.

## Problem Statement

Many software projects accumulate feature flags over time, with some flags remaining "temporarily" toggled for years. These abandoned flags create technical debt, increase code complexity, and can lead to:

- **Code Bloat**: Unused conditional logic cluttering the codebase
- **Hidden Dependencies**: Flags depending on other flags or environment variables
- **Production Risks**: Mysterious outages when old flags are finally removed
- **Maintenance Burden**: Difficulty understanding which flags are still relevant

## System Architecture

The Feature Flag Archaeologist system consists of two complementary smart contracts:

### 1. Toggle Removal Risk Assessor (`toggle-removal-risk-assessor.clar`)

This contract predicts and assesses the risk level associated with removing specific feature flags. It tracks:

- Flag metadata (name, age, toggle count, last modified timestamp)
- Risk scores based on usage patterns and dependencies
- Removal approval workflows
- Historical risk assessments

### 2. Flag Dependency Untangler (`flag-dependency-untangler.clar`)

This contract maps the complex web of dependencies between feature flags, environment variables, and other system components. It provides:

- Dependency graph management
- Circular dependency detection
- Impact analysis for flag removal
- Dependency resolution strategies

## Key Features

- **Immutable Audit Trail**: All flag assessments and removals are recorded on-chain
- **Risk Scoring Algorithm**: Automated risk calculation based on multiple factors
- **Dependency Mapping**: Visual representation of flag interdependencies
- **Approval Workflows**: Multi-signature support for critical flag removals
- **Historical Analysis**: Track flag lifecycle from creation to removal

## Smart Contract Functions

### Toggle Removal Risk Assessor

- `register-flag`: Register a new feature flag for tracking
- `assess-risk`: Calculate risk score for flag removal
- `approve-removal`: Mark a flag as approved for removal
- `get-flag-info`: Retrieve complete flag information
- `update-toggle-count`: Increment usage counter

### Flag Dependency Untangler

- `register-dependency`: Record a dependency relationship
- `map-flag-dependencies`: Get all dependencies for a flag
- `check-circular-dependency`: Detect circular reference chains
- `resolve-dependency-chain`: Calculate removal order
- `remove-dependency`: Clean up resolved dependencies

## Use Cases

1. **Legacy Code Cleanup**: Identify flags older than a specified threshold
2. **Pre-deployment Validation**: Ensure flag removal won't break production
3. **Team Coordination**: Track which flags are being reviewed for removal
4. **Compliance Auditing**: Maintain records of why flags were kept or removed

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin L2)
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Testnet Compatible**: Yes
- **Mainnet Ready**: Yes

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for contract deployment
- Node.js (for testing framework)

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Feature-Flag-Archaeologist

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
clarinet test
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/toggle-removal-risk-assessor_test.ts
clarinet test tests/flag-dependency-untangler_test.ts
```

## Security Considerations

- **Access Control**: Only authorized principals can approve flag removals
- **Data Validation**: All inputs are validated before processing
- **Reentrancy Protection**: Contracts follow check-effects-interaction pattern
- **Integer Overflow**: Uses Clarity's built-in overflow protection

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass (`clarinet check` and `clarinet test`)
5. Submit a pull request with detailed description

## Roadmap

- [ ] Integration with popular CI/CD platforms
- [ ] Web dashboard for visualizing flag dependencies
- [ ] Automated flag age monitoring
- [ ] Machine learning risk prediction model
- [ ] Multi-chain support

## License

MIT License - see LICENSE file for details

## Contact

For questions, issues, or contributions, please open an issue in the GitHub repository.

## Acknowledgments

Built with [Clarinet](https://github.com/hirosystems/clarinet) and the Stacks blockchain ecosystem.

---

**Warning**: Always test flag removals in staging environments before applying to production. This tool provides guidance but cannot guarantee zero-risk deployments.
