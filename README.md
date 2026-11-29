# Stop-Loss Sentinel

**A stop-loss that fires itself.** Park a position, set a stop price, and walk
away: when the price feed reports a tick at or below your stop, the position is
liquidated into a stablecoin automatically — no keeper bot, no polling loop,
no off-chain server that can be down at the one moment it matters.

Built with **Reactive Smart Contracts** for the Reactive Omni Buildathon
(track: *Every Second Counts*).

## How it works

```
Ethereum Sepolia                     Reactive Lasna                 Ethereum Sepolia
┌─────────────┐   PriceUpdated    ┌──────────────────┐   callback   ┌────────────────┐
│  PriceFeed  │ ───── event ────► │ StopLossReactive │ ───────────► │ StopLossVault  │
│  (origin)   │                   │  stop = $2,500   │  liquidation │  sells 10 mETH │
└─────────────┘                   └──────────────────┘              │  → 24,000 mUSD │
                                                                    └────────────────┘
```

1. `PriceFeed.setPrice()` emits `PriceUpdated(round, price)` (USD, 1e8 scale).
2. `StopLossReactive` (on Lasna) is subscribed to that event. Its `react()`
   records the price and, on the first tick **at or below the stop price**,
   latches the trigger and calls
   `SYSTEM.requestCallbackV_1_0(...)` targeting the vault.
3. The Reactive Network delivers the callback on Sepolia through the official
   callback proxy (`0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4`). The vault
   authenticates it twice (`onlyServiceProvider` + `onlyCallbackSender`), sells
   the entire position at the reported price into its stablecoin liquidity,
   and pays the proceeds to the beneficiary.

The vault is pre-funded with mock mUSD that stands in for market liquidity
(a DEX pool / market maker) — this is a testnet demonstration with mock
tokens; the reactive trigger path is fully real.

## Contracts

| Contract | Chain | Role |
|---|---|---|
| `src/PriceFeed.sol` | Ethereum Sepolia (origin) | Chainlink-style feed stand-in; emits the watched event |
| `src/StopLossReactive.sol` | Reactive Lasna | Subscribes, evaluates the stop, requests the callback |
| `src/StopLossVault.sol` | Ethereum Sepolia (destination) | Holds the position; executes the liquidation on callback |
| `src/MockToken.sol` | Ethereum Sepolia | Minimal ERC-20 (mETH position asset, mUSD stablecoin) |

## Deployed addresses & proof transactions

Deployed and executed live on testnet, 2026-11-29. Stop = $2,500,
position = 10 mETH, feed started at $3,000.

| Item | Address / tx |
|---|---|
| PriceFeed (Sepolia) | `0x489fEFF6DB51D6F8136ba631d4ccEC0ff433F92f` (deploy tx `0x13eafd609c653b9ce8a769346e0155fc812f414ebf3bfe0a5efa3b49d9892852`) |
| Mock mETH (Sepolia) | `0xbba53BEE8Cf8CE47bE3B848E28f3645352BcD8E5` (deploy tx `0x2dd9d74f2149abd97e130bc9584c84209e51b768b8532a6caafb2ce8120f5418`) |
| Mock mUSD (Sepolia) | `0xc933C692b0587f7163BffFC34894E6602876A503` (deploy tx `0x90604b7bdc8cf95e2484f97a2278186b768b3727ef2019989ac4eccaa98f4a70`) |
| StopLossReactive (Lasna) | `0xe9bE14df9880b93d0c2182b705a46cafdFE5383e` (deploy tx `0x0481523e7e059c2dd614b7f41312e1473ac721ea9e8f4ab6779ebf61d42eaa3f`) |
| StopLossVault (Sepolia) | `0x19bF778ad3d75c0Af09223f71596313dFabc4942` (deploy tx `0x481efa859b246d58a0a4f72f74b1b54f632be475c2a0de2c6590aeee0f71c453`) |
| Price push to $2,800 — above stop, observed, no action (Sepolia) | `0xd2c1b7feefa0a6dcae33f6c8475350cb40e8deefb07b0d27456376b61d2ebd38` → Lasna reaction tx `0x41a239f6e47c608b89bd7b42dfc36f132562ece5cfe12d4dc9f0e3b6df490f44` (`Observed(2800, false)`) |
| Price crash to $2,400 — through the stop (Sepolia) | `0xf1551cdac4debe636724a7d4bf84c980142ff5e1dd49812f18fe6336d78aa42f` |
| Reactive transaction on Lasna (trigger + callback request) | `0x1c4602b09849e77fd9b79c0cbfff3623b049c06b505d29fe3c2183d5414a5204` |
| Callback + liquidation tx (Sepolia, via official callback proxy) | `0x31f9af8e897ee3898451ab4ec98898c8cc1777e72526829e5e6e8d6aedd7d288` |

