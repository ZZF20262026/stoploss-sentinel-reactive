# Project evidence record — reactive-omni-buildathon (Stop-Loss Sentinel)

- Contest / platform: Reactive Omni Buildathon on DoraHacks — track "Every Second Counts"
- Prize / places / deadline: $5,500 total in REACT; track prizes $2,000 / $250; deadline 2026-12-06 04:00 CST (2026-12-05 20:00 UTC)
- Rule C check (reward form / region / AI allowed / claim conditions): PASS per parent verification — prizes paid in REACT token to wallet; fully online; no entry fee; no region exclusion found in rules.
- Competitiveness estimate (difficulty, field size, rubric, our gap): Judged 1–5 on Execution / Integration / Usefulness / Craft by the Reactive team. Submission requires real testnet tx hashes proving the full event→callback loop, which filters out vaporware entries; our gap was testnet funding (see Stability), not engineering.
- Submission link / ID: PENDING — parent registers/submits on DoraHacks; GitHub push also parent-side.
- Submitted at (time, timezone): —
- Version / commit (full sha): see git log in this repo (filled at push time).

## Functional correctness
- Official test/grader command: no official grader; local verification = `forge test` (full loop simulated: mock system contract etched at the real system address 0x8888…8888 + mock callback proxy).
- Result + pass rate: **11 passed / 0 failed (100%)** — subscription on deploy, no-op above stop, callback request at/below stop (chain/recipient/gas/payload asserted byte-for-byte), trigger latch + rearm, full liquidation math (10 mETH @ $2,400 → 24,000 mUSD to beneficiary), double-liquidation revert, non-proxy caller revert, wrong-sender revert, non-system react() revert, unrelated event ignored, feed event emission.
- Run date / environment: 2026-11-29, Foundry 1.10.1, solc 0.8.29, reactive-lib-omni v0.1.0.

## Performance (reproducible)
- Benchmark or run data (command + numbers): `forge test` suite runs in ~4 ms CPU; full-loop test gas 524,909 (local simulation incl. mocks). **Live on-chain loop measured 2026-11-29:** crash price push landed in Sepolia block 12234929 (ts 05:52:24 UTC); liquidation callback landed in Sepolia block 12234930 (ts 05:52:36 UTC) — **end-to-end latency ≈12 s** (origin event → Lasna reaction → destination liquidation). The $2,800 dip was likewise observed on Lasna within one polling interval (≤10 s).
- Live loop proof (all verifiable on-chain): dip push `0xd2c1b7feefa0a6dcae33f6c8475350cb40e8deefb07b0d27456376b61d2ebd38` → Lasna reaction `0x41a239f6e47c608b89bd7b42dfc36f132562ece5cfe12d4dc9f0e3b6df490f44` (Observed, no action); crash push `0xf1551cdac4debe636724a7d4bf84c980142ff5e1dd49812f18fe6336d78aa42f` → Lasna trigger `0x1c4602b09849e77fd9b79c0cbfff3623b049c06b505d29fe3c2183d5414a5204` → Sepolia callback/liquidation `0x31f9af8e897ee3898451ab4ec98898c8cc1777e72526829e5e6e8d6aedd7d288` (sent to the official callback proxy `0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4`, which called the vault). Final state read back via `cast call`: `liquidated()=true`, `liquidationPrice()=2400e8`, `liquidatedAmount()=10e18`, `liquidationProceeds()=24000e18`, beneficiary mUSD balance = 24,000, vault mETH = 0.
- Cost of the live loop: RSC spent 0.0311 lREACT for two reactions (0.5 → 0.4689 lREACT); vault ETH balance essentially unchanged (0.01 → 0.009999999 ETH; testnet callback billing nominal at execution time).
- Baseline comparison: n/a (no baseline implementation).

## Safety / boundaries
- Boundary tests run + results: price exactly AT the stop triggers (<= semantics) ✓; second liquidation reverts ✓; callback from non-proxy address reverts `NotAuthorized` ✓; callback with forged sender reverts `CallbackNotAuthorized` ✓; `react()` from non-system caller reverts ✓; unrelated topic0 ignored without reverting (avoids billing for revert spam) ✓; empty-position liquidation reverts (in code, `require(amountIn > 0)`) — covered by design review, not a dedicated test.

## Stability
- Errors / timeouts / failures observed during development and final runs:
  - Agent wallet balance was 0 on Ethereum Sepolia, Base Sepolia and Lasna (verified via RPC 2026-11-29) → deployment was blocked until faucet funding arrived. **Resolved 2026-11-29:** wallet received 0.05 Sepolia ETH (Google faucet); 0.01 ETH was converted via the Reactive faucet contract (tx `0x9bcf2c4ac9273022e9bb2659e1099152f1d81a3d2c41cff598170f4522ef6c67`) crediting 1.05 lREACT on Lasna. Funding was scaled down from the original runbook (RSC 0.5 lREACT instead of 2; vault 0.01 ETH instead of 0.2) — sufficient for the full demo loop with reserves left (wallet retains ≈0.0149 Sepolia ETH and ≈0.419 lREACT; RSC retains 0.4689 lREACT).
  - Docs/library mismatch found and resolved: GitHub `reactive-lib` is the legacy API (0xfffF…f system address); the current docs match `reactive-lib-omni` v0.1.0, which is what this project uses.
  - Base Sepolia public RPC (sepolia.base.org) timed out once from this VM; publicnode endpoints worked.
  - Deployment itself ran without errors: all four deploy/setup scripts broadcast successfully on the first attempt; both price pushes were reacted to on Lasna on the first poll (≤10 s).

## Deliverability
- README present: yes
- Run/deploy instructions verified in a fresh environment: `forge install && forge test` verified from a clean checkout state locally; **on-chain deploy steps executed for real on 2026-11-29** following the README runbook exactly (DeployOrigin → DeployReactive → DeployVault → setRecipient → SetupDemo → two price pushes), producing the deployed addresses and proof tx hashes now recorded in the README table.

## Reviewer predictions (blind, Rule A — record BEFORE results post)
- Groq gpt-oss-120b predicted score/rank: (parent to collect before results)
- Nemotron 3 Ultra predicted score/rank: (parent to collect before results)
- Official result (when posted):
- Deviations:

## Scored changes log
| Change | Suggested by (model/role) | Before | After | Official or test metric? |
|---|---|---|---|---|
| Initial build (contracts + tests) | Muse (main dev) | — | 11/11 tests pass | test metric |
| Live testnet deployment + full event→callback→liquidation loop | Muse (phase 2) | local simulation only | real loop on-chain: 10 mETH → 24,000 mUSD, ≈12 s end-to-end | on-chain evidence (tx hashes in README) |
