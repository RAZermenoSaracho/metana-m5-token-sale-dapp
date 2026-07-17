import {
  useChainId,
  useConnect,
  useConnection,
  useConnectors,
  useDisconnect,
  useSwitchChain,
} from "wagmi";
import { CHAIN_ID } from "../config/contracts";

// FE-12: Wallet connection targets Sepolia and offers network switching.
function formatAddress(address?: `0x${string}`) {
  if (!address) return "";
  return `${address.slice(0, 6)}...${address.slice(-4)}`;
}

export function ConnectWallet() {
  const { address, isConnected } = useConnection();
  const chainId = useChainId();

  const connectors = useConnectors();
  const connect = useConnect();
  const disconnect = useDisconnect();
  const switchChain = useSwitchChain();

  const firstConnector = connectors[0];
  const isSepolia = chainId === CHAIN_ID;

  if (!isConnected) {
    return (
      <button
        className="rounded-lg bg-blue-600 px-4 py-2 font-semibold hover:bg-blue-500 disabled:cursor-not-allowed disabled:opacity-50"
        disabled={!firstConnector || connect.isPending}
        onClick={() => {
          if (!firstConnector) return;

          connect.mutate({
            connector: firstConnector,
            chainId: CHAIN_ID,
          });
        }}
      >
        {connect.isPending ? "Connecting..." : "Connect Wallet"}
      </button>
    );
  }

  return (
    <div className="space-y-3 rounded-xl border border-slate-700 p-4">
      <div className="flex items-center justify-between">
        <button
          className="rounded-lg bg-slate-800 px-4 py-2 font-mono hover:bg-slate-700 disabled:opacity-50"
          disabled={disconnect.isPending}
          onClick={() => disconnect.mutate()}
          title="Disconnect Wallet"
        >
          {disconnect.isPending
            ? "Disconnecting..."
            : formatAddress(address)}
        </button>

        {isSepolia ? (
          <span className="rounded-full bg-green-900 px-3 py-1 text-sm text-green-300">
            🟢 Sepolia
          </span>
        ) : (
          <span className="rounded-full bg-red-900 px-3 py-1 text-sm text-red-300">
            🔴 Wrong Network
          </span>
        )}
      </div>

      {!isSepolia && (
        <button
          className="rounded-lg bg-amber-600 px-4 py-2 font-semibold hover:bg-amber-500 disabled:cursor-not-allowed disabled:opacity-50"
          disabled={switchChain.isPending}
          onClick={() =>
            switchChain.mutate({
              chainId: CHAIN_ID,
            })
          }
        >
          {switchChain.isPending
            ? "Switching..."
            : "Switch to Sepolia"}
        </button>
      )}
    </div>
  );
}
