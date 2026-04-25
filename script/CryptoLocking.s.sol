// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "../lib/forge-std/src/Script.sol";
import {CryptoLocking} from "../src/Crypto-Locking.sol";

contract CryptoLockingScript is Script {
    function run() external returns (CryptoLocking) {
        vm.startBroadcast();
        CryptoLocking cryptoLocking = new CryptoLocking();
        vm.stopBroadcast();

        return cryptoLocking;
    }
}