// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


contract SimpleStorage {
    // State variables 
    uint256 private storedValue;

    // Events 
    event ValueUpdated(uint256 newValue, address indexed updater);

    constructor(uint256 initialValue) {
        storedValue = initialValue;
        emit ValueUpdated(initialValue, msg.sender);
    }

    function setValue(uint256 newValue) external {
        storedValue = newValue;
        emit ValueUpdated(newValue, msg.sender);
    }

    function getValue() external view returns (uint256) {
        return storedValue;
    }


}