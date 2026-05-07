Build an ERC20 token with a vesting vault. The owner can create vesting schedules for beneficiaries. Tokens unlock linearly over time and beneficiaries claim them manually.

Core requirements
1.
Create a standard ERC20 token with a fixed total supply minted entirely to the deployer on construction. Name and symbol are constructor arguments.
2.
The deployer can call createVestingSchedule(address beneficiary, uint256 amount, uint256 startTime, uint256 duration). This transfers amount tokens from the deployer into the contract to be held in escrow.
3.
Each address may only have one active vesting schedule at a time. Revert if one already exists.
4.
Implement a vestedAmount(address beneficiary) view function that returns how many tokens have unlocked so far based on linear vesting between startTime and startTime + duration.
5.
Implement claim(): transfers all currently vested but unclaimed tokens to the caller. Track released per schedule so double-claiming is impossible.
6.
After all tokens in a schedule are claimed, the schedule must be deleted so the beneficiary can receive a new one in future.
7.
Write Foundry tests covering: schedule creation, vestedAmount at t=0, t=50%, and t=100% (use vm.warp), claim transfers correct amount, double-claim gives zero, and duplicate schedule reverts.
Stretch goals
Add a revoke(address beneficiary) function (owner only) that cancels a vesting schedule, releases already-vested tokens to the beneficiary, and returns unvested tokens to the owner.
Add a cliff: tokens vest linearly but nothing can be claimed until a cliffDuration has passed since startTime.
Allow multiple schedules per beneficiary by keying the mapping on (address, uint256 scheduleId) instead of just address.
