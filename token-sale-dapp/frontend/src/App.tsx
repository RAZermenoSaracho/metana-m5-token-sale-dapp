import { ConnectWallet } from "./components/ConnectWallet";
import { BalancePanel } from "./components/BalancePanel";
import { BuyTokens } from "./components/BuyTokens";
import { SellTokens } from "./components/SellTokens";

function App() {
  return (
    <main className="min-h-screen bg-slate-950 p-8 text-white">
      <section className="mx-auto max-w-3xl space-y-6">
        <h1 className="text-3xl font-bold">RAZS Token Sale DApp</h1>
        <ConnectWallet />
        <BalancePanel />
        <BuyTokens />
        <SellTokens />
      </section>
    </main>
  );
}

export default App;