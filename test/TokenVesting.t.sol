// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {Test, console} from "lib/forge-std/src/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "src/constants/Constants.sol";
import {TokenVesting} from "src/TokenVesting.sol";

contract MockERC20 is ERC20 {
    constructor(
        string memory _name,
        string memory _symbol,
        uint256 totalSupply
    ) ERC20(_name, _symbol) {
        _mint(msg.sender, totalSupply);
    }
}

contract TokenVestingTest is Test, Constant {
    MockERC20 token;
    TokenVesting tokenVesting;
    address vestingManager = makeAddr("vestingManager");
    address beneficiary = makeAddr("beneficiary");

    uint256 constant TOTAL_AMOUNT = 1000 ether;
    uint256 constant START_TIME = 1000;
    uint64 constant CLIFF_DURATION = 30 days;
    uint64 constant VESTING_DURATION = 365 days;


    event VestingScheduleCreated(address indexed beneficiary, uint256 scheduleId, uint256 totalAmount);

    function setUp() external {
        token = new MockERC20(TOKEN_NAME, TOKEN_SYMBOL, TOTAL_SUPPLY);

        tokenVesting = new TokenVesting(address(token));

        bytes32 VESTING_MANAGER_ROLE = tokenVesting.VESTING_MANAGER_ROLE();
        tokenVesting.grantRole(VESTING_MANAGER_ROLE, vestingManager);

        token.transfer(address(tokenVesting), 10_000 ether);
    }

    function test_RevertIf_CallerIsNotVestingManager() public {
        address unauthorized = makeAddr("unauthorized");

        vm.prank(unauthorized);
        vm.expectRevert(TokenVesting.TokenVesting__NotVestingManager.selector); // onlyVestingManager revert
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );
    }

    function test_RevertIf_TotalAmountIsZero() public {
        vm.prank(vestingManager);
        vm.expectRevert(TokenVesting.TokenVesting__TotalAmountIsZero.selector);
        tokenVesting.createVestingSchedule(
            beneficiary,
            0,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );
    }

    function test_RevertIf_VestingDurationIsZero() public {
        vm.prank(vestingManager);
        vm.expectRevert(
            TokenVesting.TokenVesting__InvalidVestingDuration.selector
        );
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            CLIFF_DURATION,
            0
        );
    }

    function test_RevertIf_CliffDurationEqualsVestingDuration() public {
        vm.prank(vestingManager);
        vm.expectRevert(
            TokenVesting
                .TokenVesting__CliffDurationExceedVestingDuration
                .selector
        );
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            VESTING_DURATION, // cliff == vesting
            VESTING_DURATION
        );
    }

    function test_RevertIf_CliffDurationExceedsVestingDuration() public {
        uint64 excessiveCliff = VESTING_DURATION + 1;

        vm.prank(vestingManager);
        vm.expectRevert(
            TokenVesting
                .TokenVesting__CliffDurationExceedVestingDuration
                .selector
        );
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            excessiveCliff,
            VESTING_DURATION
        );
    }

    function test_RevertIf_InsufficientContractBalance() public {
        // Use ERC20 balance, not ETH balance
        uint256 contractBalance = token.balanceOf(address(tokenVesting));
        uint256 excessiveAmount = contractBalance + 1 ether;

        vm.prank(vestingManager);
        vm.expectRevert(
            TokenVesting.TokenVesting__InsufficientContractTokenBalance.selector
        );
        tokenVesting.createVestingSchedule(
            beneficiary,
            excessiveAmount,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );
    }

    // ================================================================
    // SUCCESS TESTS
    // ================================================================

    function test_ScheduleStoredCorrectly() public {
        vm.prank(vestingManager);
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );

        (
            address scheduleBeneficiary,
            uint256 totalAmount,
            uint256 startTime,
            uint256 cliffDuration,
            uint256 vestingDuration,
            uint256 amountClaimed,
            bool revoked
        ) = tokenVesting.schedules(0);

        assertEq(scheduleBeneficiary, beneficiary);
        assertEq(totalAmount, TOTAL_AMOUNT);
        assertEq(startTime, START_TIME);
        assertEq(cliffDuration, CLIFF_DURATION);
        assertEq(vestingDuration, VESTING_DURATION);
        assertEq(amountClaimed, 0);
        assertEq(revoked, false);
    }

    function test_ScheduleCounterIncrementsAfterCreation() public {
        assertEq(tokenVesting.scheduleCounter(), 0);

        vm.prank(vestingManager);
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );

        assertEq(tokenVesting.scheduleCounter(), 1);
    }

    function test_TotalVestedUpdatesCorrectly() public {
        assertEq(tokenVesting.totalVested(), 0);

        vm.prank(vestingManager);
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );

        assertEq(tokenVesting.totalVested(), TOTAL_AMOUNT);
    }

    function test_EventEmittedOnScheduleCreation() public {
        vm.expectEmit(true, false, false, true);
        emit VestingScheduleCreated(beneficiary, 0, TOTAL_AMOUNT);

        vm.prank(vestingManager);
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );
    }

    function test_MultipleSchedulesCreatedSuccessfully() public {
        address beneficiary2 = makeAddr("beneficiary2");
        uint256 amount2 = 500 ether;

        vm.startPrank(vestingManager);

        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );

        tokenVesting.createVestingSchedule(
            beneficiary2,
            amount2,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );

        console.log(tokenVesting.totalVested());

        vm.stopPrank();

        assertEq(tokenVesting.scheduleCounter(), 2);
        assertEq(tokenVesting.totalVested(), TOTAL_AMOUNT + amount2);

        (address beneficiary1Addr, , , , , , ) = tokenVesting.schedules(0);
        (
            address beneficiary2Addr,
            uint256 amount2Value,
            ,
            ,
            ,
            ,

        ) = tokenVesting.schedules(1);

        assertEq(beneficiary1Addr, beneficiary);
        assertEq(beneficiary2Addr, beneficiary2);
        assertEq(amount2Value, amount2);
    }

    function test_ZeroCliffDurationIsAllowed() public {
        vm.prank(vestingManager);
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            0, // zero cliff
            VESTING_DURATION
        );

        (, , , uint256 cliffDurationValue, , , ) = tokenVesting.schedules(0);
        assertEq(cliffDurationValue, 0);
    }

    function test_ScheduleCounterUsedAsKeyBeforeIncrement() public {
        // First schedule should be stored at index 0
        vm.prank(vestingManager);
        tokenVesting.createVestingSchedule(
            beneficiary,
            TOTAL_AMOUNT,
            START_TIME,
            CLIFF_DURATION,
            VESTING_DURATION
        );

        tokenVesting.schedules(0);
        (, uint256 totalAmountValue, , , , , ) = tokenVesting.schedules(0);
        assertEq(totalAmountValue, TOTAL_AMOUNT);
    }

    // ================================================================
    // FUZZ TESTS
    // ================================================================

    function testFuzz_CreateVestingSchedule(
        uint256 totalAmount,
        uint64 cliffDuration,
        uint64 vestingDuration
    ) public {
        // Bound against ERC20 balance, not ETH balance
        totalAmount = bound(
            totalAmount,
            1,
            token.balanceOf(address(tokenVesting))
        );
        vestingDuration = uint64(bound(vestingDuration, 1, type(uint64).max));
        cliffDuration = uint64(bound(cliffDuration, 0, vestingDuration - 1));

        vm.prank(vestingManager);
        tokenVesting.createVestingSchedule(
            beneficiary,
            totalAmount,
            START_TIME,
            cliffDuration,
            vestingDuration
        );

        (
            ,
            uint256 storedAmount,
            ,
            uint256 storedCliff,
            uint256 storedVesting,
            ,

        ) = tokenVesting.schedules(0);
        assertEq(storedAmount, totalAmount);
        assertEq(storedCliff, cliffDuration);
        assertEq(storedVesting, vestingDuration);
        assertEq(tokenVesting.totalVested(), totalAmount);
    }
}
