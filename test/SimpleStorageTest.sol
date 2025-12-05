// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/SimpleStorage.sol";

/**
 * @title SimpleStorageTest
 * @dev Foundry test suite for the SimpleStorage contract
 */
contract SimpleStorageTest is Test {
    SimpleStorage public simpleStorage;
    
    address public user1;
    address public user2;
    
    uint256 constant INITIAL_VALUE = 42;
    uint256 constant NEW_VALUE = 100;
    
    event ValueUpdated(uint256 newValue, address indexed updater);
    
    function setUp() public {
        user1 = address(0x1);
        user2 = address(0x2);
        
        simpleStorage = new SimpleStorage(INITIAL_VALUE);
    }
    
    /**
     * @dev Test that the constructor sets the initial value correctly
     */
    function test_ConstructorSetsInitialValue() public {
        assertEq(simpleStorage.getValue(), INITIAL_VALUE);
    }
    
    /**
     * @dev Test that the constructor emits ValueUpdated event
     */
    function test_ConstructorEmitsEvent() public {
        vm.expectEmit(true, true, true, true);
        emit ValueUpdated(INITIAL_VALUE, address(this));
        
        new SimpleStorage(INITIAL_VALUE);
    }
    
    /**
     * @dev Test that setValue updates the stored value
     */
    function test_SetValueUpdatesStoredValue() public {
        simpleStorage.setValue(NEW_VALUE);
        assertEq(simpleStorage.getValue(), NEW_VALUE);
    }
    
    /**
     * @dev Test that setValue emits the ValueUpdated event
     */
    function test_SetValueEmitsEvent() public {
        vm.expectEmit(true, true, true, true);
        emit ValueUpdated(NEW_VALUE, address(this));
        
        simpleStorage.setValue(NEW_VALUE);
    }
    
    /**
     * @dev Test that setValue emits event with correct updater address
     */
    function test_SetValueEmitsEventWithCorrectUpdater() public {
        vm.prank(user1);
        vm.expectEmit(true, true, true, true);
        emit ValueUpdated(NEW_VALUE, user1);
        
        simpleStorage.setValue(NEW_VALUE);
    }
    
    /**
     * @dev Test that any user can set the value
     */
    function test_AnyUserCanSetValue() public {
        vm.prank(user1);
        simpleStorage.setValue(200);
        assertEq(simpleStorage.getValue(), 200);
        
        vm.prank(user2);
        simpleStorage.setValue(300);
        assertEq(simpleStorage.getValue(), 300);
    }
    
    /**
     * @dev Test that getValue returns correct value after multiple updates
     */
    function test_GetValueAfterMultipleUpdates() public {
        simpleStorage.setValue(100);
        assertEq(simpleStorage.getValue(), 100);
        
        simpleStorage.setValue(200);
        assertEq(simpleStorage.getValue(), 200);
        
        simpleStorage.setValue(300);
        assertEq(simpleStorage.getValue(), 300);
    }
    
    /**
     * @dev Test that setValue works with zero value
     */
    function test_SetValueWithZero() public {
        simpleStorage.setValue(0);
        assertEq(simpleStorage.getValue(), 0);
    }
    
    /**
     * @dev Test that setValue works with maximum uint256 value
     */
    function test_SetValueWithMaxUint256() public {
        uint256 maxValue = type(uint256).max;
        simpleStorage.setValue(maxValue);
        assertEq(simpleStorage.getValue(), maxValue);
    }
    
    /**
     * @dev Fuzz test for setValue with random values
     */
    function testFuzz_SetValue(uint256 randomValue) public {
        simpleStorage.setValue(randomValue);
        assertEq(simpleStorage.getValue(), randomValue);
    }
    
    /**
     * @dev Fuzz test for constructor with random initial values
     */
    function testFuzz_Constructor(uint256 randomInitialValue) public {
        SimpleStorage newStorage = new SimpleStorage(randomInitialValue);
        assertEq(newStorage.getValue(), randomInitialValue);
    }
    
    /**
     * @dev Test getValue is a view function (gas check)
     */
    function test_GetValueIsViewFunction() public view {
        // This should not modify state and should be callable as view
        simpleStorage.getValue();
    }
}