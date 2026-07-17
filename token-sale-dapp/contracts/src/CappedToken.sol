// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {
    AccessControlDefaultAdminRules
} from "@openzeppelin/contracts/access/extensions/AccessControlDefaultAdminRules.sol";

/// @title CappedToken
/// @notice ERC20 token with a maximum supply cap and role-based minting.
/// @dev Uses OpenZeppelin ERC20 and AccessControlDefaultAdminRules. The supply cap must be enforced by overriding `_update()`.
contract CappedToken is ERC20, AccessControlDefaultAdminRules {
    // FE-3: MINTER_ROLE restricts minting to approved accounts.
    /// @notice Role identifier for accounts allowed to mint new tokens.
    /// @dev AccessControlDefaultAdminRules governs role administration.
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    // FE-1: MAX_SUPPLY is initialized in the constructor.
    /// @notice Maximum number of tokens that can ever exist.
    /// @dev Enforced during minting by the `_update()` override.
    uint256 public immutable MAX_SUPPLY;

    /// @notice Thrown when minting would exceed the maximum token supply.
    /// @param attemptedSupply The total supply that would exist after minting.
    /// @param maxSupply The configured maximum supply.
    error MaxSupplyExceeded(uint256 attemptedSupply, uint256 maxSupply);

    /// @notice Thrown when the max supply is zero.
    error InvalidMaxSupply();

    /// @notice Thrown when the initial admin is the zero address.
    error InvalidInitialAdmin();

    /// @notice Deploys the capped ERC20 token.
    /// @dev Initializes ERC20 metadata, MAX_SUPPLY, and default admin rules.
    /// @param maxSupply_ Maximum allowed token supply.
    /// @param initialAdmin Address that receives the default admin role.
    constructor(uint256 maxSupply_, address initialAdmin)
        ERC20("RAZS", "RAZS")
        AccessControlDefaultAdminRules(0, initialAdmin)
    {
        if (maxSupply_ == 0) {
            revert InvalidMaxSupply();
        }
        if (initialAdmin == address(0)) {
            revert InvalidInitialAdmin();
        }
        MAX_SUPPLY = maxSupply_;
    }

    // FE-3: Only MINTER_ROLE holders can mint.
    /// @notice Mints new tokens to a target address.
    /// @dev Only accounts with MINTER_ROLE can call this function. The cap check happens inside `_update()`.
    /// @param to Address that will receive the minted tokens.
    /// @param amount Amount of tokens to mint.
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        _mint(to, amount);
    }

    // FE-2: The supply cap is enforced by overriding `_update()`.
    /// @notice Handles token transfers, minting, and burning.
    /// @dev Overrides ERC20 `_update()` to enforce MAX_SUPPLY only when minting.
    /// @param from Address tokens are moved from. `address(0)` means minting.
    /// @param to Address tokens are moved to. `address(0)` means burning.
    /// @param value Amount of tokens being moved.
    function _update(address from, address to, uint256 value) internal override {
        if (from == address(0)) {
            uint256 newSupply = totalSupply() + value;
            if (newSupply > MAX_SUPPLY) {
                revert MaxSupplyExceeded(newSupply, MAX_SUPPLY);
            }
        }

        super._update(from, to, value);
    }
}
