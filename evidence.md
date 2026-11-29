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
- Benchmark or run data (command + numbers): `forge test` suite runs in ~4 ms CPU; full-loop test gas 524,909 (local simulation incl. mocks). On-chain reaction latency to be measured after deployment (feed push → Lasna react tx → Sepolia callback tx timestamps).
- Baseline comparison: n/a (no baseline implementation).

## Safety / boundaries
- Boundary tests run + results: price exactly AT the stop triggers (<= semantics) ✓; second liquidation reverts ✓; callback from non-proxy address reverts `NotAuthorized` ✓; callback with forged sender reverts `CallbackNotAuthorized` ✓; `react()` from non-system caller reverts ✓; unrelated topic0 ignored without reverting (avoids billing for revert spam) ✓; empty-position liquidation reverts (in code, `require(amountIn > 0)`) — covered by design review, not a dedicated test.

## Stability
- Errors / timeouts / failures observed during development and final runs:
  - Agent wallet balance is 0 on Ethereum Sepolia, Base Sepolia and Lasna (verified via RPC 2026-11-29) → **testnet deployment blocked until the wallet is faucet-funded** (all public Sepolia faucets need a browser login/wallet-connect — parent/user step; procedure in submission-kit.md).
  - Docs/library mismatch found and resolved: GitHub `reactive-lib` is the legacy API (0xfffF…f system address); the current docs match `reactive-lib-omni` v0.1.0, which is what this project uses.
  - Base Sepolia public RPC (sepolia.base.org) timed out once from this VM; publicnode endpoints worked.

## Deliverability
- README present: yes
- Run/deploy instructions verified in a fresh environment: partially — `forge install && forge test` verified from a clean checkout state locally; on-chain deploy steps are scripted (script/Deploy*.s.sol) and compile, but not yet executed (funding blocker above).

## Reviewer predictions (blind, Rule A — record BEFORE results post)
- Groq gpt-oss-120b predicted score/rank: (parent to collect before results)
- Nemotron 3 Ultra predicted score/rank: (parent to collect before results)
- Official result (when posted):
- Deviations:

## Scored changes log
| Change | Suggested by (model/role) | Before | After | Official or test metric? |
|---|---|---|---|---|
| Initial build (contracts + tests) | Muse (main dev) | — | 11/11 tests pass | test metric |
