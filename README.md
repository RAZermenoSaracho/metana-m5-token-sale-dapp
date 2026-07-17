# Module 5 - ERC20 Token Sale DApp

This project implements a capped ERC20 token and a TokenSale contract connected to a React frontend.

The token is called `RAZS`, uses 18 decimals, and has a maximum supply enforced through `_update()`. Minting is restricted with `MINTER_ROLE` using OpenZeppelin `AccessControlDefaultAdminRules`.

The TokenSale contract lets users buy tokens with ETH and sell tokens back for ETH at a lower price. It uses token reserves first before minting new tokens, and tokens sold back to the contract can be resold later.

The frontend is deployed against Sepolia contracts and lets users connect MetaMask, switch to Sepolia, view balances, buy tokens, approve spending, and sell tokens.

## Sepolia Addresses

- CappedToken: `0x1E6262801E5d92da31DA2241686AAe1e79938251`
- TokenSale: `0x16be6A48a089ECA057F452ae7Ac217A0D8930EdF`
- Chain ID: `11155111`

## Requirement Coverage

- [x] FE-1: ERC20 token with name, symbol, decimals, and constructor max supply
- [x] FE-2: Supply cap enforced through `_update()`
- [x] FE-3: Minting restricted with `MINTER_ROLE`
- [x] FE-4: TokenSale uses `Ownable2Step`
- [x] FE-5: TokenSale constructor sets token, buy price, and sell price
- [x] FE-6: TokenSale receives `MINTER_ROLE`
- [x] FE-7: Users can buy tokens with ETH and direct ETH transfers
- [x] FE-8: Users can sell tokens back for ETH
- [x] FE-9: Owner can withdraw ERC20 tokens
- [x] FE-10: Owner can withdraw ETH
- [x] FE-11: Contracts deployed to Sepolia
- [x] FE-12: Frontend connects wallet and switches to Sepolia
- [x] FE-13: Frontend shows ETH balance
- [x] FE-14: Frontend supports buying tokens
- [x] FE-15: Frontend shows token balance
- [x] FE-16: Buy button is disabled when max supply is reached
- [x] FE-17: Sell button is disabled when TokenSale lacks ETH liquidity

## What I Learned

This assignment helped me understand how to combine ERC20 logic, access control, and a sale contract into one complete DApp.

The most important Solidity concept I practiced was enforcing a capped supply by overriding `_update()`. This makes the cap apply only when minting, without blocking normal transfers or burns.

I also learned why the TokenSale contract needs `MINTER_ROLE`. The sale contract should be able to mint missing tokens during purchases, but regular users should not be able to mint directly.

On the frontend side, I practiced using Wagmi and Viem to connect MetaMask, switch networks, read contract state, send transactions, and wait for confirmations.

## Problems & Solutions

One issue I ran into was the role setup. The token admin has to grant `MINTER_ROLE` to the TokenSale contract after deployment. I solved this in the deploy script and verified it in tests.

Another issue was understanding the difference between `approve()` and `sellTokens()`. At first, it looked like selling was completed, but the transaction was only approving token spending. I fixed the frontend by separating the approve and sell states.

I also had to handle token decimals carefully. The contracts use 18 decimals, so the frontend uses `parseEther()` for user input and `formatEther()` for displaying balances.

Finally, balances did not update immediately after transactions. I solved this by refreshing the balance queries so the UI updates without needing a manual page reload.

## Testing Approach

I tested the Solidity contracts with Foundry.

For `CappedToken`, I tested constructor values, role assignment, authorized minting, unauthorized minting, minting exactly up to the cap, rejecting minting above the cap, and normal transfers.

For `TokenSale`, I tested buying with ETH, buying through direct ETH transfers, using reserves before minting, selling tokens for ETH, insufficient liquidity, owner withdrawals, and non-owner withdrawal reverts.

I also manually tested the frontend on Sepolia by connecting MetaMask, switching networks, buying tokens, approving token spending, selling tokens, and checking that balances and disabled buttons updated correctly.

## Running Locally

Foundry:

```bash
cd token-sale-dapp/contracts
forge build
forge test
```

Frontend:

```bash
cd token-sale-dapp/frontend
npm install
npm run dev
npm run build
```
