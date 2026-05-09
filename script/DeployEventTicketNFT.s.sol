// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/EventTicketNFT.sol";

contract DeployEventTicketNFT is Script {
    function run() external returns (EventTicketNFT ticket) {
        string memory eventName = vm.envOr("EVENT_NAME", string("Foundry Fictional Fest"));
        string memory baseUri = vm.envOr("BASE_TOKEN_URI", string("ipfs://example-ticket-metadata/"));
        uint256 ticketPrice = vm.envOr("TICKET_PRICE", uint256(0.01 ether));
        uint256 maxSupply = vm.envOr("MAX_SUPPLY", uint256(500));
        uint256 walletLimit = vm.envOr("MAX_TICKETS_PER_WALLET", uint256(2));
        address paymentToken = vm.envOr("PAYMENT_TOKEN", address(0));

        vm.startBroadcast();
        ticket = new EventTicketNFT(eventName, baseUri, ticketPrice, maxSupply, walletLimit, paymentToken);
        vm.stopBroadcast();
    }
}
