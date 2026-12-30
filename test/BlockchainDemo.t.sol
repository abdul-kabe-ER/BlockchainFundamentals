// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BlockchainDemo} from "../src/BlockchainDemo.sol";

/// @dev Minimal cheatcode interface — forge-std use nahi kiya gaya.
interface Vm {
    function prank(address) external;
    function startPrank(address) external;
    function stopPrank() external;
    function deal(address, uint256) external;
    function expectRevert(bytes4) external;
    function expectRevert(bytes calldata) external;
    function expectEmit(bool, bool, bool, bool) external;
    function warp(uint256) external;
}

contract BlockchainDemoTest {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    BlockchainDemo internal demo;
    uint256 internal constant DIFFICULTY = 2;

    event BlockMined(uint256 indexed index, bytes32 indexed hash, bytes32 previousHash, uint256 nonce, string data);

    function setUp() public {
        demo = new BlockchainDemo(DIFFICULTY);
    }

    /*//////////////////////////////////////////////////////////////
                              ASSERT HELPERS
    //////////////////////////////////////////////////////////////*/
    function assertEq(uint256 a, uint256 b) internal pure {
        require(a == b, "assertEq(uint) failed");
    }

    function assertEq(bytes32 a, bytes32 b) internal pure {
        require(a == b, "assertEq(bytes32) failed");
    }

    function assertTrue(bool condition) internal pure {
        require(condition, "assertTrue failed");
    }

    function assertFalse(bool condition) internal pure {
        require(!condition, "assertFalse failed");
    }

    /*//////////////////////////////////////////////////////////////
                                 TESTS
    //////////////////////////////////////////////////////////////*/
    function testGenesisBlockExistsOnDeploy() public view {
        assertEq(demo.getBlockCount(), 1);
        BlockchainDemo.Block memory genesis = demo.getBlock(0);
        assertEq(genesis.index, 0);
        assertEq(genesis.previousHash, bytes32(0));
        require(keccak256(bytes(genesis.data)) == keccak256(bytes("Genesis Block")), "genesis data mismatch");
        assertTrue(genesis.hash != bytes32(0));
    }

    function testMineBlockAddsBlockWithPreviousHashLink() public {
        BlockchainDemo.Block memory genesis = demo.getBlock(0);

        bytes32 newHash = demo.mineBlock("Kabeer ne Ahmed ko 5 coins bheje");

        assertEq(demo.getBlockCount(), 2);
        BlockchainDemo.Block memory mined = demo.getBlock(1);
        assertEq(mined.index, 1);
        // Naye block ka previousHash genesis ke hash ke barabar hona chahiye —
        // yehi link chain ko chain banata hai.
        assertEq(mined.previousHash, genesis.hash);
        assertEq(mined.hash, newHash);
    }

    function testMinedHashMeetsDifficulty() public {
        demo.mineBlock("proof of work test");
        BlockchainDemo.Block memory mined = demo.getLatestBlock();
        // Difficulty 2 => hash < 2^(256-8), yani pehle 2 hex digits zero.
        uint256 target = uint256(1) << (256 - (DIFFICULTY * 4));
        assertTrue(uint256(mined.hash) < target);
    }

    function testChainIsValidAfterMiningSeveralBlocks() public {
        demo.mineBlock("pehla transaction");
        vm.warp(block.timestamp + 100);
        demo.mineBlock("doosra transaction");
        vm.warp(block.timestamp + 100);
        demo.mineBlock("teesra transaction");

        assertEq(demo.getBlockCount(), 4);
        assertTrue(demo.isChainValid());

        // Har block ka previousHash pichhle block ke hash se match kare.
        for (uint256 i = 1; i < demo.getBlockCount(); i++) {
            assertEq(demo.getBlock(i).previousHash, demo.getBlock(i - 1).hash);
        }
    }

    function testCalculateHashIsDeterministicAndSensitive() public view {
        bytes32 h1 = demo.calculateHash(1, 12345, "data", bytes32(uint256(7)), 42);
        bytes32 h2 = demo.calculateHash(1, 12345, "data", bytes32(uint256(7)), 42);
        // Ek hi input => hamesha ek hi hash.
        assertEq(h1, h2);

        // Data mein zara si tabdeeli => poora hash badal jata hai.
        bytes32 h3 = demo.calculateHash(1, 12345, "data!", bytes32(uint256(7)), 42);
        assertTrue(h1 != h3);

        // Nonce badalne se bhi hash badal jata hai — mining isi par chalti hai.
        bytes32 h4 = demo.calculateHash(1, 12345, "data", bytes32(uint256(7)), 43);
        assertTrue(h1 != h4);
    }

    function testVerifyBlockReturnsTrueForMinedBlock() public {
        demo.mineBlock("verify me");
        assertTrue(demo.verifyBlock(0));
        assertTrue(demo.verifyBlock(1));
    }

    function testVerifyBlockRevertsOnInvalidIndex() public {
        vm.expectRevert(abi.encodeWithSelector(BlockchainDemo.BlockchainDemo__InvalidIndex.selector, 99, 1));
        demo.verifyBlock(99);
    }

    function testMineBlockRevertsOnEmptyData() public {
        vm.expectRevert(BlockchainDemo.BlockchainDemo__EmptyData.selector);
        demo.mineBlock("");
    }

    function testMineBlockEmitsEvent() public {
        vm.expectEmit(false, false, false, false);
        emit BlockMined(1, bytes32(0), bytes32(0), 0, "event test");
        demo.mineBlock("event test");
    }

    function testGetBlockRevertsOnInvalidIndex() public {
        vm.expectRevert(abi.encodeWithSelector(BlockchainDemo.BlockchainDemo__InvalidIndex.selector, 5, 1));
        demo.getBlock(5);
    }
}
