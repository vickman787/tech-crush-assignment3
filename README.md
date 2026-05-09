# EventTicketNFT

EventTicketNFT is a from-scratch ERC721-style smart contract for minting fictional event tickets. A deployer can configure the ticket price, total event capacity, per-wallet mint limit, metadata base URI, and payment asset.

Use `PAYMENT_TOKEN=0x0000000000000000000000000000000000000000` for ETH payments, or set it to a custom ERC20 token address for ERC20 ticket purchases.

## Project Structure

- `src/EventTicketNFT.sol` - NFT ticket contract written without importing OpenZeppelin ERC721.
- `test/EventTicketNFT.t.sol` - Foundry tests for ETH minting, ERC20 minting, wallet limits, supply limits, and withdrawals.
- `script/DeployEventTicketNFT.s.sol` - Sepolia deployment script.

## Setup

Install Foundry, then install `forge-std`:

```bash
forge install foundry-rs/forge-std
```

Create a `.env` file:

```bash
SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/YOUR_KEY
PRIVATE_KEY=YOUR_DEPLOYER_PRIVATE_KEY
ETHERSCAN_API_KEY=YOUR_ETHERSCAN_KEY

EVENT_NAME=Foundry Fictional Fest
BASE_TOKEN_URI=ipfs://your-metadata-folder/
TICKET_PRICE=10000000000000000
MAX_SUPPLY=500
MAX_TICKETS_PER_WALLET=2
PAYMENT_TOKEN=0x0000000000000000000000000000000000000000
```

## Test

```bash
forge test -vvv
```

## Deploy and Verify on Sepolia

PowerShell:

```powershell
$env:SEPOLIA_RPC_URL="https://sepolia.infura.io/v3/YOUR_KEY"
$env:PRIVATE_KEY="YOUR_DEPLOYER_PRIVATE_KEY"
$env:ETHERSCAN_API_KEY="YOUR_ETHERSCAN_KEY"

forge script script/DeployEventTicketNFT.s.sol:DeployEventTicketNFT `
  --rpc-url sepolia `
  --private-key $env:PRIVATE_KEY `
  --broadcast `
  --verify `
  --etherscan-api-key $env:ETHERSCAN_API_KEY
```

Bash:

```bash
source .env
forge script script/DeployEventTicketNFT.s.sol:DeployEventTicketNFT \
  --rpc-url sepolia \
  --private-key "$PRIVATE_KEY" \
  --broadcast \
  --verify \
  --etherscan-api-key "$ETHERSCAN_API_KEY"
```

Foundry prints the deployed contract address after broadcast. Use that address as your verified Sepolia Etherscan contract link.

## Submission

Push this project to GitHub and submit the GitHub repository link.
