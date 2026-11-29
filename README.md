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

_Pending testnet funding — filled in after deployment (see the deploy section)._

| Item | Address / tx |
|---|---|
| PriceFeed (Sepolia) | TBD |
| Mock mETH / mUSD (Sepolia) | TBD |
| StopLossReactive (Lasna) | TBD |
| StopLossVault (Sepolia) | TBD |
| Price push above stop (no action) | TBD |
| Price crash through stop (trigger) | TBD |
| Reactive transaction on Lasna | TBD |
| Callback + liquidation tx (Sepolia) | TBD |

## Run the tests

```bash
forge install   # pulls forge-std + reactive-lib-omni
forge test      # 11 tests: full event → react → callback → liquidation loop,
                # simulated against a mock system contract etched at the real
                # system address and a mock callback proxy
```

## Deploy & demo (testnet)

Prerequisites: Foundry; a wallet funded with **Sepolia ETH** (≈0.3 ETH is
plenty) and **lREACT** on Lasna — get lREACT by sending Sepolia ETH to the
Reactive faucet contract on Ethereum Sepolia
(`0x9b9BB25f1A81078C544C829c5EB7822d747Cf434`, 1 ETH → 100 lREACT).

```bash
export PK=<deployer-private-key>
export SEPOLIA_RPC=https://ethereum-sepolia-rpc.publicnode.com
export LASNA_RPC=https://lasna-rpc.rnk.dev/

# 1) Sepolia: tokens + feed (feed starts at $3,000)
forge script script/DeployOrigin.s.sol --rpc-url $SEPOLIA_RPC --broadcast --private-key $PK
export ASSET=<from output> STABLE=<from output> FEED=<from output>

# 2) Lasna: reactive contract (stop $2,500, funded with 2 lREACT)
forge script script/DeployReactive.s.sol --rpc-url $LASNA_RPC --broadcast --private-key $PK
export REACTIVE=<from output>

# 3) Sepolia: vault (funded with 0.2 ETH to pay for callbacks)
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
