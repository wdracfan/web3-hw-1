// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {TokenBridge} from "../src/TokenBridge.sol";
import {MyERC20} from "../src/MyERC20.sol";

contract TokenBridgeTest is Test {
    MyERC20 public tokenA;
    TokenBridge public bridgeA;
    
    MyERC20 public tokenB;
    TokenBridge public bridgeB;
    
    address public admin = address(1);
    address public user = address(2);

    function testDeployFourContracts() public {
        tokenA = new MyERC20("Token A", "TKNA", admin);
        bridgeA = new TokenBridge(tokenA, admin);
        tokenB = new MyERC20("Token B", "TKNB", admin);
        bridgeB = new TokenBridge(tokenB, admin);
        
        assertEq(tokenA.name(), "Token A");
        assertEq(tokenA.symbol(), "TKNA");
        
        assertEq(tokenB.name(), "Token B");
        assertEq(tokenB.symbol(), "TKNB");
        
        assertEq(address(bridgeA.token()), address(tokenA));
        assertEq(address(bridgeB.token()), address(tokenB));
        
        assertTrue(tokenA.hasRole(tokenA.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(tokenB.hasRole(tokenB.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(bridgeA.hasRole(bridgeA.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(bridgeB.hasRole(bridgeB.DEFAULT_ADMIN_ROLE(), admin));
    }
    
    function testDepositAndMintFlow() public {
        tokenA = new MyERC20("Token A", "TKNA", admin);
        bridgeA = new TokenBridge(tokenA, admin);
        tokenB = new MyERC20("Token B", "TKNB", admin);
        bridgeB = new TokenBridge(tokenB, admin);
        
        vm.prank(admin);
        tokenA.addMinter(user);
        
        uint256 initialAmount = 1000;
        vm.prank(user);
        tokenA.mint(user, initialAmount);
        
        vm.prank(admin);
        tokenA.addBurner(address(bridgeA));
        
        vm.prank(user);
        tokenA.approve(address(bridgeA), initialAmount);
        
        uint256 depositAmount = 100;
        string memory destinationChain = "ChainB";
        address recipient = address(3);
        
        vm.expectEmit(true, true, true, true, address(bridgeA));
        emit TokenBridge.TokensDeposited(user, depositAmount, 1, destinationChain, recipient);
        
        vm.prank(user);
        bridgeA.depositTokens(depositAmount, destinationChain, recipient);
        
        assertEq(tokenA.balanceOf(user), initialAmount - depositAmount);
        assertEq(tokenA.totalSupply(), initialAmount - depositAmount);
        
        assertEq(bridgeA.depositNonce(), 2);
        
        vm.prank(admin);
        tokenB.addMinter(address(bridgeB));
        
        uint256 recipientInitialBalance = tokenB.balanceOf(recipient);
        
        string memory sourceChain = "ChainA";
        uint256 depositId = 1;
        
        bytes32 depositHash = keccak256(abi.encodePacked(sourceChain, depositId));
        vm.expectEmit(true, true, true, true, address(bridgeB));
        emit TokenBridge.TokensReleased(recipient, depositAmount, depositHash, sourceChain, user);
        
        vm.prank(admin);
        bridgeB.processDeposit(user, recipient, depositAmount, sourceChain, depositId);
        
        assertEq(tokenB.balanceOf(recipient), recipientInitialBalance + depositAmount);
        assertEq(tokenB.totalSupply(), recipientInitialBalance + depositAmount);
        
        assertTrue(bridgeB.processedDeposits(depositHash));
    }
}
