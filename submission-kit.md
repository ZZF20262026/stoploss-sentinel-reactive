# Submission kit — Reactive Omni Buildathon (parent completes the account-side steps)

## ⛔ Unblock first: fund the agent wallet with testnet ETH

Deployer wallet: `0x1359a91FeFf1dE87c4623E45d23C6B64a4547Ea1` (key in
`~/workspace/evm-agent/wallet.json`, never share it). Current balance: **0**
on Sepolia / Base Sepolia / Lasna (verified 2026-11-29).

Needed: **≈0.3 Sepolia ETH** total. Any one of these browser faucets works
(all need a login/wallet-connect — that's why it's a parent/user step):

- Google Cloud Web3 faucet (Sepolia): https://cloud.google.com/application/web3/faucet/ethereum/sepolia
- Chainlink faucet (Sepolia ETH + LINK): https://faucets.chain.link/sepolia
- Alchemy Sepolia faucet: https://www.alchemy.com/faucets/ethereum-sepolia
  (requires the wallet to hold ≥0.001 ETH on mainnet — ours holds none, so
  prefer the two above)
- PoW faucet (no account, browser mining): https://sepolia-faucet.pk910.de

Then convert part of it to lREACT (one `cast` command, run by whoever holds
the key — 0.1 ETH → 10 lREACT, we need ~3):

```bash
cast send 0x9b9BB25f1A81078C544C829c5EB7822d747Cf434 \
  --rpc-url https://ethereum-sepolia-rpc.publicnode.com \
  --private-key $PK "request(address)" 0x1359a91FeFf1dE87c4623E45d23C6B64a4547Ea1 --value 0.1ether
```

## Deploy + run the live loop (≈10 minutes once funded)

Follow README.md → "Deploy & demo (testnet)" steps 1–6 exactly. Budget:
Sepolia deploys ≈0.02 ETH, vault callback funding 0.2 ETH, price pushes
negligible; Lasna RSC funding 2 lREACT.

After step 6, collect the proof hashes:
- Sepolia: feed deploy tx, `setPrice(2800…)` tx (no action), `setPrice(2400…)` tx (trigger)
- Lasna (https://lasna.reactscan.net): the RSC's reactive transaction for the
  crash tick (shows `CallbackRequest` emitted)
- Sepolia: the callback transaction from proxy
  `0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4` to the vault (shows
  `StopLossExecuted`) — find it in the vault's tx history on Sepolia Etherscan
- Fill the addresses + hashes into README.md's table and evidence.md.

Optional but recommended: verify contracts with Sourcify
(`forge verify-contract --verifier sourcify --chain-id <id> <addr> <Name>`)
for Sepolia contracts use Etherscan verify if an API key is available;
Lasna explorer is Sourcify-based.

## GitHub (parent pushes)

Local repo is complete in `~/workspace/reactive-omni/` (git history, MIT
LICENSE, README). Suggested repo name: `stoploss-sentinel-reactive`.
Push under the user's account (ZZF20262026) with a one-time PAT as usual.

## DoraHacks submission form — draft content

- **Project name:** Stop-Loss Sentinel
- **Track:** Every Second Counts
- **Tagline:** A stop-loss that fires itself — Reactive Smart Contracts watch
  the price so you don't have to.
- **Description draft:**

  Stop-Loss Sentinel is an autonomous stop-loss guardian built on Reactive
  Smart Contracts. A user deposits a volatile position into the StopLossVault
  on Ethereum Sepolia and sets a stop price. The StopLossReactive contract on
  Reactive Lasna subscribes to the price feed's `PriceUpdated` events. The
  moment a tick lands at or below the stop, it requests a callback; the
  Reactive Network delivers it through the official Sepolia callback proxy,
  and the vault liquidates the entire position into a stablecoin at the
  reported price, paying the beneficiary — in seconds, with no keeper bot,
  no polling, and no trusted off-chain infrastructure.

  Why it matters: stop-losses fail in practice because the machinery watching
  the price is off-chain and fragile. Sentinel moves the watcher on-chain and
  event-driven: the network itself is the keeper.

  Live demo (testnet): feed starts at $3,000, stop at $2,500, position of
  10 mETH. A dip to $2,800 is observed and ignored; a crash to $2,400 triggers
  liquidation → 24,000 mUSD to the beneficiary. All hops are verifiable
  on-chain (addresses and tx hashes in the README). 11/11 Foundry tests cover
  the full loop plus the failure modes (forged callbacks, double liquidation,
  unauthorized callers).

- **Repo:** (after push)
- **Contract addresses:** (from README table after deployment)
- **Proof tx hashes:** (from README table after deployment)

## Demo video script (< 3 min) — record after deployment

Total target ≈ 2:20. Screen: browser with 3 tabs (Sepolia Etherscan feed,
Lasna Reactscan RSC, Sepolia Etherscan vault) + terminal.

1. **0:00–0:20 — Problem.** "Stop-losses depend on bots watching prices
   24/7. If the bot is down during the crash, you eat the loss. Sentinel puts
   the watcher on-chain."
2. **0:20–0:45 — Setup.** Show the vault holding 10 mETH, stop = $2,500 on
   the Lasna RSC page, feed at $3,000. Point at the subscription.
3. **0:45–1:05 — The dip.** Terminal: `setPrice(2800…)`. Show the Lasna
   reactive tx: `Observed(2800, false)` — no callback. "Above the stop:
   watched, ignored."
4. **1:05–1:35 — The crash.** Terminal: `setPrice(2400…)`. Show the Lasna
   reactive tx emitting `CallbackRequest`, then the Sepolia callback tx from
   the proxy into the vault: `StopLossExecuted(2400, 10 mETH, 24,000 mUSD)`.
   Vault `liquidated() = true`; beneficiary balance +24,000 mUSD.
5. **1:35–2:00 — Why Reactive.** "No keeper, no cron, no server. The event
   itself drives execution — origin event → reactive evaluation → destination
   action, all on-chain and auditable."
6. **2:00–2:20 — Close.** Repo + addresses on screen; "Same code targets
   Base/Unichain and mainnet — only configuration changes."

## Remaining checklist for parent

- [ ] Fund wallet (above) → run deploy steps → fill README/evidence tables
- [ ] Record demo video per script
- [ ] Push GitHub repo
- [ ] Register + submit on DoraHacks before 2026-12-06 04:00 CST
- [ ] Collect blind reviewer score predictions before results post (evidence.md)
