# Smart Contract Analysis: PuppyRaffle

**File**: `src/PuppyRaffle.sol`
**Analysis Date**: 2025-09-29
**Analyzer**: AI Agent

## Executive Summary

This report provides a detailed analysis of the `PuppyRaffle.sol` smart contract. The contract facilitates a raffle system where participants can purchase tickets to win a puppy NFT. The winner is chosen pseudo-randomly after a specified duration, receiving both the NFT and a majority of the prize pool, with a portion of the proceeds directed to a fee address.

The analysis has identified several critical vulnerabilities, including reentrancy, denial of service (DoS), and the use of insecure sources for randomness. Additionally, potential issues such as integer overflow, unsafe type casting, and logic errors have been noted. This report will break down these findings in detail and provide recommendations for remediation.

## External Dependencies Research

### OpenZeppelin ERC721
- **Official Documentation**: [https://docs.openzeppelin.com/contracts/4.x/api/token/erc721](https://docs.openzeppelin.com/contracts/4.x/api/token/erc721)
- **Version Used**: 4.x
- **Purpose**: Provides the base implementation for the ERC721 non-fungible token standard, which is used for the puppy NFTs.
- **Key Functions Used**: `_safeMint`, `_exists`, `totalSupply`, `tokenURI`.

### OpenZeppelin Ownable
- **Official Documentation**: [https://docs.openzeppelin.com/contracts/4.x/api/access#Ownable](https://docs.openzeppelin.com/contracts/4.x/api/access#Ownable)
- **Version Used**: 4.x
- **Purpose**: Implements a simple access control mechanism where a single account (the owner) has exclusive rights to perform certain administrative functions.
- **Key Functions Used**: `onlyOwner` modifier, `owner()`, `transferOwnership()`.

### OpenZeppelin Address
- **Official Documentation**: [https://docs.openzeppelin.com/contracts/4.x/api/utils#address](https://docs.openzeppelin.com/contracts/4.x/api/utils#address)
- **Version Used**: 4.x
- **Purpose**: Provides utility functions for working with addresses, such as sending Ether safely.
- **Key Functions Used**: `sendValue`.

### Base64
- **Official Documentation**: Local library, no external documentation.
- **Version Used**: N/A
- **Purpose**: A library for encoding data into Base64, used in this contract to construct the token URI.
- **Key Functions Used**: `encode`.

## Contract Overview

### Purpose
The `PuppyRaffle` contract is designed to manage a raffle for puppy NFTs. Users pay an entrance fee to participate. After a set duration, a winner is selected to receive an NFT and 80% of the prize pool. The remaining 20% is collected as a fee.

### Inheritance Hierarchy
```
- ERC721
- Ownable
- PuppyRaffle
```

### Key State Variables
| Variable | Type | Storage Slot | Purpose |
|---|---|---|---|
| `entranceFee` | `uint256` | 1 | The cost to enter the raffle. |
| `players` | `address[]` | 2 | An array of addresses of the participants. |
| `raffleDuration` | `uint256` | 3 | The duration of the raffle in seconds. |
| `raffleStartTime` | `uint256` | 4 | The timestamp when the raffle started. |
| `previousWinner` | `address` | 5 | The address of the last winner. |
| `feeAddress` | `address` | 6 (packed) | The address where fees are sent. |
| `totalFees` | `uint64` | 6 (packed) | The total accumulated fees. |
| `tokenIdToRarity` | `mapping(uint256 => uint256)` | 7 | Maps a token ID to its rarity value. |
| `rarityToUri` | `mapping(uint256 => string)` | 8 | Maps a rarity value to its image URI. |
| `rarityToName` | `mapping(uint256 => string)` | 9 | Maps a rarity value to its name. |

## Storage Layout Analysis

The contract uses storage packing to save gas by placing `feeAddress` (20 bytes) and `totalFees` (8 bytes) into the same storage slot (slot 6). The other state variables occupy their own slots. The mappings each occupy a slot, but their data is stored at `keccak256(slot_number . key)`.

## Function-by-Function Analysis

### Function: `constructor`
- **Signature**: `constructor(uint256 _entranceFee, address _feeAddress, uint256 _raffleDuration)`
- **Purpose**: Initializes the contract with the entrance fee, fee address, and raffle duration. It also sets up the rarity mappings.
- **Access Control**: Deployer only.
- **Execution Flow**:
    1. Sets `entranceFee`, `feeAddress`, and `raffleDuration`.
    2. Sets `raffleStartTime` to the current `block.timestamp`.
    3. Initializes the `rarityToUri` and `rarityToName` mappings with predefined values for common, rare, and legendary rarities.

### Function: `enterRaffle`
- **Signature**: `enterRaffle(address[] memory newPlayers)`
- **Purpose**: Allows one or more players to enter the raffle.
- **Access Control**: Public, payable.
- **Execution Flow**:
    1. **[@audit-medium] Integer Overflow**: `require(msg.value == entranceFee * newPlayers.length)`: This multiplication could overflow if `newPlayers.length` is large enough, as the contract uses Solidity < 0.8.0.
    2. Adds the `newPlayers` to the `players` array.
    3. **[@audit-high] Denial of Service**: The nested loops to check for duplicates can lead to a DoS if the `players` array becomes very large, as the gas cost will exceed the block gas limit.
- **Findings**:
    - **[@audit-medium] Integer Overflow**: The multiplication to calculate the required `msg.value` is vulnerable to an integer overflow.
    - **[@audit-high] Denial of Service**: The duplicate check mechanism uses a nested loop that can lead to a DoS condition.

### Function: `refund`
- **Signature**: `refund(uint256 playerIndex)`
- **Purpose**: Allows a player to get a refund of their entrance fee.
- **Access Control**: Public.
- **Execution Flow**:
    1. Retrieves the player's address from the `players` array.
    2. Requires that `msg.sender` is the player at the given index.
    3. **[@audit-high] Reentrancy**: `payable(msg.sender).sendValue(entranceFee)` is called before the player's state is updated (`players[playerIndex] = address(0)`). This creates a classic reentrancy vulnerability. A malicious contract could repeatedly call `refund` to drain the contract's balance.
    4. Sets the player's entry in the `players` array to `address(0)`.
- **Findings**:
    - **[@audit-high] Reentrancy**: The function is vulnerable to a reentrancy attack because it sends Ether before updating the state.

### Function: `getActivePlayerIndex`
- **Signature**: `getActivePlayerIndex(address player) external view returns (uint256)`
- **Purpose**: Returns the index of a player in the `players` array.
- **Access Control**: External view.
- **Execution Flow**:
    1. Loops through the `players` array to find the index of the given `player` address.
    2. **[@audit-low] Logic Error**: Returns `0` if the player is not found. This is ambiguous because `0` is a valid index. A player at index 0 would be indistinguishable from a player who is not in the raffle.
- **Findings**:
    - **[@audit-low] Logic Error**: The return value for a non-existent player is ambiguous.

### Function: `selectWinner`
- **Signature**: `selectWinner()`
- **Purpose**: Selects a winner, mints a puppy NFT, and distributes the prize pool.
- **Access Control**: External.
- **Execution Flow**:
    1. Requires that the raffle duration has passed and there are at least 4 players.
    2. **[@audit-medium] Insecure Randomness**: The winner is selected using `keccak256(abi.encodePacked(msg.sender, block.timestamp, block.difficulty)) % players.length`. This is not a secure source of randomness and can be influenced by miners.
    3. Calculates the prize pool and fee.
    4. **[@audit-low] Unsafe Type-Casting**: `totalFees = totalFees + uint64(fee)`. This is an unsafe down-casting from `uint256` to `uint64`, which could lead to an overflow if `totalFees` exceeds the maximum value of a `uint64`.
    5. **[@audit-medium] Insecure Randomness**: The rarity of the NFT is determined using another insecure hash: `keccak256(abi.encodePacked(msg.sender, block.difficulty)) % 100`.
    6. Deletes the `players` array, resets `raffleStartTime`, and sets the `previousWinner`.
    7. Sends the prize pool to the winner using `winner.call{value: prizePool}("")`.
    8. Mints the NFT to the winner.
- **Findings**:
    - **[@audit-medium] Insecure Randomness**: Both winner selection and rarity determination use insecure sources of randomness.
    - **[@audit-low] Unsafe Type-Casting**: Potential for overflow when casting the fee to `uint64`.
    - **[@audit-low] Hash Collision**: `abi.encodePacked` with arguments of different types can lead to hash collisions.

### Function: `withdrawFees`
- **Signature**: `withdrawFees()`
- **Purpose**: Allows the owner to withdraw the accumulated fees.
- **Access Control**: External.
- **Execution Flow**:
    1. **[@audit-medium] Forced Ether**: `require(address(this).balance == uint256(totalFees), "PuppyRaffle: There are currently players active!")`. This check can be bypassed by forcibly sending Ether to the contract via `selfdestruct`, which would permanently lock the `withdrawFees` function.
    2. Transfers the `totalFees` to the `feeAddress`.
- **Findings**:
    - **[@audit-medium] Forced Ether**: The function can be permanently blocked by forcibly sending Ether to the contract.

### Function: `changeFeeAddress`
- **Signature**: `changeFeeAddress(address newFeeAddress)`
- **Purpose**: Allows the owner to change the fee address.
- **Access Control**: `onlyOwner`.
- **Execution Flow**:
    1. Sets `feeAddress` to `newFeeAddress`.

### Function: `_isActivePlayer`
- **Signature**: `_isActivePlayer() internal view returns (bool)`
- **Purpose**: Checks if `msg.sender` is an active player.
- **Execution Flow**:
    1. Loops through the `players` array to check for `msg.sender`.
- **Findings**:
    - **[@audit-info] Dead Code**: This function is never called within the contract.

### Function: `tokenURI`
- **Signature**: `tokenURI(uint256 tokenId) public view virtual override returns (string memory)`
- **Purpose**: Returns the metadata URI for a given token ID.
- **Access Control**: Public view.
- **Execution Flow**:
    1. Requires that the token exists.
    2. Retrieves the rarity, image URI, and rarity name for the token.
    3. Constructs a JSON object with the token's metadata and encodes it in Base64 to form the data URI.

## Security Considerations

- **Reentrancy**: The `refund` function is the most critical vulnerability, allowing an attacker to drain the contract's funds.
- **Denial of Service**: The `enterRaffle` function can be used to mount a DoS attack, preventing new players from entering.
- **Insecure Randomness**: The winner selection process is not secure and can be manipulated.
- **Forced Ether**: The `withdrawFees` function can be permanently disabled.

## Summary of Findings

### Critical Findings
- **[@audit-high] Reentrancy in `refund`**: Allows an attacker to drain the contract's funds.
- **[@audit-high] Denial of Service in `enterRaffle`**: Can prevent the raffle from proceeding.

### Medium Findings
- **[@audit-medium] Insecure Randomness**: The winner selection and rarity generation are not secure.
- **[@audit-medium] Forced Ether**: The `withdrawFees` function can be permanently locked.
- **[@audit-medium] Integer Overflow**: Potential for overflow in `enterRaffle`.

### Low Findings
- **[@audit-low] Logic Error in `getActivePlayerIndex`**: Ambiguous return value.
- **[@audit-low] Unsafe Type-Casting**: Potential for overflow in `selectWinner`.
- **[@audit-low] Hash Collision**: Potential for hash collisions in `selectWinner`.

### Informational
- **[@audit-info] Dead Code**: The `_isActivePlayer` function is never used.

## Conclusion

The `PuppyRaffle.sol` contract contains several significant vulnerabilities that need to be addressed. The reentrancy and DoS vulnerabilities are the most critical and should be fixed immediately. The use of insecure randomness should be replaced with a more robust solution like Chainlink VRF. Other issues, such as integer overflow and logic errors, should also be corrected to improve the contract's overall security and reliability.

## References

- **OpenZeppelin Contracts Documentation**: [https://docs.openzeppelin.com/contracts/4.x/](https://docs.openzeppelin.com/contracts/4.x/)
- **Solidity Documentation**: [https://docs.soliditylang.org/](https://docs.soliditylang.org/)
