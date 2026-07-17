// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CappedToken} from "../src/CappedToken.sol";

/// @title CappedTokenTest
/// @notice Tests for the capped ERC20 token.
contract CappedTokenTest is Test {
    CappedToken internal token;

    address internal minter = makeAddr("minter");
    address internal user = makeAddr("user");
    address internal admin = makeAddr("admin");

    uint256 internal constant MAX_SUPPLY = 1_000_000 ether;

    /// @notice Runs before each test.
    /// @dev Deploys token and grants MINTER_ROLE to minter.
    function setUp() public {
        token = new CappedToken(MAX_SUPPLY, admin);

        vm.startPrank(admin);
        token.grantRole(token.MINTER_ROLE(), minter);
        vm.stopPrank();
    }

    /// @notice FE-1: constructor sets ERC20 metadata and max supply.
    function testConstructorSetsMetadataAndMaxSupply() public view {
        assertEq(token.name(), "RAZS");
        assertEq(token.symbol(), "RAZS");
        assertEq(token.decimals(), 18);
        assertEq(token.MAX_SUPPLY(), MAX_SUPPLY);
    }

    /// @notice FE-3: admin role is assigned to initialAdmin.
    function testInitialAdminHasDefaultAdminRole() public view {
        assertTrue(token.hasRole(token.DEFAULT_ADMIN_ROLE(), admin));
    }

    /// @notice FE-3: minter role can mint tokens.
    function testMinterCanMint() public {
        vm.prank(minter);
        token.mint(user, 100 ether);
        assertEq(token.balanceOf(user), 100 ether);
        assertEq(token.totalSupply(), 100 ether);
    }

    /// @notice FE-3: non-minter cannot mint tokens.
    function testNonMinterCannotMint() public {
        vm.prank(user);
        vm.expectRevert();
        token.mint(user, 100 ether);
    }

    /// @notice FE-2: minting cannot exceed MAX_SUPPLY.
    function testCannotMintAboveMaxSupply() public {
        vm.prank(minter);
        vm.expectRevert();
        token.mint(user, MAX_SUPPLY + 1);
    }

    /// @notice FE-2: transfers should still work after minting.
    function testTransfersStillWork() public {
        vm.prank(minter);
        token.mint(user, 100 ether);
        address anotherUser = makeAddr("anotherUser");
        vm.prank(user);
        token.transfer(anotherUser, 40 ether);
        assertEq(token.balanceOf(user), 60 ether);
        assertEq(token.balanceOf(anotherUser), 40 ether);
    }

    /// @notice FE-2: cap only applies to minting, not normal transfers.
    function testCapDoesNotBlockTransfers() public {
        vm.prank(minter);
        token.mint(user, MAX_SUPPLY);

        address anotherUser = makeAddr("anotherUser");
        vm.prank(user);
        token.transfer(anotherUser, 100 ether);
        assertEq(token.balanceOf(user), MAX_SUPPLY - 100 ether);
        assertEq(token.balanceOf(anotherUser), 100 ether);
    }

    /// @notice FE-2: minting exactly MAX_SUPPLY succeeds.
    function testCanMintExactlyMaxSupply() public {
        vm.prank(minter);
        token.mint(user, MAX_SUPPLY);

        assertEq(token.balanceOf(user), MAX_SUPPLY);
        assertEq(token.totalSupply(), MAX_SUPPLY);
    }
}
