# Exercise 2 — Token Vesting Contract (ERC20 track)

**Tags:** `ERC20` · `Vesting` · `Intermediate`

Build a vesting contract that locks ERC20 tokens for beneficiaries and releases them on a schedule. An admin deposits tokens and creates vesting schedules; beneficiaries claim their unlocked tokens over time.

---

## Core Requirements

### The Setup

Deploy a simple `VestingToken` ERC20 (name, symbol, initial supply minted to deployer) alongside a separate `TokenVesting` contract. The vesting contract holds tokens in escrow — it is not the token itself.

Use OpenZeppelin `AccessControl`. Only an address with `VESTING_MANAGER_ROLE` may call `createVestingSchedule(...)`.

---

### `createVestingSchedule(address beneficiary, uint256 totalAmount, uint64 startTime, uint64 cliffDuration, uint64 vestingDuration)`

Each schedule stores:

| Field | Description |
|---|---|
| `beneficiary` | Who receives the tokens |
| `totalAmount` | Total tokens locked for this schedule |
| `startTime` | Unix timestamp vesting begins |
| `cliffDuration` | Seconds before any tokens unlock |
| `vestingDuration` | Total seconds over which tokens fully vest (must be > cliffDuration) |
| `amountClaimed` | How much has been withdrawn so far |
| `revoked` | Boolean, defaults to false |

**Revert if:**
- `totalAmount == 0`
- `vestingDuration == 0`
- `cliffDuration >= vestingDuration`
- The contract's token balance is insufficient to cover all active schedules including this new one

**Emit:** `VestingScheduleCreated(address indexed beneficiary, uint256 scheduleId, uint256 totalAmount)`

---

### `claim(uint256 scheduleId)`

Callable by anyone but tokens always go to the schedule's beneficiary. Computes the claimable amount as:

```
if block.timestamp < startTime + cliffDuration  →  0
if block.timestamp >= startTime + vestingDuration  →  totalAmount - amountClaimed
else  →  (totalAmount * elapsed / vestingDuration) - amountClaimed
         where elapsed = block.timestamp - startTime
```

Revert if the schedule is revoked or the claimable amount is 0. Transfer the claimable tokens and update `amountClaimed`.

**Emit:** `TokensClaimed(address indexed beneficiary, uint256 scheduleId, uint256 amount)`

---

### `revokeSchedule(uint256 scheduleId)`

Callable only by `VESTING_MANAGER_ROLE`. Marks the schedule as revoked. Any already-vested but unclaimed tokens up to the current timestamp must still be paid out to the beneficiary first — compute and transfer the vested amount, then return the remaining locked tokens to the manager. Revert if already revoked.

**Emit:** `ScheduleRevoked(uint256 indexed scheduleId, uint256 unvestedReturned)`

---

### View Functions

**`getVestedAmount(uint256 scheduleId)`**
Returns total vested so far using the same formula as above, before subtracting claimed.

**`getClaimableAmount(uint256 scheduleId)`**
Returns `vestedAmount - amountClaimed`.

**`getSchedulesByBeneficiary(address beneficiary)`**
Returns all schedule IDs for a given address.

---

## Foundry Tests to Write

- Deploying with correct roles set
- `createVestingSchedule` succeeds with manager role
- `createVestingSchedule` reverts without manager role
- `createVestingSchedule` reverts on invalid params (`totalAmount == 0`, `cliffDuration >= vestingDuration`)
- `claim` returns 0 before cliff
- `claim` returns partial amount mid-vesting (use `vm.warp`)
- `claim` returns full amount after vesting duration
- `claim` reverts on a revoked schedule (after vested portion is paid)
- `revokeSchedule` pays beneficiary their vested portion and returns remainder
- `revokeSchedule` reverts if called twice
- `revokeSchedule` reverts without manager role
- A beneficiary with multiple schedules can claim each independently

---

## Stretch Goals

### Multi-token Support
Generalise the contract to hold any ERC20. `createVestingSchedule` takes an additional `address token` param. Schedules are token-specific. The contract must track locked balances per token to validate new schedules don't over-commit.

### Pausable Claims
Add `PAUSER_ROLE`. When paused, `claim` reverts. Vesting time continues to accrue — pausing only blocks withdrawals, not the clock. Test that tokens accrued during a pause are claimable after unpause.

### On-chain Schedule Summary
Add a `getScheduleSummary(uint256 scheduleId)` view that returns a human-readable struct:

- `beneficiary`
- `total`
- `claimed`
- Claimable right now
- Vesting completion percentage (as basis points, 0–10000)
- Whether it's revoked

---

## Key Concepts This Exercises

- Linear vesting math and time manipulation in tests with `vm.warp`
- Role-based access on a non-token contract
- Tracking contract-held token balances vs. committed amounts to prevent over-allocation
- State transitions (active → revoked) with partial payout logic
- Writing a clean, reusable escrow pattern you'll see in real protocols
