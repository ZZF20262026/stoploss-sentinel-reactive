# Submission kit — Reactive Omni Buildathon (parent completes the account-side steps)

## ✅ Funding + deployment: DONE (2026-11-29, phase 2)

Deployer wallet: `0x1359a91FeFf1dE87c4623E45d23C6B64a4547Ea1` (key in
`~/workspace/evm-agent/wallet.json`, never share it). The wallet received
0.05 Sepolia ETH from the Google faucet; 0.01 ETH was converted to lREACT
via the Reactive faucet contract (tx
`0x9bcf2c4ac9273022e9bb2659e1099152f1d81a3d2c41cff598170f4522ef6c67`,
1.05 lREACT credited on Lasna). Everything below was deployed and the full
demo loop executed on-chain at scaled funding (RSC 0.5 lREACT, vault
0.01 ETH). Contract addresses and proof hashes are in the DoraHacks draft
section below and in README.md. Remaining balances: ≈0.0149 Sepolia ETH,
≈0.419 lREACT in the wallet; 0.4689 lREACT in the RSC.

<details><summary>Original unblock procedure (kept for reference)</summary>

Needed: **≈0.3 Sepolia ETH** total (the live run used far less — see above).
Any one of these browser faucets works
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

</details>

## Deploy + live loop — executed 2026-11-29

Followed README.md → "Deploy & demo (testnet)" steps 1–6 with scaled
funding (`RSC_FUND=0.5 lREACT`, `VAULT_FUND=0.01 ETH`). Proof hashes
collected (full table in README.md):

- Sepolia: feed deploy `0x13eafd609c653b9ce8a769346e0155fc812f414ebf3bfe0a5efa3b49d9892852`, `setPrice($2,800)` `0xd2c1b7feefa0a6dcae33f6c8475350cb40e8deefb07b0d27456376b61d2ebd38` (no action), `setPrice($2,400)` `0xf1551cdac4debe636724a7d4bf84c980142ff5e1dd49812f18fe6336d78aa42f` (trigger)
- Lasna: dip reaction `0x41a239f6e47c608b89bd7b42dfc36f132562ece5cfe12d4dc9f0e3b6df490f44`; crash reaction with callback request `0x1c4602b09849e77fd9b79c0cbfff3623b049c06b505d29fe3c2183d5414a5204`
- Sepolia: callback + liquidation tx `0x31f9af8e897ee3898451ab4ec98898c8cc1777e72526829e5e6e8d6aedd7d288` (to the official callback proxy `0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4`; emits `StopLossExecuted`) — 10 mETH → 24,000 mUSD to the beneficiary, ≈12 s after the crash event.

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
- **Contract addresses:** PriceFeed (Sepolia) `0x489fEFF6DB51D6F8136ba631d4ccEC0ff433F92f`; Mock mETH `0xbba53BEE8Cf8CE47bE3B848E28f3645352BcD8E5`; Mock mUSD `0xc933C692b0587f7163BffFC34894E6602876A503`; StopLossReactive (Lasna) `0xe9bE14df9880b93d0c2182b705a46cafdFE5383e`; StopLossVault (Sepolia) `0x19bF778ad3d75c0Af09223f71596313dFabc4942`
- **Proof tx hashes:** dip push (no action) `0xd2c1b7feefa0a6dcae33f6c8475350cb40e8deefb07b0d27456376b61d2ebd38` → Lasna reaction `0x41a239f6e47c608b89bd7b42dfc36f132562ece5cfe12d4dc9f0e3b6df490f44`; crash push `0xf1551cdac4debe636724a7d4bf84c980142ff5e1dd49812f18fe6336d78aa42f` → Lasna trigger/callback request `0x1c4602b09849e77fd9b79c0cbfff3623b049c06b505d29fe3c2183d5414a5204` → Sepolia callback + liquidation `0x31f9af8e897ee3898451ab4ec98898c8cc1777e72526829e5e6e8d6aedd7d288` (10 mETH → 24,000 mUSD, ≈12 s end-to-end)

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

- [x] Fund wallet → run deploy steps → fill README/evidence tables (done 2026-11-29, scaled funding: 0.01 ETH converted, RSC 0.5 lREACT, vault 0.01 ETH; full loop executed on-chain)
- [ ] Record demo video per script
- [ ] Push GitHub repo
- [ ] Register + submit on DoraHacks before 2026-12-06 04:00 CST
- [ ] Collect blind reviewer score predictions before results post (evidence.md)
