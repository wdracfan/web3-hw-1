// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {MyERC20} from "./MyERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

contract TokenBridge is AccessControl {
    MyERC20 public immutable token;
    
    uint256 public depositNonce;
    
    mapping(bytes32 => bool) public processedDeposits;
    
    event TokensDeposited(
        address indexed sender,
        uint256 amount,
        uint256 depositId,
        string destinationChain,
        address recipient
    );
    
    event TokensReleased(
        address indexed recipient,
        uint256 amount,
        bytes32 depositId,
        string sourceChain,
        address sender
    );
    
    event DepositProcessed(
        bytes32 indexed depositId,
        address indexed processor
    );
    
    constructor(MyERC20 _token, address admin) {
        token = _token;
        
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        
        depositNonce = 1;
    }
    
    function depositTokens(
        uint256 amount,
        string calldata destinationChain,
        address recipient
    ) external {
        token.burnFrom(msg.sender, amount);
        
        uint256 currentDepositId = depositNonce;
        depositNonce++;
        
        emit TokensDeposited(
            msg.sender,
            amount,
            currentDepositId,
            destinationChain,
            recipient
        );
    }
    
    function processDeposit(
        address sender,
        address recipient,
        uint256 amount,
        string calldata sourceChain,
        uint256 depositId
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        bytes32 depositHash = keccak256(abi.encodePacked(sourceChain, depositId));
        
        require(!processedDeposits[depositHash], unicode"Депозит уже обработан");
        
        processedDeposits[depositHash] = true;
        
        token.mint(recipient, amount);
        
        emit TokensReleased(
            recipient,
            amount,
            depositHash,
            sourceChain,
            sender
        );
        
        emit DepositProcessed(depositHash, msg.sender);
    }
}
