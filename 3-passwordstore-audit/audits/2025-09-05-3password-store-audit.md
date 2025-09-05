---
title: 3-Password-Store Audit Report
author: Rionaldi
date: September 5, 2025
header-includes:
  - \usepackage{titling}
  - \usepackage{graphicx}
---

\begin{titlepage}
    \centering
    \begin{figure}[h]
        \centering
        \includegraphics[width=0.5\textwidth]{logo.pdf}
    \end{figure}
    \vspace*{2cm}
    {\Huge\bfseries 3-Password-Store Audit Report\par}
    \vspace{1cm}
    {\Large Version 1.0\par}
    \vspace{2cm}
    {\Large\itshape Rionaldi\par}
    \vfill
    {\large \today\par}
\end{titlepage}

\maketitle

# Table of Contents
- [Table of Contents](#table-of-contents)
- [Disclaimer](#disclaimer)
- [Executive Summary](#executive-summary)
- [Protocol Summary](#protocol-summary)
  - [Roles](#roles)
- [Audit Scope](#audit-scope)
- [Risk Classification](#risk-classification)
- [Summary of Findings](#summary-of-findings)
- [Detailed Findings](#detailed-findings)
  - [H-01: Missing Access Control on `setPassword`](#h-01-missing-access-control-on-setpassword)
  - [M-01: Private Data is Public on the Blockchain](#m-01-private-data-is-public-on-the-blockchain)
- [About the Auditor](#about-the-auditor)

# Disclaimer

This report is provided for educational and informational purposes only. The information contained herein is not intended to be, and should not be construed as, legal, financial, or investment advice. The contents of this report are based on the information available at the time of the audit and may not be complete or accurate. The authors of this report disclaim any and all liability for any loss or damage of any kind, whether direct, indirect, or consequential, arising out of or in connection with the use of this report or its contents.

# Executive Summary
This report details the findings of a security audit of the `PasswordStore` smart contract. The audit identified two vulnerabilities, one of which is of **High** severity. The `PasswordStore` contract is intended to allow a user to store a private password on the blockchain. However, the identified vulnerabilities completely undermine this functionality.

The most critical vulnerability is a **Missing Access Control** on the `setPassword` function, which allows any user to change the password. Additionally, the contract stores the password in a way that is **publicly readable** on the blockchain, which is a medium-severity vulnerability.

It is recommended that the developers address these issues immediately to prevent the loss of user funds and data.

# Protocol Summary

The `PasswordStore` contract is intended to allow a user to store a private password on the blockchain.

## Roles
- **Owner**: The user who can set the password and read the password.
- **Outsiders**: No one else should be able to set or read the password.

# Audit Scope 
The scope of this audit is limited to the `PasswordStore.sol` contract at commit hash `2e8f81e263b3a9d18fab4fb5c46805ffc10a9990`.

- **File:** `src/PasswordStore.sol`

# Risk Classification

|            |        | Impact |        |     |
| ---------- | ------ | ------ | ------ | --- |
|            |        | High   | Medium | Low |
|            | High   | H      | H/M    | M   |
| Likelihood | Medium | H/M    | M      | M/L |
|            | Low    | M      | M/L    | L   |

# Summary of Findings
| ID   | Title                                    | Severity   |
| ---- | ---------------------------------------- | ---------- |
| H-01 | Missing Access Control on `setPassword`  | **High**   |
| M-01 | Private Data is Public on the Blockchain | **Medium** |

# Detailed Findings

## H-01: Missing Access Control on `setPassword`

**Severity:** High

**Description:** The `setPassword` function lacks any access control mechanism, such as an `onlyOwner` modifier. This allows any external account to call this function and overwrite the stored password.

**Impact:** A malicious actor can change the password at any time, effectively locking the owner out of their own password. This completely breaks the core functionality of the contract.

**Proof of Concept:** The following test case, located in `test/NonOwnerCanSetPassword.t.sol`, demonstrates that a non-owner can successfully call `setPassword`.

```solidity
// test/NonOwnerCanSetPassword.t.sol
function test_non_owner_can_set_password() public {
    vm.startPrank(attacker);
    string memory newPassword = "hacked";
    passwordStore.setPassword(newPassword);
    vm.stopPrank();

    vm.startPrank(owner);
    string memory actualPassword = passwordStore.getPassword();
    assertEq(actualPassword, newPassword);
}
```

Run the test: 

```bash
forge test --mt test_non_owner_can_set_password -vvvv
```

Which results in the following output, confirming the password was changed by an unauthorized user:
```bash
Ran 1 test for test/NonOwnerCanSetPassword.t.sol:VulnerabilityTest
[PASS] test_non_owner_can_set_password() (gas: 27158)
Traces:
  [27158] VulnerabilityTest::test_non_owner_can_set_password()
    +- [0] VM::startPrank(ECRecover: [0x0000000000000000000000000000000000000001])
    |   +- <- [Return]
    +- [7319] PasswordStore::setPassword("hacked")
    |   +- emit SetNetPassword()
    |   +- <- [Stop]
    +- [0] VM::stopPrank()
    |   +- <- [Return]
    +- [0] VM::startPrank(DefaultSender: [0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38])
    |   +- <- [Return]
    +- [3598] PasswordStore::getPassword() [staticcall]
    |   +- <- [Return] "hacked"
    +- <- [Stop]

Suite result: ok. 1 passed; 0 failed; 0 skipped; finished in 6.82ms (1.14ms CPU time)
```

**Recommended Mitigation:** Implement a strict access control mechanism to ensure that only the owner of the contract can call the `setPassword` function. This can be achieved by adding and applying an `onlyOwner` modifier.

```solidity
modifier onlyOwner() {
    require(msg.sender == s_owner, "Not owner");
    _;
}

function setPassword(string memory newPassword) external onlyOwner {
    s_password = newPassword;
    emit SetNetPassword();
}
```

## M-01: Private Data is Public on the Blockchain

**Severity:** Medium

**Description:** The `s_password` state variable is declared as `private`. However, in the context of a public blockchain like Ethereum, `private` only prevents other contracts from accessing the variable directly. The data is still publicly visible to any off-chain observer.

**Impact:** Anyone can read the password stored in the contract by inspecting the blockchain data. This completely defeats the purpose of a password store.

**Proof of Concept:** A user can use tools like Foundry's `cast` or a simple script to read the storage of the contract and retrieve the password. The test file `test/ReadStorage.t.sol` provides a programmatic demonstration of this vulnerability.

The test function `test_read_password_from_storage` uses the `vm.load` cheatcode to directly read the contents of storage slot 1, where `s_password` is located. The `bytes32` data is then converted into a string, proving the "private" variable is readable.

```solidity
function test_read_password_from_storage() public {
    // The password is in storage slot 1. Slot 0 is the owner's address.
    bytes32 passwordSlot = vm.load(address(passwordStore), bytes32(uint256(1)));
    console.logBytes32(passwordSlot);

    string memory password = bytes32ToString(passwordSlot);
    console.log(password);
    assertEq(password, "myPassword");
}
```

Running the test confirms the password can be read:
```bash
Ran 1 test for test/ReadStorage.t.sol:ReadStorageTest
[PASS] test_read_password_from_storage() (gas: 17876)
Logs:
  0x6d7950617373776f726400000000000000000000000000000000000000000014
  myPassword
```

**Recommended Mitigation:** Do not store sensitive data like passwords on-chain in plain text. If on-chain storage is required, data should be encrypted off-chain before being sent to the contract. The decryption key must never be stored on-chain.

# About the Auditor
**Rionaldi**

I'm an Accounting Student Exploring Decentralized Finance (DeFi) & Smart Contract Security.
