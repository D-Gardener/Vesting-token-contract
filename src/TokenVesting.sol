// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {VestingToken} from "src/VestingToken.sol";

contract TokenVesting is AccessControl {
    uint256 public totalVested;
    bytes32 public constant VESTING_MANAGER_ROLE = keccak256("VESTING_MANAGER_ROLE");
    address admin;
    uint256 public scheduleCounter;
    VestingToken public vestingToken;

    struct VestingSchedule {
        address beneficiary;
        uint256 totalAmount;
        uint256 startTime;
        uint256 cliffDuration;
        uint256 vestingDuration;
        uint256 amountClaimed;
        bool revoked;
    }

    mapping(uint256 => VestingSchedule) public schedules;

    event VestingScheduleCreated(address indexed beneficiary, uint256 scheduleId, uint256 totalAmount);

    error TokenVesting__TotalAmountIsZero();
    error TokenVesting__InvalidVestingDuration();
    error TokenVesting__CliffDurationExceedVestingDuration();
    error TokenVesting__InsufficientContractTokenBalance();
    error TokenVesting__NotVestingManager();
    error TokenVesting__ScheduleRevoked();

    modifier onlyVestingManager() {
        _checkManagerRole(VESTING_MANAGER_ROLE, msg.sender);
        _;
    }

    constructor(address _vestingToken) {
        vestingToken = VestingToken(_vestingToken);
        admin = msg.sender;
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender); // ← give admin the admin role first
        _grantRole(VESTING_MANAGER_ROLE, admin);
        scheduleCounter = 0;
    }

    function _checkManagerRole(bytes32 role, address account) internal view {
        if (!AccessControl.hasRole(role, account)) {
            revert TokenVesting__NotVestingManager();
        }
    }

    function createVestingSchedule(
        address beneficiary,
        uint256 totalAmount,
        uint256 startTime,
        uint64 cliffDuration,
        uint64 vestingDuration
    ) public onlyVestingManager {
        if (totalAmount == 0) {
            revert TokenVesting__TotalAmountIsZero();
        }

        if (vestingDuration == 0) {
            revert TokenVesting__InvalidVestingDuration();
        }

        if (cliffDuration >= vestingDuration) {
            revert TokenVesting__CliffDurationExceedVestingDuration();
        }

        if (vestingToken.balanceOf(address(this)) < totalVested + totalAmount) {
            revert TokenVesting__InsufficientContractTokenBalance();
        }

        VestingSchedule memory schedule = VestingSchedule({
            beneficiary: beneficiary,
            totalAmount: totalAmount,
            startTime: startTime,
            cliffDuration: cliffDuration,
            vestingDuration: vestingDuration,
            amountClaimed: 0,
            revoked: false
        });

        emit VestingScheduleCreated(beneficiary, scheduleCounter, totalAmount);

        schedules[scheduleCounter] = schedule;
        scheduleCounter++;
        totalVested += totalAmount;
    }

    function claim(uint256 scheduleId) public {}
}
