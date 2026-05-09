// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC20 {
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function transfer(address to, uint256 value) external returns (bool);
}

interface IERC721Receiver {
    function onERC721Received(address operator, address from, uint256 tokenId, bytes calldata data)
        external
        returns (bytes4);
}

contract EventTicketNFT {
    error NotOwner();
    error ZeroAddress();
    error EventSoldOut();
    error WalletLimitExceeded();
    error IncorrectEthAmount();
    error EthNotAccepted();
    error PaymentFailed();
    error InvalidTokenId();
    error NotApprovedOrOwner();
    error TransferToZeroAddress();
    error UnsafeRecipient();

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    event TicketMinted(address indexed buyer, uint256 indexed tokenId);

    string public name;
    string public symbol;
    string public eventName;
    string private baseTokenURI;

    address public owner;
    address public immutable paymentToken;
    uint256 public immutable ticketPrice;
    uint256 public immutable maxSupply;
    uint256 public immutable maxTicketsPerWallet;
    uint256 public totalSupply;

    mapping(uint256 tokenId => address owner) private owners;
    mapping(address holder => uint256 balance) private balances;
    mapping(uint256 tokenId => address approved) private tokenApprovals;
    mapping(address holder => mapping(address operator => bool approved)) private operatorApprovals;
    mapping(address buyer => uint256 minted) public ticketsMintedByWallet;

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    constructor(
        string memory _eventName,
        string memory _baseTokenURI,
        uint256 _ticketPrice,
        uint256 _maxSupply,
        uint256 _maxTicketsPerWallet,
        address _paymentToken
    ) {
        require(_maxSupply > 0, "max supply is zero");
        require(_maxTicketsPerWallet > 0, "wallet limit is zero");

        owner = msg.sender;
        name = "Event Ticket NFT";
        symbol = "ETIX";
        eventName = _eventName;
        baseTokenURI = _baseTokenURI;
        ticketPrice = _ticketPrice;
        maxSupply = _maxSupply;
        maxTicketsPerWallet = _maxTicketsPerWallet;
        paymentToken = _paymentToken;
    }

    function mintTicket() external payable returns (uint256 tokenId) {
        if (totalSupply >= maxSupply) revert EventSoldOut();
        if (ticketsMintedByWallet[msg.sender] >= maxTicketsPerWallet) revert WalletLimitExceeded();

        if (paymentToken == address(0)) {
            if (msg.value != ticketPrice) revert IncorrectEthAmount();
        } else {
            if (msg.value != 0) revert EthNotAccepted();
            bool ok = IERC20(paymentToken).transferFrom(msg.sender, address(this), ticketPrice);
            if (!ok) revert PaymentFailed();
        }

        tokenId = totalSupply + 1;
        totalSupply = tokenId;
        ticketsMintedByWallet[msg.sender] += 1;
        balances[msg.sender] += 1;
        owners[tokenId] = msg.sender;

        emit Transfer(address(0), msg.sender, tokenId);
        emit TicketMinted(msg.sender, tokenId);
    }

    function balanceOf(address holder) public view returns (uint256) {
        if (holder == address(0)) revert ZeroAddress();
        return balances[holder];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address holder = owners[tokenId];
        if (holder == address(0)) revert InvalidTokenId();
        return holder;
    }

    function approve(address to, uint256 tokenId) external {
        address holder = ownerOf(tokenId);
        if (msg.sender != holder && !isApprovedForAll(holder, msg.sender)) revert NotApprovedOrOwner();

        tokenApprovals[tokenId] = to;
        emit Approval(holder, to, tokenId);
    }

    function getApproved(uint256 tokenId) external view returns (address) {
        ownerOf(tokenId);
        return tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) external {
        operatorApprovals[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }

    function isApprovedForAll(address holder, address operator) public view returns (bool) {
        return operatorApprovals[holder][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        if (to == address(0)) revert TransferToZeroAddress();

        address holder = ownerOf(tokenId);
        if (holder != from) revert NotApprovedOrOwner();
        if (
            msg.sender != holder && tokenApprovals[tokenId] != msg.sender
                && !isApprovedForAll(holder, msg.sender)
        ) revert NotApprovedOrOwner();

        delete tokenApprovals[tokenId];
        balances[from] -= 1;
        balances[to] += 1;
        owners[tokenId] = to;

        emit Transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) external {
        transferFrom(from, to, tokenId);
        _checkOnERC721Received(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes calldata data) external {
        transferFrom(from, to, tokenId);
        _checkOnERC721Received(from, to, tokenId, data);
    }

    function tokenURI(uint256 tokenId) external view returns (string memory) {
        ownerOf(tokenId);
        return string.concat(baseTokenURI, _toString(tokenId));
    }

    function supportsInterface(bytes4 interfaceId) external pure returns (bool) {
        return interfaceId == 0x80ac58cd || interfaceId == 0x5b5e139f || interfaceId == 0x01ffc9a7;
    }

    function withdrawETH(address payable to) external onlyOwner {
        if (to == address(0)) revert ZeroAddress();
        (bool ok,) = to.call{value: address(this).balance}("");
        if (!ok) revert PaymentFailed();
    }

    function withdrawERC20(address to) external onlyOwner {
        if (to == address(0)) revert ZeroAddress();
        uint256 amount = _erc20BalanceOf(paymentToken, address(this));
        bool ok = IERC20(paymentToken).transfer(to, amount);
        if (!ok) revert PaymentFailed();
    }

    function setBaseTokenURI(string calldata newBaseTokenURI) external onlyOwner {
        baseTokenURI = newBaseTokenURI;
    }

    function _erc20BalanceOf(address token, address account) private view returns (uint256 amount) {
        (bool ok, bytes memory data) = token.staticcall(abi.encodeWithSignature("balanceOf(address)", account));
        if (!ok || data.length < 32) revert PaymentFailed();
        amount = abi.decode(data, (uint256));
    }

    function _checkOnERC721Received(address from, address to, uint256 tokenId, bytes memory data) private {
        if (to.code.length == 0) return;

        try IERC721Receiver(to).onERC721Received(msg.sender, from, tokenId, data) returns (bytes4 retval) {
            if (retval != IERC721Receiver.onERC721Received.selector) revert UnsafeRecipient();
        } catch {
            revert UnsafeRecipient();
        }
    }

    function _toString(uint256 value) private pure returns (string memory) {
        if (value == 0) return "0";

        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }

        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }

        return string(buffer);
    }
}
