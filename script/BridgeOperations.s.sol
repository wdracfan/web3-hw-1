// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {MyERC20} from "../src/MyERC20.sol";
import {TokenBridge} from "../src/TokenBridge.sol";

contract BridgeOperationsScript is Script {
    MyERC20 public tokenA;
    TokenBridge public bridgeA;
    
    MyERC20 public tokenB;
    TokenBridge public bridgeB;
    
    address public admin;
    address public user;

    function deposit(
        address tokenAddress,
        address bridgeAddress,
        uint256 amount,
        string memory destinationChain,
        address recipient
    ) public {
        vm.startBroadcast(user);
        
        MyERC20 token = MyERC20(tokenAddress);
        TokenBridge bridge = TokenBridge(bridgeAddress);
        
        token.approve(bridgeAddress, amount);
        
        bridge.depositTokens(amount, destinationChain, recipient);
        
        console.log(unicode"[DEPOSIT] токенов: %s", amount);
        
        vm.stopBroadcast();
    }

    function mintTokens(
        address tokenAddress,
        address to,
        uint256 amount
    ) public {
        vm.startBroadcast(admin);
        
        MyERC20 token = MyERC20(tokenAddress);
        token.mint(to, amount);
        
        console.log(unicode"[MINT] токенов: %s, куда: %s", amount, to);
        
        vm.stopBroadcast();
    }

    function burnTokens(
        address tokenAddress,
        uint256 amount
    ) public {
        vm.startBroadcast(user);
        
        MyERC20 token = MyERC20(tokenAddress);
        token.burn(amount);
        
        console.log(unicode"[BURN] токенов: %s", amount);
        
        vm.stopBroadcast();
    }

   function run(
        uint256 privateKey,
        address tokenAAddr,
        address bridgeAAddr,
        address tokenBAddr,
        address bridgeBAddr
    ) public {
        admin = vm.rememberKey(privateKey);
        user = admin;

        tokenA = MyERC20(tokenAAddr);
        bridgeA = TokenBridge(bridgeAAddr);
        tokenB = MyERC20(tokenBAddr);
        bridgeB = TokenBridge(bridgeBAddr);
                
        mintTokens(tokenAAddr, user, 1000);
        
        uint256 balanceBefore = tokenA.balanceOf(user);
        console.log(unicode"Баланс до депозита: %s", balanceBefore);
        
        deposit(tokenAAddr, bridgeAAddr, 100, "destination", user);
        
        uint256 balanceAfter = tokenA.balanceOf(user);
        console.log(unicode"Баланс после депозита: %s", balanceAfter);
        console.log(unicode"[BURN] токенов: %s", balanceBefore - balanceAfter);
        
        console.log(unicode"Депозит в мост сделан, дальнейшая обработка на стороне монитора");
    }
}
