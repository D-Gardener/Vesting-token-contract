// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import { AccessControl } from "@openzeppelin/contracts/access/AccessControl.sol";
import { VestingToken } from "src/VestingToken.sol";

contract TokenVesting is AccessControl {
    uint256 public totalVested;
    bytes32 public constant VESTING_MANAGER_ROLE = keccak256("VESTING_MANAGER_ROLE");
    address admin;
    uint256 public scheduleCounter;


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

    error VestingToken__TotalAmountIsZero();
    error VestingToken__InvalidVestingDuration();
    error VestingToken__CliffDurationExceedVestingDuration();
    error VestingToken__InsufficientContractTokenBalance();
    error VestingToken__NotVestingManager();
    error VestingToken__ScheduleRevoked();

    modifier onlyVestingManager() {
        if (!AccessControl.hasRole(VESTING_MANAGER_ROLE, msg.sender)) {
            revert VestingToken__NotVestingManager();
        }
        _;
    }

    constructor() {
        admin = msg.sender;
        AccessControl.grantRole(VESTING_MANAGER_ROLE, admin);
        scheduleCounter = 0;
    }

    function createVestingSchedule(address beneficiary, uint256 totalAmount, uint256 startTime, uint64 cliffDuration, uint64 vestingDuration) public onlyVestingManager payable {
        if (totalAmount == 0) {
            revert VestingToken__TotalAmountIsZero();
        }

        if (vestingDuration == 0) {
            revert VestingToken__InvalidVestingDuration();
        }

        if (cliffDuration >= vestingDuration) {
            revert VestingToken__CliffDurationExceedVestingDuration();
        }

        if (address(this).balance < totalVested) {
            revert VestingToken__InsufficientContractTokenBalance();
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

        schedules[scheduleCounter] = schedule;
        scheduleCounter++;
        totalVested += totalAmount;

        emit VestingScheduleCreated(beneficiary, scheduleCounter, totalAmount);
    }

    function claim(uint256 scheduleId) public {}
}