// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/EventTicketNFT.sol";

contract MockERC20 {
    string public name = "Mock Custom Token";
    string public symbol = "MCT";
    uint8 public decimals = 18;

    mapping(address account => uint256 balance) public balanceOf;
    mapping(address owner => mapping(address spender => uint256 amount)) public allowance;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "insufficient balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount, "insufficient balance");
        require(allowance[from][msg.sender] >= amount, "insufficient allowance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

contract GoodTicketReceiver {
    function onERC721Received(address, address, uint256, bytes calldata) external pure returns (bytes4) {
        return IERC721Receiver.onERC721Received.selector;
    }
}

contract BadTicketReceiver {}

contract EventTicketNFTTest is Test {
    EventTicketNFT private ethTicket;
    MockERC20 private token;

    address private buyer = address(0xBEEF);
    address private secondBuyer = address(0xCAFE);
    uint256 private constant PRICE = 0.1 ether;

    function setUp() public {
        ethTicket = new EventTicketNFT("Test Concert", "ipfs://tickets/", PRICE, 3, 2, address(0));
        token = new MockERC20();
    }

    function testMintsTicketWithEth() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        uint256 tokenId = ethTicket.mintTicket{value: PRICE}();

        assertEq(tokenId, 1);
        assertEq(ethTicket.ownerOf(1), buyer);
        assertEq(ethTicket.balanceOf(buyer), 1);
        assertEq(ethTicket.ticketsMintedByWallet(buyer), 1);
        assertEq(address(ethTicket).balance, PRICE);
        assertEq(ethTicket.tokenURI(1), "ipfs://tickets/1");
    }

    function testRejectsIncorrectEthPrice() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        vm.expectRevert(EventTicketNFT.IncorrectEthAmount.selector);
        ethTicket.mintTicket{value: PRICE - 1}();
    }

    function testEnforcesWalletLimit() public {
        vm.deal(buyer, 1 ether);

        vm.startPrank(buyer);
        ethTicket.mintTicket{value: PRICE}();
        ethTicket.mintTicket{value: PRICE}();
        vm.expectRevert(EventTicketNFT.WalletLimitExceeded.selector);
        ethTicket.mintTicket{value: PRICE}();
        vm.stopPrank();
    }

    function testEnforcesMaxSupply() public {
        vm.deal(buyer, 1 ether);
        vm.deal(secondBuyer, 1 ether);

        vm.startPrank(buyer);
        ethTicket.mintTicket{value: PRICE}();
        ethTicket.mintTicket{value: PRICE}();
        vm.stopPrank();

        vm.startPrank(secondBuyer);
        ethTicket.mintTicket{value: PRICE}();
        vm.expectRevert(EventTicketNFT.EventSoldOut.selector);
        ethTicket.mintTicket{value: PRICE}();
        vm.stopPrank();
    }

    function testMintsTicketWithCustomERC20() public {
        EventTicketNFT erc20Ticket = new EventTicketNFT("Token Fest", "ipfs://token-tickets/", PRICE, 5, 2, address(token));
        token.mint(buyer, PRICE);

        vm.startPrank(buyer);
        token.approve(address(erc20Ticket), PRICE);
        uint256 tokenId = erc20Ticket.mintTicket();
        vm.stopPrank();

        assertEq(tokenId, 1);
        assertEq(erc20Ticket.ownerOf(1), buyer);
        assertEq(token.balanceOf(address(erc20Ticket)), PRICE);
    }

    function testTransfersTicketWithApproval() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        ethTicket.mintTicket{value: PRICE}();

        vm.prank(buyer);
        ethTicket.approve(secondBuyer, 1);

        vm.prank(secondBuyer);
        ethTicket.transferFrom(buyer, secondBuyer, 1);

        assertEq(ethTicket.ownerOf(1), secondBuyer);
        assertEq(ethTicket.balanceOf(buyer), 0);
        assertEq(ethTicket.balanceOf(secondBuyer), 1);
    }

    function testSafeTransferToReceiverContract() public {
        GoodTicketReceiver receiver = new GoodTicketReceiver();
        vm.deal(buyer, 1 ether);

        vm.startPrank(buyer);
        ethTicket.mintTicket{value: PRICE}();
        ethTicket.safeTransferFrom(buyer, address(receiver), 1);
        vm.stopPrank();

        assertEq(ethTicket.ownerOf(1), address(receiver));
    }

    function testSafeTransferRejectsNonReceiverContract() public {
        BadTicketReceiver receiver = new BadTicketReceiver();
        vm.deal(buyer, 1 ether);

        vm.startPrank(buyer);
        ethTicket.mintTicket{value: PRICE}();
        vm.expectRevert(EventTicketNFT.UnsafeRecipient.selector);
        ethTicket.safeTransferFrom(buyer, address(receiver), 1);
        vm.stopPrank();
    }

    function testRejectsEthWhenERC20PaymentIsConfigured() public {
        EventTicketNFT erc20Ticket = new EventTicketNFT("Token Fest", "ipfs://token-tickets/", PRICE, 5, 2, address(token));
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        vm.expectRevert(EventTicketNFT.EthNotAccepted.selector);
        erc20Ticket.mintTicket{value: PRICE}();
    }

    function testOwnerCanWithdrawEth() public {
        vm.deal(buyer, 1 ether);

        vm.prank(buyer);
        ethTicket.mintTicket{value: PRICE}();

        uint256 beforeBalance = address(this).balance;
        ethTicket.withdrawETH(payable(address(this)));

        assertEq(address(ethTicket).balance, 0);
        assertEq(address(this).balance, beforeBalance + PRICE);
    }

    function testNonOwnerCannotWithdrawEth() public {
        vm.prank(buyer);
        vm.expectRevert(EventTicketNFT.NotOwner.selector);
        ethTicket.withdrawETH(payable(buyer));
    }

    receive() external payable {}
}
