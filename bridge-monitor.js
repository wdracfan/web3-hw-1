const { ethers } = require('ethers');

const TOKEN_BRIDGE_ABI = [
  "event TokensDeposited(address indexed sender, uint256 amount, uint256 depositId, string destinationChain, address recipient)",
  "event TokensReleased(address indexed recipient, uint256 amount, bytes32 depositId, string sourceChain, address sender)",
  "event DepositProcessed(bytes32 indexed depositId, address indexed processor)",
  "function depositTokens(uint256 amount, string calldata destinationChain, address recipient) external",
  "function processDeposit(address sender, address recipient, uint256 amount, string calldata sourceChain, uint256 depositId) external",
  "function processedDeposits(bytes32) view returns (bool)"
];

class BridgeMonitor {
  constructor(CONFIG) {
    this.sourceProvider = new ethers.providers.JsonRpcProvider(CONFIG.SOURCE_NETWORK.RPC_URL);
    this.destinationProvider = new ethers.providers.JsonRpcProvider(CONFIG.DESTINATION_NETWORK.RPC_URL);
    
    this.sourceWallet = new ethers.Wallet(CONFIG.SOURCE_NETWORK.PRIVATE_KEY, this.sourceProvider);
    this.destinationWallet = new ethers.Wallet(CONFIG.DESTINATION_NETWORK.PRIVATE_KEY, this.destinationProvider);
    
    this.sourceBridge = new ethers.Contract(
      CONFIG.SOURCE_NETWORK.BRIDGE_ADDRESS,
      TOKEN_BRIDGE_ABI,
      this.sourceWallet
    );
    
    this.destinationBridge = new ethers.Contract(
      CONFIG.DESTINATION_NETWORK.BRIDGE_ADDRESS,
      TOKEN_BRIDGE_ABI,
      this.destinationWallet
    );
    
    console.log('init');
  }
  
  async startMonitoring() {
    console.log('Начинаем мониторить...');
    
    this.sourceBridge.on('TokensDeposited', async (sender, amount, depositId, destinationChain, recipient, event) => {
      console.log(`[DEPOSIT] токенов: ${amount}, от: ${sender} (ID: ${depositId})`);
        
      if (destinationChain === 'destination') {
          await this.processCrossChainTransfer(sender, recipient, amount, depositId);
      } else {
          console.log(`Пропускаем, destination не тот`);
      }
    });
    
    this.destinationBridge.on('DepositProcessed', async (depositId, processor, event) => {
      console.log(`Депозит ${ethers.utils.hexlify(depositId)} обработан ${processor}`);
    });
  }
  
  async processCrossChainTransfer(sender, recipient, amount, depositId) {
    console.log(`Обработка депозита ${depositId}`);
    
    const depositHash = ethers.utils.keccak256(
      ethers.utils.solidityPack(['string', 'uint256'], ['source', depositId])
    );
    
    const isProcessed = await this.destinationBridge.processedDeposits(depositHash);
    if (isProcessed) {
      logger.warn(`Депозит ${depositId} уже обработан, пропускаем`);
      return;
    }
    
    const tx = await this.destinationBridge.processDeposit(
      sender,
      recipient,
      amount,
      'source',
      depositId,
      { gasLimit: 500000 }
    );
    
    console.log(`Создали транзакцию: ${tx.hash}`);
    
    const receipt = await tx.wait();
    console.log(`Депозит ${depositId} обработан, транзакция: ${receipt.transactionHash}`);
  }
  
  async stopMonitoring() {
    console.log('Останавливаем монитор...');
    this.sourceBridge.removeAllListeners('TokensDeposited');
    this.destinationBridge.removeAllListeners('DepositProcessed');
  }
}

async function main() {
  const CONFIG = {
    SOURCE_NETWORK: {
        RPC_URL: 'http://localhost:8545',
        BRIDGE_ADDRESS: process.argv[2],
        PRIVATE_KEY: process.argv[3]
    },
    DESTINATION_NETWORK: {
        RPC_URL: 'http://localhost:8545',
        BRIDGE_ADDRESS: process.argv[4],
        PRIVATE_KEY: process.argv[5]
    }
  };

  const monitor = new BridgeMonitor(CONFIG);
  await monitor.startMonitoring();
}

if (require.main === module) {
  main();
}

module.exports = { BridgeMonitor };