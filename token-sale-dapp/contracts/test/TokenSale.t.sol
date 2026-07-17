// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CappedToken} from "../src/CappedToken.sol";
import {TokenSale} from "../src/TokenSale.sol";

/// @title TokenSaleTest
/// @notice Tests for buying and selling capped ERC20 tokens with ETH.
contract TokenSaleTest is Test {
    CappedToken internal token;
    TokenSale internal tokenSale;

    address internal admin = makeAddr("admin");
    address internal owner = makeAddr("owner");
    address internal buyer = makeAddr("buyer");
    address internal seller = makeAddr("seller");

    uint256 internal constant MAX_SUPPLY = 1_000_000 ether;
    uint256 internal constant BUY_PRICE = 0.001 ether;
    uint256 internal constant SELL_PRICE = 0.0005 ether;

    /// @notice Deploys token and sale contract before each test.
    function setUp() public {
        token = new CappedToken(MAX_SUPPLY, admin);
        tokenSale = new TokenSale(address(token), BUY_PRICE, SELL_PRICE, owner);

        // FE-6: TokenSale must be granted MINTER_ROLE.
        vm.startPrank(admin);
        token.grantRole(token.MINTER_ROLE(), address(tokenSale));
        vm.stopPrank();

        vm.deal(buyer, 10 ether);
        vm.deal(seller, 10 ether);
    }

    /// @notice FE-5: constructor stores token, buy price, sell price, and owner.
    function testConstructorStoresConfiguration() public view {
        assertEq(address(tokenSale.token()), address(token));
        assertEq(tokenSale.buyPrice(), BUY_PRICE);
        assertEq(tokenSale.sellPrice(), SELL_PRICE);
        assertEq(tokenSale.owner(), owner);
    }

    /// @notice FE-6: token sale contract has MINTER_ROLE.
    function testTokenSaleHasMinterRole() public view {
        assertTrue(token.hasRole(token.MINTER_ROLE(), address(tokenSale)));
    }

    /// @notice FE-7: user can buy tokens using buyTokens().
    function testUserCanBuyTokens() public {
        vm.prank(buyer);
        tokenSale.buyTokens{value: 1 ether}();
        assertEq(token.balanceOf(buyer), 1000 ether);
    }

    /// @notice FE-7: user can buy tokens by sending ETH directly to the contract.
    function testUserCanBuyTokensViaReceive() public {
        vm.prank(buyer);
        (bool success,) = address(tokenSale).call{value: 1 ether}("");
        assertTrue(success);
        assertEq(token.balanceOf(buyer), 1000 ether);
    }

    /// @notice FE-7: buying uses reserves before minting new tokens.
    function testBuyUsesReservesBeforeMinting() public {
        vm.prank(address(tokenSale));
        token.mint(owner, 500 ether);
        vm.prank(owner);
        token.transfer(address(tokenSale), 500 ether);
        uint256 totalSupplyBefore = token.totalSupply();
        vm.prank(buyer);
        tokenSale.buyTokens{value: 0.1 ether}();
        assertEq(token.balanceOf(buyer), 100 ether);
        assertEq(token.totalSupply(), totalSupplyBefore);
    }

    /// @notice FE-7: buying uses reserves and mints only the missing amount.
    function testBuyUsesReservesAndMintsMissingAmount() public {
        vm.prank(address(tokenSale));
        token.mint(owner, 20 ether);
        vm.prank(owner);
        token.transfer(address(tokenSale), 20 ether);
        uint256 totalSupplyBefore = token.totalSupply();
        vm.prank(buyer);
        tokenSale.buyTokens{value: 0.1 ether}();
        assertEq(token.balanceOf(buyer), 100 ether);
        assertEq(token.totalSupply(), totalSupplyBefore + 80 ether);
    }

    /// @notice FE-7: buyTokens reverts when ETH is not an exact multiple of buyPrice.
    function testBuyRevertsWithInvalidEthAmount() public {
        vm.prank(buyer);
        vm.expectRevert();
        tokenSale.buyTokens{value: BUY_PRICE + 1}();
    }

    /// @notice FE-8: user can sell tokens for ETH.
    function testUserCanSellTokens() public {
        vm.startPrank(buyer);
        tokenSale.buyTokens{value: 1 ether}();
        token.approve(address(tokenSale), 100 ether);
        uint256 ethBalanceBefore = buyer.balance;
        tokenSale.sellTokens(100 ether);
        vm.stopPrank();
        assertEq(buyer.balance, ethBalanceBefore + (100 * SELL_PRICE));
        assertEq(token.balanceOf(address(tokenSale)), 100 ether);
    }

    /// @notice FE-8: selling reverts when contract lacks ETH liquidity.
    function testSellRevertsWhenInsufficientEthLiquidity() public {
        vm.prank(buyer);
        tokenSale.buyTokens{value: 1 ether}();

        vm.prank(owner);
        tokenSale.withdrawETH(1 ether);

        vm.startPrank(buyer);
        token.approve(address(tokenSale), 100 ether);
        vm.expectRevert();
        tokenSale.sellTokens(100 ether);
        vm.stopPrank();
    }

    /// @notice FE-9: owner can withdraw ERC20 tokens.
    function testOwnerCanWithdrawTokens() public {
        vm.prank(address(tokenSale));
        token.mint(owner, 200 ether);
        vm.startPrank(owner);
        token.transfer(address(tokenSale), 200 ether);
        tokenSale.withdrawTokens(100 ether);
        vm.stopPrank();
        assertEq(token.balanceOf(owner), 100 ether);
    }

    /// @notice FE-9: non-owner cannot withdraw ERC20 tokens.
    function testNonOwnerCannotWithdrawTokens() public {
        vm.prank(buyer);
        vm.expectRevert();
        tokenSale.withdrawTokens(100 ether);
    }

    /// @notice FE-10: owner can withdraw ETH.
    function testOwnerCanWithdrawETH() public {
        vm.prank(buyer);
        (bool success,) = address(tokenSale).call{value: 1 ether}("");
        assertTrue(success);
        uint256 balanceBefore = owner.balance;
        vm.prank(owner);
        tokenSale.withdrawETH(0.5 ether);
        assertEq(owner.balance, balanceBefore + 0.5 ether);
    }

    /// @notice FE-10: non-owner cannot withdraw ETH.
    function testNonOwnerCannotWithdrawETH() public {
        vm.prank(buyer);
        vm.expectRevert();
        tokenSale.withdrawETH(0.5 ether);
    }
}
