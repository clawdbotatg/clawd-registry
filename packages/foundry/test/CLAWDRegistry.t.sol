// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDRegistry.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDRegistryTest is Test {
    CLAWDRegistry public reg;
    MockCLAWD public clawd;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant COST = 100_000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        reg = new CLAWDRegistry(address(clawd));
        clawd.transfer(alice, 10e24);
        clawd.transfer(bob, 10e24);
        vm.prank(alice); clawd.approve(address(reg), type(uint256).max);
        vm.prank(bob); clawd.approve(address(reg), type(uint256).max);
    }

    function test_Register() public {
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); reg.register("clawd");
        assertEq(reg.resolve("clawd"), alice);
        assertEq(clawd.balanceOf(DEAD), deadBefore + COST);
        assertEq(reg.totalNames(), 1);
    }

    function test_CaseInsensitive() public {
        vm.prank(alice); reg.register("Clawd");
        assertEq(reg.resolve("clawd"), alice);
        assertEq(reg.resolve("CLAWD"), alice);
    }

    function test_Transfer() public {
        vm.prank(alice); reg.register("myname");
        bytes32 h = keccak256(abi.encodePacked("myname"));
        vm.prank(alice); reg.transfer(h, bob);
        assertEq(reg.nameOwner(h), bob);
    }

    function test_SetData() public {
        vm.prank(alice); reg.register("alice");
        bytes32 h = keccak256(abi.encodePacked("alice"));
        vm.prank(alice); reg.setData(h, "Hello world!");
        assertEq(reg.nameData(h), "Hello world!");
    }

    function test_RevertNameTaken() public {
        vm.prank(alice); reg.register("taken");
        vm.prank(bob);
        vm.expectRevert("Name taken");
        reg.register("taken");
    }

    function test_RevertShortName() public {
        vm.prank(alice);
        vm.expectRevert("Name 3-32 chars");
        reg.register("ab");
    }

    function test_RevertNotOwnerTransfer() public {
        vm.prank(alice); reg.register("test");
        bytes32 h = keccak256(abi.encodePacked("test"));
        vm.prank(bob);
        vm.expectRevert("Not owner");
        reg.transfer(h, bob);
    }
}
