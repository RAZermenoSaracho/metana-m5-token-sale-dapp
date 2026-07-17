// FE-14 and FE-16: Buy tokens with ETH and disable purchases after MAX_SUPPLY.

import * as React from "react";
import {
  type BaseError,
  useReadContract,
  useWaitForTransactionReceipt,
  useWriteContract,
} from "wagmi";
import { formatEther, parseEther } from "viem";
import cappedTokenArtifact from "../abi/CappedToken.json";
import tokenSaleArtifact from "../abi/TokenSale.json";
import {
  CAPPED_TOKEN_ADDRESS,
  TOKEN_SALE_ADDRESS,
  CHAIN_ID,
} from "../config/contracts";

export function BuyTokens() {
  const [ethAmount, setEthAmount] = React.useState("");

  const {
    data: hash,
    error,
    isPending,
    writeContract,
  } = useWriteContract();

  const totalSupply = useReadContract({
    address: CAPPED_TOKEN_ADDRESS,
    abi: cappedTokenArtifact.abi,
    functionName: "totalSupply",
    chainId: CHAIN_ID,
  });

  const maxSupply = useReadContract({
    address: CAPPED_TOKEN_ADDRESS,
    abi: cappedTokenArtifact.abi,
    functionName: "MAX_SUPPLY",
    chainId: CHAIN_ID,
  });

  const buyPrice = useReadContract({
    address: TOKEN_SALE_ADDRESS,
    abi: tokenSaleArtifact.abi,
    functionName: "buyPrice",
    chainId: CHAIN_ID,
  });

  const { isLoading: isConfirming, isSuccess: isConfirmed } =
    useWaitForTransactionReceipt({
      hash,
      chainId: CHAIN_ID,
    });

  const totalSupplyValue = (totalSupply.data as bigint | undefined) ?? 0n;
  const maxSupplyValue = (maxSupply.data as bigint | undefined) ?? 0n;
  const buyPriceValue = (buyPrice.data as bigint | undefined) ?? 0n;

  const isSoldOut = maxSupplyValue > 0n && totalSupplyValue >= maxSupplyValue;
  
  const ethAmountValue =
    ethAmount && Number(ethAmount) > 0
      ? parseEther(ethAmount)
      : 0n;

  const tokensExpected =
    buyPriceValue > 0n
      ? (ethAmountValue * parseEther("1")) / buyPriceValue
      : 0n;

  function submit(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();

    if (!ethAmount || Number(ethAmount) <= 0) return;

    writeContract({
      address: TOKEN_SALE_ADDRESS,
      abi: tokenSaleArtifact.abi,
      functionName: "buyTokens",
      chainId: CHAIN_ID,
      value: parseEther(ethAmount),
    });
  }

  return (
    <form onSubmit={submit} className="space-y-3 rounded-xl border border-slate-700 p-4">
      <h2 className="text-xl font-semibold">Buy RAZS Tokens</h2>

      <p className="text-sm text-slate-300">
        Buy Price: {formatEther(buyPriceValue)} ETH per token
      </p>

      <p className="text-sm text-slate-300">
        Expected Tokens: {formatEther(tokensExpected)} RAZS
      </p>

      <p className="text-sm text-slate-300">
        Supply: {formatEther(totalSupplyValue)} / {formatEther(maxSupplyValue)} RAZS
      </p>

      <input
        name="ethAmount"
        type="number"
        step="0.001"
        min="0"
        placeholder="ETH amount"
        value={ethAmount}
        onChange={(event) => setEthAmount(event.target.value)}
        className="w-full rounded-lg border border-slate-700 bg-slate-900 px-3 py-2 text-white"
        required
      />

      <button
        disabled={isPending || isConfirming || isSoldOut}
        type="submit"
        className="rounded-lg bg-blue-600 px-4 py-2 font-semibold disabled:cursor-not-allowed disabled:opacity-50"
      >
        {isSoldOut
          ? "Sold Out"
          : isPending
            ? "Confirming..."
            : isConfirming
              ? "Waiting..."
              : "Buy Tokens"}
      </button>

      {hash && (
        <p className="break-all text-sm text-slate-300">
          Transaction Hash: {hash}
        </p>
      )}

      {isConfirmed && (
        <p className="text-sm text-green-400">
          Transaction confirmed.
        </p>
      )}

      {error && (
        <p className="text-sm text-red-400">
          Error: {(error as BaseError).shortMessage || error.message}
        </p>
      )}
    </form>
  );
}
