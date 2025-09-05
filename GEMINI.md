# Project Overview

This project is a Solidity-based smart contract application for storing a password. It uses the Foundry framework for development and testing. The core contract, `PasswordStore.sol`, allows a user to store a password and retrieve it. The project includes tests and a deployment script.

**Key Files:**

- `src/PasswordStore.sol`: The main smart contract.
- `test/PasswordStore.t.sol`: Tests for the smart contract.
- `script/DeployPasswordStore.s.sol`: Script for deploying the contract.
- `foundry.toml`: Foundry project configuration.
- `Makefile`: Contains helper commands for building, deploying, and testing.

# Building and Running

**Build:**

```bash
forge build
```

**Run Local Node:**

```bash
make anvil
```

**Deploy (to local node):**

```bash
make deploy
```

**Testing:**

```bash
forge test
```

**Test Coverage:**

```bash
forge coverage
```

# Development Conventions

- The project follows the standard Foundry project structure.
- Contracts are located in the `src` directory.
- Tests are in the `test` directory and end with `.t.sol`.
- Deployment scripts are in the `script` directory.
- The `Makefile` provides a convenient interface for common tasks.

## Bug Reporting Layout

### [S-#] TITLE (Root Cause + Impact)

**Description:**

**Impact:**

**Proof of Concept:**

**Recommended Mitigation:**

# References

[How to write a good audit report](https://github.com/Cyfrin/security-and-auditing-full-course-s23/tree/main)
[How to format audit report](https://github.com/Cyfrin/audit-report-templating?tab=readme-ov-file)
[How to evaluate finding severity](https://docs.codehawks.com/hawks-auditors/how-to-evaluate-a-finding-severity)
