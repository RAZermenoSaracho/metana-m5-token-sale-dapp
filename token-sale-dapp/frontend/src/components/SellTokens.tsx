// FE-17: Sell tokens only when TokenSale has enough ETH liquidity.

import * as React from "react";
import {
  type BaseError,
  useBalance,
  useConnection,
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

export function SellTokens() {
  const [tokenAmount, setTokenAmount] = React.useState("");

  const { address, isConnected } = useConnection();

  const approveWrite = useWriteContract();
  const sellWrite = useWriteContract();

  const sellPrice = useReadContract({
    address: TOKEN_SALE_ADDRESS,
    abi: tokenSaleArtifact.abi,
    functionName: "sellPrice",
    chainId: CHAIN_ID,
  });

  const allowance = useReadContract({
    address: CAPPED_TOKEN_ADDRESS,
    abi: cappedTokenArtifact.abi,
    functionName: "allowance",
    args: address ? [address, TOKEN_SALE_ADDRESS] : undefined,
    chainId: CHAIN_ID,
    query: {
      enabled: Boolean(address),
    },
  });

  const tokenSaleEthBalance = useBalance({
    address: TOKEN_SALE_ADDRESS,
    chainId: CHAIN_ID,
    query: {
      enabled: true,
    },
  });

  const approveReceipt = useWaitForTransactionReceipt({
    hash: approveWrite.data,
    chainId: CHAIN_ID,
  });

  const sellReceipt = useWaitForTransactionReceipt({
    hash: sellWrite.data,
    chainId: CHAIN_ID,
  });

  const sellPriceValue = (sellPrice.data as bigint | undefined) ?? 0n;
  const allowanceValue = (allowance.data as bigint | undefined) ?? 0n;
  const tokenSaleEthBalanceValue = tokenSaleEthBalance.data?.value ?? 0n;

  const amountInTokenUnits =
    tokenAmount && Number(tokenAmount) > 0 ? parseEther(tokenAmount) : 0n;

  const ethExpected =
    amountInTokenUnits > 0n
      ? (amountInTokenUnits * sellPriceValue) / parseEther("1")
      : 0n;

  const hasEnoughAllowance =
    amountInTokenUnits > 0n && allowanceValue >= amountInTokenUnits;

  const hasEnoughLiquidity =
    ethExpected > 0n && tokenSaleEthBalanceValue >= ethExpected;

  React.useEffect(() => {
    if (approveReceipt.isSuccess) {
      allowance.refetch();
    }
  }, [approveReceipt.isSuccess]);

  React.useEffect(() => {
    if (sellReceipt.isSuccess) {
      allowance.refetch();
      tokenSaleEthBalance.refetch();
    }
  }, [sellReceipt.isSuccess]);

  function handleApprove() {
    if (!amountInTokenUnits) return;

    approveWrite.writeContract({
      address: CAPPED_TOKEN_ADDRESS,
      abi: cappedTokenArtifact.abi,
      functionName: "approve",
      chainId: CHAIN_ID,
      args: [TOKEN_SALE_ADDRESS, amountInTokenUnits],
    });
  }

  function submit(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();

    if (!amountInTokenUnits) return;
    if (!hasEnoughAllowance) return;
    if (!hasEnoughLiquidity) return;

    sellWrite.writeContract({
      address: TOKEN_SALE_ADDRESS,
      abi: tokenSaleArtifact.abi,
      functionName: "sellTokens",
      chainId: CHAIN_ID,
      args: [amountInTokenUnits],
    });
  }

  if (!isConnected) return null;

  return (
    <form
      onSubmit={submit}
      className="space-y-3 rounded-xl border border-slate-700 p-4"
    >
      <h2 className="text-xl font-semibold">Sell RAZS Tokens</h2>

      <p className="text-sm text-slate-300">
        Sell Price: {formatEther(sellPriceValue)} ETH per token
      </p>

      <p className="text-sm text-slate-300">
        Expected ETH: {formatEther(ethExpected)} ETH
      </p>

      <p className="text-sm text-slate-300">
        TokenSale ETH Liquidity: {formatEther(tokenSaleEthBalanceValue)} ETH
      </p>

      <input
        name="tokenAmount"
        type="number"
        step="0.001"
        min="0"
        placeholder="Token amount"
        value={tokenAmount}
        onChange={(event) => setTokenAmount(event.target.value)}
        className="w-full rounded-lg border border-slate-700 bg-slate-900 px-3 py-2 text-white"
        required
      />

      {!hasEnoughAllowance ? (
        <button
          type="button"
          disabled={
            approveWrite.isPending ||
            approveReceipt.isLoading ||
            amountInTokenUnits === 0n
          }
          onClick={handleApprove}
          className="rounded-lg bg-amber-600 px-4 py-2 font-semibold disabled:cursor-not-allowed disabled:opacity-50"
        >
          {approveWrite.isPending
            ? "Confirming Approval..."
            : approveReceipt.isLoading
              ? "Waiting for Approval..."
              : "Approve Spending"}
        </button>
      ) : (
        <button
          disabled={
            sellWrite.isPending ||
            sellReceipt.isLoading ||
            amountInTokenUnits === 0n ||
            !hasEnoughLiquidity
          }
          type="submit"
          className="rounded-lg bg-blue-600 px-4 py-2 font-semibold disabled:cursor-not-allowed disabled:opacity-50"
        >
          {!hasEnoughLiquidity
            ? "Insufficient Liquidity"
            : sellWrite.isPending
              ? "Confirming Sale..."
              : sellReceipt.isLoading
                ? "Waiting for Sale..."
                : "Sell Tokens"}
        </button>
      )}

      {approveWrite.data && (
        <p className="break-all text-sm text-slate-300">
          Approval Hash: {approveWrite.data}
        </p>
      )}

      {sellWrite.data && (
        <p className="break-all text-sm text-slate-300">
          Sale Hash: {sellWrite.data}
        </p>
      )}

      {approveReceipt.isSuccess && (
        <p className="text-sm text-green-400">
          Approval confirmed. You can now sell.
        </p>
      )}

      {sellReceipt.isSuccess && (
        <p className="text-sm text-green-400">
          Sale confirmed.
        </p>
      )}

      {approveWrite.error && (
        <p className="text-sm text-red-400">
          Approval Error:{" "}
          {(approveWrite.error as BaseError).shortMessage ||
            approveWrite.error.message}
        </p>
      )}

      {sellWrite.error && (
        <p className="text-sm text-red-400">
          Sale Error:{" "}
          {(sellWrite.error as BaseError).shortMessage ||
            sellWrite.error.message}
        </p>
      )}
    </form>
  );
}
