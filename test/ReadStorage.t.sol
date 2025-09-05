// SPDX-License-Identifier: MIT
pragma solidity 0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {PasswordStore} from "../src/PasswordStore.sol";
import {DeployPasswordStore} from "../script/DeployPasswordStore.s.sol";

contract ReadStorageTest is Test {
    PasswordStore public passwordStore;
    DeployPasswordStore public deployer;
    address public owner;

    function setUp() public {
        deployer = new DeployPasswordStore();
        passwordStore = deployer.run();
        owner = msg.sender;
    }

    function test_read_password_from_storage() public {
        // The password is in storage slot 1. Slot 0 is the owner's address.
        // For dynamic types like string, the slot stores the length. 
        // The actual data is at keccak256(abi.encode(slot)).
        // However, since the string is short, it's stored directly in the slot.
        bytes32 passwordSlot = vm.load(address(passwordStore), bytes32(uint256(1)));
        console.logBytes32(passwordSlot);

        // The password is "myPassword". Let's check it.
        // The string is right-aligned in the storage slot.
        // To decode, we need to convert the bytes32 to a string.
        string memory password = bytes32ToString(passwordSlot);
        console.log(password);
        assertEq(password, "myPassword");
    }

    // Helper function to convert bytes32 to string
    function bytes32ToString(bytes32 _bytes32) internal pure returns (string memory) {
        uint8 i = 0;
        while (i < 32 && _bytes32[i] != 0) {
            i++;
        }
        bytes memory bytesArray = new bytes(i);
        for (i = 0; i < 32 && _bytes32[i] != 0; i++) {
            bytesArray[i] = _bytes32[i];
        }
        return string(bytesArray);
    }
}
