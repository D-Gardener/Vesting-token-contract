// SPDX-License-Identifier: SEE LICENSE IN LICENSE
pragma solidity 0.8.33;

abstract contract Constant {
    constructor() {}

    string public constant TOKEN_NAME = "Graey Token";
    string public constant TOKEN_SYMBOL = "GYT";
    uint256 public constant TOTAL_SUPPLY = 1000000 ether;
}
