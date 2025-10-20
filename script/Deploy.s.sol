// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {MyERC20} from "../src/MyERC20.sol";
import {TokenBridge} from "../src/TokenBridge.sol";

contract DeployScript is Script {
    MyERC20 public tokenA;
    TokenBridge public bridgeA;
    
    MyERC20 public tokenB;
    TokenBridge public bridgeB;
    
    address public admin;

    function run(uint256 privateKey) public {
        admin = vm.rememberKey(privateKey);
        vm.startBroadcast(admin);

        tokenA = new MyERC20("Token A", "TKNA", admin);
        bridgeA = new TokenBridge(tokenA, admin);
        tokenB = new MyERC20("Token B", "TKNB", admin);
        bridgeB = new TokenBridge(tokenB, admin);
        
        tokenA.addBurner(address(bridgeA));
        tokenB.addMinter(address(bridgeB));

        vm.stopBroadcast();
        
        console.log("Token A:", address(tokenA));
        console.log("Bridge A:", address(bridgeA));
        console.log("Token B:", address(tokenB));
        console.log("Bridge B:", address(bridgeB));
    }
}
