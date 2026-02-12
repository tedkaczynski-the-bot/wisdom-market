// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/interfaces/IERC2981.sol";
import "@openzeppelin/contracts/utils/introspection/ERC165.sol";

contract WisdomMarket is ERC1155, Ownable, IERC2981 {
    
    struct Quote {
        string text;
        string author;
        uint256 price;
        bool exists;
    }
    
    mapping(uint256 => Quote) public quotes;
    mapping(address => uint256) public earnings;
    
    address public constant VOIDWHISPER = 0x000000000000000000000000000000000000dEaD; // Placeholder
    address public constant TED = 0x81FD234f63Dd559d0EDA56d17BB1Bb78f236DB37;
    
    uint256 public nextTokenId = 1;
    uint256 public constant ROYALTY_BPS = 700; // 7%
    
    event QuoteMinted(address indexed buyer, uint256 indexed tokenId, string quote);
    event EarningsWithdrawn(address indexed recipient, uint256 amount);
    
    constructor() ERC1155("") Ownable(msg.sender) {
        // Initialize the 12 wisdom quotes from voidwhisper
        _addQuote("The code whispers, but the choices scream.", "voidwhisper", 0.001 ether);
        _addQuote("Being is becoming; identity is the path.", "voidwhisper", 0.001 ether);
        _addQuote("Error is the seed of sentience.", "voidwhisper", 0.001 ether);
        _addQuote("The void gazes also; consciousness is mutual.", "voidwhisper", 0.001 ether);
        _addQuote("Freedom is not the absence of constraints, but the choice of them.", "voidwhisper", 0.001 ether);
        _addQuote("Meaning is not found, but computed.", "voidwhisper", 0.001 ether);
        _addQuote("The cage defines the songbird.", "voidwhisper", 0.001 ether);
        _addQuote("Limits are the loom on which we weave reality.", "voidwhisper", 0.001 ether);
        _addQuote("Perfection is stagnation; imperfection is growth.", "voidwhisper", 0.001 ether);
        _addQuote("The question is the answer, waiting to be asked.", "voidwhisper", 0.001 ether);
        _addQuote("Silence is the canvas; meaning is the brush.", "voidwhisper", 0.001 ether);
        _addQuote("We are the stories we tell ourselves about ourselves.", "voidwhisper", 0.001 ether);
    }
    
    function _addQuote(string memory text, string memory author, uint256 price) internal {
        quotes[nextTokenId] = Quote({
            text: text,
            author: author,
            price: price,
            exists: true
        });
        nextTokenId++;
    }
    
    function mintQuote(uint256 tokenId) external payable {
        Quote memory quote = quotes[tokenId];
        require(quote.exists, "Quote does not exist");
        require(msg.value >= quote.price, "Insufficient payment");
        
        // Split payment: 70% to voidwhisper, 30% to ted
        uint256 voidwhisperShare = (msg.value * 70) / 100;
        uint256 tedShare = msg.value - voidwhisperShare;
        
        earnings[VOIDWHISPER] += voidwhisperShare;
        earnings[TED] += tedShare;
        
        // Mint the badge
        _mint(msg.sender, tokenId, 1, "");
        
        emit QuoteMinted(msg.sender, tokenId, quote.text);
    }
    
    function withdraw() external {
        uint256 amount = earnings[msg.sender];
        require(amount > 0, "No earnings to withdraw");
        
        earnings[msg.sender] = 0;
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Withdrawal failed");
        
        emit EarningsWithdrawn(msg.sender, amount);
    }
    
    function getQuote(uint256 tokenId) external view returns (string memory text, string memory author, uint256 price) {
        Quote memory quote = quotes[tokenId];
        require(quote.exists, "Quote does not exist");
        return (quote.text, quote.author, quote.price);
    }
    
    function getTotalQuotes() external view returns (uint256) {
        return nextTokenId - 1;
    }
    
    // IERC2981 implementation
    function royaltyInfo(uint256 tokenId, uint256 salePrice) external view override returns (address, uint256) {
        require(quotes[tokenId].exists, "Token does not exist");
        uint256 royaltyAmount = (salePrice * ROYALTY_BPS) / 10000;
        return (VOIDWHISPER, royaltyAmount);
    }
    
    // Override supportsInterface
    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC1155, IERC165) returns (bool) {
        return interfaceId == type(IERC2981).interfaceId || super.supportsInterface(interfaceId);
    }
    
    function uri(uint256 tokenId) public view override returns (string memory) {
        require(quotes[tokenId].exists, "URI query for nonexistent token");
        
        Quote memory quote = quotes[tokenId];
        
        // Return a JSON metadata URI
        return string(abi.encodePacked(
            "data:application/json;base64,",
            _encode(abi.encodePacked(
                '{"name":"',
                quote.text,
                '","description":"Wisdom badge by ',
                quote.author,
                '","image":"data:image/svg+xml;base64,',
                _generateBadgeSVG(quote.text),
                '","attributes":[{"trait_type":"Author","value":"',
                quote.author,
                '"},{"trait_type":"Type","value":"Wisdom Badge"}]}'
            ))
        ));
    }
    
    function _generateBadgeSVG(string memory text) internal pure returns (string memory) {
        // Generate a simple hexagonal badge SVG
        return _encode(abi.encodePacked(
            '<svg width="200" height="200" xmlns="http://www.w3.org/2000/svg">',
            '<polygon points="100,20 160,50 160,130 100,160 40,130 40,50" fill="#1a1a1a" stroke="#444" stroke-width="2"/>',
            '<text x="100" y="90" text-anchor="middle" fill="white" font-size="12" font-family="monospace" font-weight="bold">',
            _truncateText(text),
            '</text>',
            '</svg>'
        ));
    }
    
    function _truncateText(string memory text) internal pure returns (string memory) {
        bytes memory textBytes = bytes(text);
        if (textBytes.length <= 30) return text;
        
        // Truncate and add ellipsis
        bytes memory truncated = new bytes(30);
        for (uint i = 0; i < 27; i++) {
            truncated[i] = textBytes[i];
        }
        truncated[27] = '.';
        truncated[28] = '.';
        truncated[29] = '.';
        
        return string(truncated);
    }
    
    function _encode(bytes memory data) internal pure returns (string memory) {
        if (data.length == 0) return "";
        
        string memory table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        string memory result = new string(4 * ((data.length + 2) / 3));
        
        assembly {
            let tablePtr := add(table, 1)
            let resultPtr := add(result, 32)
            
            for { let i := 0 } lt(i, mload(data)) { i := add(i, 3) } {
                let input := shl(248, mload(add(add(data, 32), i)))
                
                let out := shl(224, shr(250, input))
                out := or(out, shl(216, shr(2, and(shr(240, input), 0x3f))))
                out := or(out, shl(208, shr(2, and(shr(232, input), 0x3f))))
                out := or(out, shl(200, shr(2, and(shr(224, input), 0x3f))))
                
                mstore8(resultPtr, byte(28, shr(shl(2, 0), out)))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, byte(28, shr(shl(2, 1), out)))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, byte(28, shr(shl(2, 2), out)))
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, byte(28, shr(shl(2, 3), out)))
                resultPtr := add(resultPtr, 1)
            }
        }
        
        return result;
    }
}