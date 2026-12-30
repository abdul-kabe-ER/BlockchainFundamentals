// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BlockchainDemo} from "../src/BlockchainDemo.sol";

/// @dev Minimal cheatcode interface — forge-std use nahi kiya gaya.
interface Vm {
    function startBroadcast() external;
    function stopBroadcast() external;
}

/// @title DeployBlockchainDemo
/// @notice BlockchainDemo ko difficulty 2 ke saath deploy karta hai.
/// @dev Chalane ke liye:
///      forge script script/DeployBlockchainDemo.s.sol --rpc-url <RPC_URL> --broadcast --private-key <KEY>
contract DeployBlockchainDemo {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    function run() external returns (BlockchainDemo) {
        vm.startBroadcast();
        BlockchainDemo demo = new BlockchainDemo(2);
        vm.stopBroadcast();
        return demo;
    }
}
