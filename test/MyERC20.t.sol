// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MyERC20} from "../src/MyERC20.sol";

contract MyERC20Test is Test {
    MyERC20 public token;
    
    address public admin = address(1);
    address public minter = address(2);
    address public burner = address(3);
    address public user = address(4);

    function setUp() public {
        token = new MyERC20("MyToken", "MYTKN", admin);
    }

    function testInitialSetup() public {
        assertEq(token.name(), "MyToken");
        assertEq(token.symbol(), "MYTKN");
        
        assertTrue(token.hasRole(token.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(token.hasRole(token.MINTER_ROLE(), admin));
        assertTrue(token.hasRole(token.BURNER_ROLE(), admin));
    }

    function testMintingByAdmin() public {
        vm.prank(admin);
        token.mint(user, 1000);
        assertEq(token.balanceOf(user), 1000);
        assertEq(token.totalSupply(), 1000);
    }

    function testBurningByAdmin() public {
        vm.prank(admin);
        token.mint(admin, 1000);
        
        vm.prank(admin);
        token.burn(500);
        assertEq(token.balanceOf(admin), 500);
        assertEq(token.totalSupply(), 500);
    }
}
