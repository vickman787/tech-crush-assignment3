#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
set -a
source .env
set +a

SEPOLIA_RPC_URL="${SEPOLIA_RPC_URL//$'\r'/}"
PRIVATE_KEY="${PRIVATE_KEY//$'\r'/}"
ETHERSCAN_API_KEY="${ETHERSCAN_API_KEY//$'\r'/}"

echo "SEPOLIA_RPC_URL length: ${#SEPOLIA_RPC_URL}"
echo "PRIVATE_KEY length: ${#PRIVATE_KEY}"
echo "ETHERSCAN_API_KEY length: ${#ETHERSCAN_API_KEY}"

if [[ "$PRIVATE_KEY" == 0x* ]]; then
  echo "PRIVATE_KEY starts with 0x: yes"
  echo "PRIVATE_KEY hex chars after 0x: $((${#PRIVATE_KEY} - 2))"
else
  echo "PRIVATE_KEY starts with 0x: no"
  echo "PRIVATE_KEY hex chars: ${#PRIVATE_KEY}"
fi

if [[ "$PRIVATE_KEY" =~ ^0x[0-9a-fA-F]{64}$ || "$PRIVATE_KEY" =~ ^[0-9a-fA-F]{64}$ ]]; then
  echo "PRIVATE_KEY format: looks valid"
else
  echo "PRIVATE_KEY format: invalid"
fi
