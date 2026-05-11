// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {Script} from "lib/forge-std/src/Script.sol";
import {VestingToken} from "src/VestingToken.sol";
import "src/constants/Constants.sol";

contract DeployToken is Script, Constant {
    VestingToken token;

    function run() external returns (VestingToken) {
        vm.startBroadcast();
        token = new VestingToken(TOKEN_NAME, TOKEN_SYMBOL, TOTAL_SUPPLY);
        vm.stopBroadcast();

        return token;
    }
}