**Result:** the vault liquidated all 10 mETH at $2,400 → **24,000 mUSD paid to
the beneficiary** (`liquidated() = true`, `liquidationProceeds() = 24000e18`,
verified on-chain). End-to-end latency from the crash price event (Sepolia
block timestamp 05:52:24 UTC) to the liquidation block (05:52:36 UTC):
**≈12 seconds**.

## Run the tests

```bash
forge install   # pulls forge-std + reactive-lib-omni
forge test      # 11 tests: full event → react → callback → liquidation loop,
                # simulated against a mock system contract etched at the real
                # system address and a mock callback proxy
```

## Deploy & demo (testnet)

Prerequisites: Foundry; a wallet funded with **Sepolia ETH** and **lREACT**
on Lasna — get lREACT by sending Sepolia ETH to the Reactive faucet contract
on Ethereum Sepolia (`0x9b9BB25f1A81078C544C829c5EB7822d747Cf434`,
1 ETH → 100 lREACT). The live demo above ran on a lean budget: 0.01 ETH
converted to lREACT, the reactive contract funded with 0.5 lREACT
(`RSC_FUND`), and the vault funded with 0.01 ETH (`VAULT_FUND`) — enough for
the full loop with reserves left over. The script defaults (2 lREACT /
0.2 ETH) are for repeated demos.

```bash
export PK=<deployer-private-key>
export SEPOLIA_RPC=https://ethereum-sepolia-rpc.publicnode.com
export LASNA_RPC=https://lasna-rpc.rnk.dev/

# 1) Sepolia: tokens + feed (feed starts at $3,000)
forge script script/DeployOrigin.s.sol --rpc-url $SEPOLIA_RPC --broadcast --private-key $PK
export ASSET=<from output> STABLE=<from output> FEED=<from output>

# 2) Lasna: reactive contract (stop $2,500; RSC_FUND sets lREACT funding, default 2)
forge script script/DeployReactive.s.sol --rpc-url $LASNA_RPC --broadcast --private-key $PK
export REACTIVE=<from output>

# 3) Sepolia: vault (VAULT_FUND sets callback funding in wei, default 0.2 ETH)
forge script script/DeployVault.s.sol --rpc-url $SEPOLIA_RPC --broadcast --private-key $PK
export VAULT=<from output>

# 4) Wire the vault into the reactive contract, then fund the position
cast send $REACTIVE --rpc-url $LASNA_RPC --private-key $PK "setRecipient(address)" $VAULT
forge script script/SetupDemo.s.sol --rpc-url $SEPOLIA_RPC --broadcast --private-key $PK

# 5) Demo: a dip to $2,800 (above the stop) — observed, no action
cast send $FEED --rpc-url $SEPOLIA_RPC --private-key $PK "setPrice(uint256)" 280000000000

# 6) Demo: a crash to $2,400 (through the stop) — watch the vault liquidate
cast send $FEED --rpc-url $SEPOLIA_RPC --private-key $PK "setPrice(uint256)" 240000000000
cast call $VAULT --rpc-url $SEPOLIA_RPC "liquidated()(bool)"   # → true
cast call $VAULT --rpc-url $SEPOLIA_RPC "liquidationProceeds()(uint256)"  # → 24000 mUSD
```

## Notes

- The reactive contract pays for its own reactive transactions in lREACT;
  the vault pays for callbacks in Sepolia ETH. Both expose `coverDebt()`.
- After a liquidation, `rearm()` on the reactive contract (and a fresh
  position in the vault) resets the sentinel for the next round.
- Same code targets Base Sepolia / Unichain Sepolia or mainnet by changing
  the chain IDs, callback proxy, and feed.

## License

MIT — see `LICENSE`.
