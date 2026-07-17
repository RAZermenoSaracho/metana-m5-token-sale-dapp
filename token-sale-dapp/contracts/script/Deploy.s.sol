// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {CappedToken} from "../src/CappedToken.sol";
import {TokenSale} from "../src/TokenSale.sol";

/// @title Deploy
/// @notice Deploys the capped token and token sale contracts.
/// @dev Reads PRIVATE_KEY from the environment and grants TokenSale MINTER_ROLE after deployment.
contract Deploy is Script {
    uint256 internal constant MAX_SUPPLY = 1_000_000 ether;
    uint256 internal constant BUY_PRICE = 0.001 ether;
    uint256 internal constant SELL_PRICE = 0.0005 ether;

    /// @notice Broadcasts the Sepolia deployment transaction sequence.
    /// @dev FE-6: Grants MINTER_ROLE to TokenSale so purchases can mint missing supply.
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        vm.startBroadcast(deployerPrivateKey);

        CappedToken token = new CappedToken(MAX_SUPPLY, deployer);

        TokenSale tokenSale = new TokenSale(address(token), BUY_PRICE, SELL_PRICE, deployer);

        token.grantRole(token.MINTER_ROLE(), address(tokenSale));

        vm.stopBroadcast();
    }
}
