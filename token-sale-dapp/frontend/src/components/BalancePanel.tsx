import { useBalance, useConnection, useReadContract } from "wagmi";
import { formatEther } from "viem";
import cappedTokenArtifact from "../abi/CappedToken.json";
import { CAPPED_TOKEN_ADDRESS, CHAIN_ID } from "../config/contracts";

// FE-13 and FE-15: Display native ETH and RAZS token balances.
function formatAmount(value: bigint | undefined) {
  return Number(formatEther(value ?? 0n)).toFixed(4);
}

export function BalancePanel() {
  const { address, isConnected } = useConnection();

  const ethBalance = useBalance({
    address,
    chainId: CHAIN_ID,
    query: { 
      enabled: Boolean(address),
      refetchInterval: 5000,
    },
  });

  const tokenBalance = useReadContract({
    address: CAPPED_TOKEN_ADDRESS,
    abi: cappedTokenArtifact.abi,
    functionName: "balanceOf",
    args: address ? [address] : undefined,
    chainId: CHAIN_ID,
    query: { 
      enabled: Boolean(address),
      refetchInterval: 5000,
    },
  });

  const tokenName = useReadContract({
    address: CAPPED_TOKEN_ADDRESS,
    abi: cappedTokenArtifact.abi,
    functionName: "name",
    chainId: CHAIN_ID,
  });

  const tokenSymbol = useReadContract({
    address: CAPPED_TOKEN_ADDRESS,
    abi: cappedTokenArtifact.abi,
    functionName: "symbol",
    chainId: CHAIN_ID,
  });

  if (!isConnected) return null;

  return (
    <div className="space-y-2 rounded-xl border border-slate-700 p-4">
      <p>
        ETH Balance: {formatAmount(ethBalance.data?.value)}{" "}
        {ethBalance.data?.symbol ?? "ETH"}
      </p>

      <p>
        {(tokenName.data as string | undefined) ?? "Token"} Balance:{" "}
        {formatAmount(tokenBalance.data as bigint | undefined)}{" "}
        {(tokenSymbol.data as string | undefined) ?? "RAZS"}
      </p>
    </div>
  );
}
