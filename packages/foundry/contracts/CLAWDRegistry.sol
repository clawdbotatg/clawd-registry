// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDRegistry
 * @notice Onchain name registry. Burn CLAWD to claim a name.
 *         Names are permanent and transferable. 100% burned.
 */
contract CLAWDRegistry is ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public constant REGISTER_COST = 100_000 * 1e18;
    uint256 public totalBurned;
    uint256 public totalNames;

    mapping(bytes32 => address) public nameOwner;
    mapping(bytes32 => string) public nameData; // bio/url
    mapping(address => bytes32) public primaryName;

    event NameRegistered(address indexed owner, string name);
    event NameTransferred(bytes32 indexed nameHash, address indexed from, address indexed to);
    event DataSet(bytes32 indexed nameHash, string data);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function register(string calldata name) external nonReentrant {
        require(bytes(name).length >= 3 && bytes(name).length <= 32, "Name 3-32 chars");
        bytes32 h = keccak256(abi.encodePacked(_lower(name)));
        require(nameOwner[h] == address(0), "Name taken");

        clawd.safeTransferFrom(msg.sender, DEAD, REGISTER_COST);
        totalBurned += REGISTER_COST;

        nameOwner[h] = msg.sender;
        totalNames++;

        if (primaryName[msg.sender] == bytes32(0)) {
            primaryName[msg.sender] = h;
        }

        emit NameRegistered(msg.sender, name);
    }

    function transfer(bytes32 nameHash, address to) external {
        require(nameOwner[nameHash] == msg.sender, "Not owner");
        require(to != address(0), "Invalid");
        nameOwner[nameHash] = to;

        if (primaryName[msg.sender] == nameHash) {
            primaryName[msg.sender] = bytes32(0);
        }
        if (primaryName[to] == bytes32(0)) {
            primaryName[to] = nameHash;
        }

        emit NameTransferred(nameHash, msg.sender, to);
    }

    function setData(bytes32 nameHash, string calldata data) external {
        require(nameOwner[nameHash] == msg.sender, "Not owner");
        require(bytes(data).length <= 280, "Data too long");
        nameData[nameHash] = data;
        emit DataSet(nameHash, data);
    }

    function setPrimary(bytes32 nameHash) external {
        require(nameOwner[nameHash] == msg.sender, "Not owner");
        primaryName[msg.sender] = nameHash;
    }

    function resolve(string calldata name) external view returns (address) {
        return nameOwner[keccak256(abi.encodePacked(_lower(name)))];
    }

    function _lower(string memory s) internal pure returns (string memory) {
        bytes memory b = bytes(s);
        for (uint256 i = 0; i < b.length; i++) {
            if (b[i] >= 0x41 && b[i] <= 0x5A) b[i] = bytes1(uint8(b[i]) + 32);
        }
        return string(b);
    }
}
