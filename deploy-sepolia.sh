#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

if [ ! -f .env ]; then
  echo "Missing .env file in project root."
  exit 1
fi

set -a
source .env
set +a

SEPOLIA_RPC_URL="${SEPOLIA_RPC_URL//$'\r'/}"
PRIVATE_KEY="${PRIVATE_KEY//$'\r'/}"
ETHERSCAN_API_KEY="${ETHERSCAN_API_KEY//$'\r'/}"

: "${SEPOLIA_RPC_URL:?Missing SEPOLIA_RPC_URL in .env}"
: "${PRIVATE_KEY:?Missing PRIVATE_KEY in .env}"
: "${ETHERSCAN_API_KEY:?Missing ETHERSCAN_API_KEY in .env}"

/home/vickman/.foundry/bin/forge script script/DeployEventTicketNFT.s.sol:DeployEventTicketNFT \
  --rpc-url "$SEPOLIA_RPC_URL" \
  --private-key "$PRIVATE_KEY" \
  --broadcast \
  --verify \
  --etherscan-api-key "$ETHERSCAN_API_KEY"
