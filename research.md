# Reactive Omni Buildathon — research notes

Researched 2026-11-29 from official docs (dev.reactive.network) and the official
`Reactive-Network/reactive-lib-omni` library (v0.1.0). Build deadline:
2026-12-06 04:00 CST.

## How Reactive Network works

- A **Reactive Smart Contract (RSC)** is a normal Solidity contract deployed on
  Reactive Network that **subscribes** to event logs on other chains via the
  system contract at `0x8888888888888888888888888888888888888888`
  (`SYSTEM.subscribe(chainId, contract, topic0..3)`, wildcards = `REACTIVE_IGNORE`).
- When a matching log appears, the system contract calls the RSC's
  `react(LogRecord)` (guarded by `onlySystem`). Inside `react()` the contract
  runs arbitrary logic and may **request a callback**:
  `SYSTEM.requestCallbackV_1_0({chainId, recipient, gasLimit, payload})`.
- The network then posts a transaction on the **destination chain** through a
  per-chain **callback proxy**. The first payload argument must be an `address`
  placeholder (`address(0)`): the network overwrites it with the RSC's address
  so the recipient can authenticate the sender.
- Destination contracts inherit `AbstractCallback(callbackProxy, callbackSender)`
  and guard callback methods with BOTH `onlyServiceProvider` (caller is the
  proxy) and `onlyCallbackSender(firstArg)` (origin is our RSC).
- **Economy:** the RSC pays for reactive transactions in REACT from its own
  balance (fund it at deployment; `depositTo()`/`coverDebt()` top up). Callbacks
  are billed to the **recipient contract** on the destination chain, in that
  chain's native token. A contract in debt receives nothing.
- Deployment order is forced: RSC first → callback contract (needs the RSC
  address, immutable) → set recipient on the RSC via an owner setter → fund both.
- Library: `forge install Reactive-Network/reactive-lib-omni`, remapping
  `@reactive/=lib/reactive-lib-omni/`, pragma `^0.8.29`. NOTE: the older
  `reactive-lib` repo (SERVICE_ADDR 0xfffF…f, `emit Callback(...)`) is the
  legacy API — do not use it; the current docs describe reactive-lib-omni.
- Contract verification is via Sourcify (`forge verify-contract --verifier sourcify`).

## Networks (testnet)

| Chain | Chain ID | Role | Callback proxy |
|---|---|---|---|
| Reactive Lasna | 5318007 | RSC home. RPC https://lasna-rpc.rnk.dev/ · explorer https://lasna.reactscan.net/ | 0x8888…8888 (system) |
| Ethereum Sepolia | 11155111 | origin + destination | 0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4 |
| Base Sepolia | 84532 | origin + destination | 0x476F44b11F5C942c58f4c8E3d0300E5710743585 |
| Unichain Sepolia | 1301 | origin + destination | 0x775c9B990ADe401060B78D0e98684eEf8d2466C1 |

Testnet/mainnet must not be mixed within one flow.

## Getting testnet REACT (lREACT)

Send Sepolia ETH to the Reactive faucet contract — **Ethereum Sepolia**
`0x9b9BB25f1A81078C544C829c5EB7822d747Cf434` or **Base Sepolia**
`0x2afaFD298b23b62760711756088F75B7409f5967` — rate **1 ETH → 100 lREACT**,
max 5 ETH per request. Callable via `request(address)` with value.

## Track choice and concept

**Track: "Every Second Counts" ($2,000 / $250)** — time-sensitive DeFi.

**Concept: Stop-Loss Sentinel.** A user parks a volatile position in a vault
and sets a stop price. A price feed on the origin chain emits `PriceUpdated`
events; the RSC on Lasna watches them; the first tick at or below the stop
price triggers a callback that liquidates the whole position into a stablecoin
at the reported price — automatically, in seconds, with no keeper bot, no
polling loop, and no trusted off-chain server that can go down at the exact
moment it is needed (which is precisely when stop-losses fail in practice).

Why this concept:
- **End-to-end demonstrable on testnet with real transactions** — every hop is
  a transaction we can point to: price push (Sepolia) → reactive transaction
  (Lasna) → callback + liquidation (Sepolia). That is exactly what the
  submission requires and what Execution/Integration are scored on.
- **Deterministic trigger**: we control the feed, so the demo fires on cue —
  no dependence on third-party testnet liquidity or oracle update schedules.
- **Genuinely useful**: stop-loss/take-profit is the canonical time-sensitive
  DeFi automation, and Reactive's event-driven model is the natural way to
  build it (vs. keeper networks' polling).
- Origin = destination = Ethereum Sepolia keeps the funding footprint to one
  testnet (Sepolia ETH + lREACT bought with it); contracts are chain-agnostic
  and the same code targets Base/Unichain Sepolia or mainnet by config.

## Architecture

- `PriceFeed` (Sepolia, origin): Chainlink-style feed stand-in; `setPrice()`
  emits `PriceUpdated(uint256 indexed round, uint256 price)` (USD, 1e8 scale).
- `StopLossReactive` (Lasna): subscribes to the feed; keeps stop price +
  trigger latch; on breach requests the liquidation callback. Owner can
  re-arm / adjust the stop / set the recipient.
- `StopLossVault` (Sepolia, destination): `AbstractCallback`; holds the
  position (mock mETH) plus mock mUSD market liquidity; `executeStopLoss`
  sells the full position at the reported price and pays the beneficiary.
- `MockToken`: minimal ERC-20 for the demo asset and stablecoin.

## Status

- Contracts written, **11/11 Foundry tests pass** (full loop simulated with a
  mock system contract etched at the real system address + a mock proxy).
- **Deployed and executed live on testnet 2026-11-29** (phase 2). The funding
  blocker (wallet at 0 everywhere) was resolved with 0.05 Sepolia ETH from a
  faucet; amounts were scaled down from the original ~0.3 ETH plan: 0.01 ETH
  converted to lREACT (1.05 credited), RSC funded with 0.5 lREACT, vault
  funded with 0.01 ETH. The full loop ran on-chain: dip to $2,800 observed
  with no action; crash to $2,400 triggered liquidation of 10 mETH →
  24,000 mUSD to the beneficiary, ≈12 s end-to-end. Addresses and tx hashes
  are in `README.md`; measurements are in `evidence.md`.
