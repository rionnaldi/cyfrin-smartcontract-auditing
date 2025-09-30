# GEMINI.md

## Project Overview

This project is a "Puppy Raffle" smart contract built using the Solidity programming language and the Foundry framework. The core of the project is the `PuppyRaffle.sol` contract, which implements an ERC721 token to represent the puppy NFTs that users can win.

The raffle works as follows:
1.  Users can enter the raffle by calling the `enterRaffle` function and paying an entrance fee.
2.  The raffle runs for a specific duration.
3.  After the duration, a winner is randomly selected.
4.  The winner receives a puppy NFT and a portion of the prize pool.
5.  A fee is taken from the prize pool and sent to a designated fee address.

The project also includes a comprehensive test suite in `test/PuppyRaffleTest.t.sol` to ensure the contract's functionality and security.

## Building and Running

The project uses a `Makefile` to simplify the development process. Here are the key commands:

*   **Install dependencies:**
    ```bash
    make install
    ```
*   **Build the project:**
    ```bash
    make build
    ```
*   **Run tests:**
    ```bash
    make test
    ```
*   **Clean the project:**
    ```bash
    make clean
    ```

## Development Conventions

*   **Smart Contracts:** The main contract is located in the `src` directory.
*   **Tests:** Tests are located in the `test` directory and are written using the Foundry testing framework.
*   **Dependencies:** Dependencies are managed through `forge` and are listed in the `lib` directory.
*   **Configuration:** The `foundry.toml` file contains the project's configuration for the Foundry framework.
