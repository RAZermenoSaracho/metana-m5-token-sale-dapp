// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {CappedToken} from "./CappedToken.sol";

// FE-4: TokenSale inherits Ownable2Step for two-step ownership transfers.
/// @title TokenSale
/// @notice Token sale contract where users can buy and sell ERC20 tokens using ETH.
/// @dev Uses token reserves first when selling tokens to buyers, and mints only when reserves are insufficient.
contract TokenSale is Ownable2Step, ReentrancyGuard {
    using SafeERC20 for IERC20;

    /// @notice ERC20 token sold by this contract.
    /// @dev Points to the CappedToken contract.
    CappedToken public immutable token;

    /// @notice Price in wei users pay to buy one whole token unit.
    uint256 public immutable buyPrice;

    /// @notice Price in wei users receive when selling one whole token unit.
    /// @dev This should be lower than buyPrice so the sale contract keeps a spread.
    uint256 public immutable sellPrice;

    /// @notice Thrown when a zero address is provided.
    error InvalidTokenAddress();

    /// @notice Thrown when buy or sell price is zero.
    error InvalidPrice();

    /// @notice Thrown when sell price is greater than or equal to buy price.
    error InvalidPriceSpread();

    /// @notice Thrown when ETH sent does not buy at least one token unit.
    error InsufficientEthSent();

    /// @notice Thrown when ETH sent is not an exact multiple of buy price.
    error InvalidEthAmount();

    /// @notice Thrown when token amount is zero.
    error InvalidTokenAmount();

    /// @notice Thrown when the contract lacks enough ETH to pay a seller.
    /// @param requiredEth ETH required for the sale.
    /// @param availableEth ETH available in this contract.
    error InsufficientEthLiquidity(uint256 requiredEth, uint256 availableEth);

    /// @notice Thrown when ETH transfer fails.
    error EthTransferFailed();

    /// @notice Emitted when a user buys tokens.
    /// @param buyer Address that bought tokens.
    /// @param ethPaid Amount of ETH paid.
    /// @param tokensReceived Amount of tokens received.
    event TokensPurchased(address indexed buyer, uint256 ethPaid, uint256 tokensReceived);

    /// @notice Emitted when a user sells tokens.
    /// @param seller Address that sold tokens.
    /// @param tokensSold Amount of tokens sold.
    /// @param ethReceived Amount of ETH received.
    event TokensSold(address indexed seller, uint256 tokensSold, uint256 ethReceived);

    /// @notice Emitted when the owner withdraws ETH.
    /// @param owner Address that withdrew ETH.
    /// @param amount Amount of ETH withdrawn.
    event EthWithdrawn(address indexed owner, uint256 amount);

    /// @notice Emitted when the owner withdraws tokens.
    /// @param owner Address that withdrew tokens.
    /// @param amount Amount of tokens withdrawn.
    event TokensWithdrawn(address indexed owner, uint256 amount);

    // FE-5: Constructor initializes token, buy price, sell price, and owner.
    /// @notice Deploys the token sale contract.
    /// @dev The deployer becomes the owner through Ownable. The token sale must later receive MINTER_ROLE from the token admin.
    /// @param token_ Address of the capped ERC20 token.
    /// @param buyPrice_ Price in wei paid by users to buy one token unit.
    /// @param sellPrice_ Price in wei paid back to users for selling one token unit.
    /// @param initialOwner Address that receives ownership of the sale contract.
    constructor(address token_, uint256 buyPrice_, uint256 sellPrice_, address initialOwner) Ownable(initialOwner) {
        if (token_ == address(0)) {
            revert InvalidTokenAddress();
        }
        if (buyPrice_ == 0 || sellPrice_ == 0) {
            revert InvalidPrice();
        }
        if (sellPrice_ >= buyPrice_) {
            revert InvalidPriceSpread();
        }
        token = CappedToken(token_);
        buyPrice = buyPrice_;
        sellPrice = sellPrice_;
    }

    // FE-7: Users buy tokens with ETH through an explicit function call.
    /// @notice Buys tokens using ETH sent in the transaction.
    /// @dev Uses existing token reserves first and only mints the missing amount if reserves are insufficient.
    function buyTokens() external payable nonReentrant {
        _buyTokens(msg.sender, msg.value);
    }

    // FE-7: Direct ETH transfers are treated as token purchases.
    /// @notice Allows users to buy tokens by sending ETH directly to the contract.
    /// @dev Calls the same internal buying logic used by buyTokens().
    receive() external payable nonReentrant {
        _buyTokens(msg.sender, msg.value);
    }

    // FE-8: Approved users can sell tokens back for ETH.
    /// @notice Sells tokens back to the contract in exchange for ETH.
    /// @dev User must approve this contract before calling sellTokens().
    /// @param amount Amount of tokens to sell.
    function sellTokens(uint256 amount) external nonReentrant {
        if (amount == 0) {
            revert InvalidTokenAmount();
        }
        uint256 ethOwed = (amount * sellPrice) / 10 ** token.decimals();
        if (address(this).balance < ethOwed) {
            revert InsufficientEthLiquidity(ethOwed, address(this).balance);
        }
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        _sendETH(msg.sender, ethOwed);
        emit TokensSold(msg.sender, amount, ethOwed);
    }

    // FE-9: Owner can withdraw ERC20 token reserves.
    /// @notice Withdraws ERC20 token reserves from the contract.
    /// @dev Only the owner can withdraw tokens.
    /// @param amount Amount of tokens to withdraw.
    function withdrawTokens(uint256 amount) external onlyOwner nonReentrant {
        IERC20(token).safeTransfer(msg.sender, amount);
        emit TokensWithdrawn(msg.sender, amount);
    }

    // FE-10: Owner can withdraw ETH liquidity.
    /// @notice Withdraws ETH from the token sale contract.
    /// @dev Only the owner can withdraw ETH.
    /// @param amount Amount of ETH to withdraw.
    function withdrawETH(uint256 amount) external onlyOwner nonReentrant {
        if (address(this).balance < amount) {
            revert InsufficientEthLiquidity(amount, address(this).balance);
        }
        _sendETH(msg.sender, amount);
        emit EthWithdrawn(msg.sender, amount);
    }

    // FE-7: Purchases consume reserves before minting missing tokens.
    /// @notice Internal buying logic shared by buyTokens() and receive().
    /// @dev Uses contract token reserves first. If reserves are insufficient, mints only the missing amount.
    /// @param buyer Address receiving purchased tokens.
    /// @param ethAmount Amount of ETH paid.
    function _buyTokens(address buyer, uint256 ethAmount) internal {
        if (ethAmount == 0) {
            revert InsufficientEthSent();
        }
        if (ethAmount % buyPrice != 0) {
            revert InvalidEthAmount();
        }
        uint256 wholeTokensToBuy = ethAmount / buyPrice;
        uint256 tokensToBuy = wholeTokensToBuy * 10 ** token.decimals();
        uint256 reserveBalance = IERC20(token).balanceOf(address(this));
        if (reserveBalance >= tokensToBuy) {
            IERC20(token).safeTransfer(buyer, tokensToBuy);
        } else {
            if (reserveBalance > 0) {
                IERC20(token).safeTransfer(buyer, reserveBalance);
            }
            uint256 missingAmount = tokensToBuy - reserveBalance;
            token.mint(buyer, missingAmount);
        }
        emit TokensPurchased(buyer, ethAmount, tokensToBuy);
    }

    /// @notice Sends ETH to a recipient.
    /// @dev Uses low-level call and reverts if the transfer fails.
    /// @param to Recipient address.
    /// @param amount ETH amount to send.
    function _sendETH(address to, uint256 amount) internal {
        (bool success,) = to.call{value: amount}("");
        if (!success) {
            revert EthTransferFailed();
        }
    }
}
