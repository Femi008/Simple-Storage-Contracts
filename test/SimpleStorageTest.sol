// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/SimpleStorage.sol";

/**
 * @title SimpleStorageTest
 * @dev Comprehensive Foundry test suite for SimpleStorage contract
 */
contract SimpleStorageTest is Test {
    SimpleStorage public simpleStorage;
    
    address public user1;
    address public user2;
    
    uint256 constant INITIAL_VALUE = 10;
    
    event ValueUpdated(uint256 newValue, address indexed updater);
    event FibonacciInitialized(uint256 first, uint256 second);
    event FibonacciAdvanced(uint256 previous, uint256 current, uint256 next);
    
    // Custom errors
    error ValueNotGreaterThanPrevious(uint256 provided, uint256 current);
    error ValueNotMultipleOfPrevious(uint256 provided, uint256 current);
    error ValueNotOdd(uint256 provided);
    error ValueNotPrime(uint256 provided);
    error ParityNotAlternating(uint256 provided, uint256 current);
    error InputNotPrime(uint256 provided);
    error FibonacciNotInitialized();
    
    function setUp() public {
        user1 = address(0x1);
        user2 = address(0x2);
        simpleStorage = new SimpleStorage(INITIAL_VALUE);
    }
    
    // ========================================
    // CONSTRUCTOR TESTS
    // ========================================
    
    function test_ConstructorSetsInitialValue() public {
        assertEq(simpleStorage.getValue(), INITIAL_VALUE);
    }
    
    function test_ConstructorEmitsEvent() public {
        vm.expectEmit(true, true, true, true);
        emit ValueUpdated(INITIAL_VALUE, address(this));
        new SimpleStorage(INITIAL_VALUE);
    }
    
    // ========================================
    // GREATER THAN TESTS
    // ========================================
    
    function test_SetValueGreaterThan_Success() public {
        simpleStorage.setValueGreaterThan(20);
        assertEq(simpleStorage.getValue(), 20);
    }
    
    function test_SetValueGreaterThan_EmitsEvent() public {
        vm.expectEmit(true, true, true, true);
        emit ValueUpdated(20, address(this));
        simpleStorage.setValueGreaterThan(20);
    }
    
    function test_SetValueGreaterThan_RevertsWhenEqual() public {
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotGreaterThanPrevious.selector, INITIAL_VALUE, INITIAL_VALUE)
        );
        simpleStorage.setValueGreaterThan(INITIAL_VALUE);
    }
    
    function test_SetValueGreaterThan_RevertsWhenLess() public {
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotGreaterThanPrevious.selector, 5, INITIAL_VALUE)
        );
        simpleStorage.setValueGreaterThan(5);
    }
    
    function test_SetValueGreaterThan_MultipleUpdates() public {
        simpleStorage.setValueGreaterThan(20);
        simpleStorage.setValueGreaterThan(30);
        simpleStorage.setValueGreaterThan(100);
        assertEq(simpleStorage.getValue(), 100);
    }
    
    // ========================================
    // MULTIPLE OF PREVIOUS TESTS
    // ========================================
    
    function test_SetValueMultiple_Success() public {
        simpleStorage.setValueMultiple(20);
        assertEq(simpleStorage.getValue(), 20);
    }
    
    function test_SetValueMultiple_SuccessWithLargeMultiple() public {
        simpleStorage.setValueMultiple(100);
        assertEq(simpleStorage.getValue(), 100);
    }
    
    function test_SetValueMultiple_RevertsWhenNotMultiple() public {
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotMultipleOfPrevious.selector, 15, INITIAL_VALUE)
        );
        simpleStorage.setValueMultiple(15);
    }
    
    function test_SetValueMultiple_RevertsWhenCurrentIsZero() public {
        SimpleStorage zeroStorage = new SimpleStorage(0);
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotMultipleOfPrevious.selector, 10, 0)
        );
        zeroStorage.setValueMultiple(10);
    }
    
    function test_SetValueMultiple_ChainedMultiples() public {
        simpleStorage.setValueMultiple(20);
        simpleStorage.setValueMultiple(40);
        simpleStorage.setValueMultiple(120);
        assertEq(simpleStorage.getValue(), 120);
    }
    
    // ========================================
    // ODD NUMBER TESTS
    // ========================================
    
    function test_SetValueOdd_Success() public {
        simpleStorage.setValueOdd(13);
        assertEq(simpleStorage.getValue(), 13);
    }
    
    function test_SetValueOdd_SuccessWithOne() public {
        simpleStorage.setValueOdd(1);
        assertEq(simpleStorage.getValue(), 1);
    }
    
    function test_SetValueOdd_RevertsWhenEven() public {
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotOdd.selector, 12)
        );
        simpleStorage.setValueOdd(12);
    }
    
    function test_SetValueOdd_RevertsWithZero() public {
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotOdd.selector, 0)
        );
        simpleStorage.setValueOdd(0);
    }
    
    function test_SetValueOdd_MultipleOddNumbers() public {
        simpleStorage.setValueOdd(7);
        simpleStorage.setValueOdd(15);
        simpleStorage.setValueOdd(99);
        assertEq(simpleStorage.getValue(), 99);
    }
    
    // ========================================
    // PRIME NUMBER TESTS
    // ========================================
    
    function test_SetValuePrime_SmallPrimes() public {
        simpleStorage.setValuePrime(2);
        assertEq(simpleStorage.getValue(), 2);
        
        simpleStorage.setValuePrime(3);
        assertEq(simpleStorage.getValue(), 3);
        
        simpleStorage.setValuePrime(5);
        assertEq(simpleStorage.getValue(), 5);
        
        simpleStorage.setValuePrime(7);
        assertEq(simpleStorage.getValue(), 7);
    }
    
    function test_SetValuePrime_LargePrimes() public {
        simpleStorage.setValuePrime(97);
        assertEq(simpleStorage.getValue(), 97);
        
        simpleStorage.setValuePrime(103);
        assertEq(simpleStorage.getValue(), 103);
    }
    
    function test_SetValuePrime_RevertsWithComposite() public {
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotPrime.selector, 4)
        );
        simpleStorage.setValuePrime(4);
        
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotPrime.selector, 9)
        );
        simpleStorage.setValuePrime(9);
    }
    
    function test_SetValuePrime_RevertsWithOne() public {
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotPrime.selector, 1)
        );
        simpleStorage.setValuePrime(1);
    }
    
    function test_SetValuePrime_RevertsWithZero() public {
        vm.expectRevert(
            abi.encodeWithSelector(ValueNotPrime.selector, 0)
        );
        simpleStorage.setValuePrime(0);
    }
    
    // ========================================
    // FIBONACCI TESTS
    // ========================================
    
    function test_InitializeFibonacci_Classic() public {
        SimpleStorage fibStorage = new SimpleStorage(0);
        
        vm.expectEmit(true, true, true, true);
        emit FibonacciInitialized(1, 1);
        fibStorage.initializeFibonacci(1, 1);
        
        (uint256 prev, uint256 curr) = fibStorage.getFibonacciState();
        assertEq(prev, 1);
        assertEq(curr, 1);
        assertEq(fibStorage.getValue(), 1);
    }
    
    function test_InitializeFibonacci_FromZero() public {
        SimpleStorage fibStorage = new SimpleStorage(0);
        fibStorage.initializeFibonacci(0, 1);
        
        (uint256 prev, uint256 curr) = fibStorage.getFibonacciState();
        assertEq(prev, 0);
        assertEq(curr, 1);
        assertEq(fibStorage.getValue(), 1);
    }
    
    function test_SetValueFibonacci_ClassicSequence() public {
        SimpleStorage fibStorage = new SimpleStorage(0);
        fibStorage.initializeFibonacci(1, 1);
        
        // 1 + 1 = 2
        fibStorage.setValueFibonacci();
        assertEq(fibStorage.getValue(), 2);
        
        // 1 + 2 = 3
        fibStorage.setValueFibonacci();
        assertEq(fibStorage.getValue(), 3);
        
        // 2 + 3 = 5
        fibStorage.setValueFibonacci();
        assertEq(fibStorage.getValue(), 5);
        
        // 3 + 5 = 8
        fibStorage.setValueFibonacci();
        assertEq(fibStorage.getValue(), 8);
        
        // 5 + 8 = 13
        fibStorage.setValueFibonacci();
        assertEq(fibStorage.getValue(), 13);
    }
    
    function test_SetValueFibonacci_First20Numbers() public {
        SimpleStorage fibStorage = new SimpleStorage(0);
        fibStorage.initializeFibonacci(0, 1);
        
        uint256[20] memory expected = [
            uint256(1), 2, 3, 5, 8, 13, 21, 34, 55, 89,
            144, 233, 377, 610, 987, 1597, 2584, 4181, 6765, 10946
        ];
        
        for (uint256 i = 0; i < expected.length; i++) {
            fibStorage.setValueFibonacci();
            assertEq(fibStorage.getValue(), expected[i]);
        }
    }
    
    function test_SetValueFibonacci_RevertsWhenNotInitialized() public {
        SimpleStorage fibStorage = new SimpleStorage(10);
        
        vm.expectRevert(FibonacciNotInitialized.selector);
        fibStorage.setValueFibonacci();
    }
    
    function test_SetValueFibonacci_EmitsCorrectEvents() public {
        SimpleStorage fibStorage = new SimpleStorage(0);
        fibStorage.initializeFibonacci(1, 1);
        
        vm.expectEmit(true, true, true, true);
        emit FibonacciAdvanced(1, 2, 2);
        fibStorage.setValueFibonacci();
    }
    
    function test_SetValueFibonacci_StateUpdates() public {
        SimpleStorage fibStorage = new SimpleStorage(0);
        fibStorage.initializeFibonacci(3, 5);
        
        fibStorage.setValueFibonacci(); // 8
        (uint256 prev, uint256 curr) = fibStorage.getFibonacciState();
        assertEq(prev, 5);
        assertEq(curr, 8);
        
        fibStorage.setValueFibonacci(); // 13
        (prev, curr) = fibStorage.getFibonacciState();
        assertEq(prev, 8);
        assertEq(curr, 13);
    }
    
    function test_SetValueFibonacci_CanReinitialize() public {
        SimpleStorage fibStorage = new SimpleStorage(0);
        
        fibStorage.initializeFibonacci(1, 1);
        fibStorage.setValueFibonacci();
        fibStorage.setValueFibonacci();
        assertEq(fibStorage.getValue(), 3);
        
        fibStorage.initializeFibonacci(10, 20);
        assertEq(fibStorage.getValue(), 20);
        
        fibStorage.setValueFibonacci();
        assertEq(fibStorage.getValue(), 30);
    }
    
    // ========================================
    // ALTERNATE PARITY TESTS
    // ========================================
    
    function test_SetValueAlternateParity_EvenToOdd() public {
        simpleStorage.setValueAlternateParity(13);
        assertEq(simpleStorage.getValue(), 13);
    }
    
    function test_SetValueAlternateParity_OddToEven() public {
        SimpleStorage oddStorage = new SimpleStorage(7);
        oddStorage.setValueAlternateParity(10);
        assertEq(oddStorage.getValue(), 10);
    }
    
    function test_SetValueAlternateParity_RevertsEvenToEven() public {
        vm.expectRevert(
            abi.encodeWithSelector(ParityNotAlternating.selector, 20, INITIAL_VALUE)
        );
        simpleStorage.setValueAlternateParity(20);
    }
    
    function test_SetValueAlternateParity_RevertsOddToOdd() public {
        SimpleStorage oddStorage = new SimpleStorage(7);
        vm.expectRevert(
            abi.encodeWithSelector(ParityNotAlternating.selector, 9, 7)
        );
        oddStorage.setValueAlternateParity(9);
    }
    
    function test_SetValueAlternateParity_LongSequence() public {
        SimpleStorage storage2 = new SimpleStorage(2);
        
        storage2.setValueAlternateParity(5);
        storage2.setValueAlternateParity(8);
        storage2.setValueAlternateParity(11);
        storage2.setValueAlternateParity(14);
        storage2.setValueAlternateParity(17);
        
        assertEq(storage2.getValue(), 17);
    }
    
    function test_SetValueAlternateParity_WithZero() public {
        SimpleStorage oddStorage = new SimpleStorage(5);
        oddStorage.setValueAlternateParity(0);
        assertEq(oddStorage.getValue(), 0);
    }
    
    // ========================================
    // PRIME PERMUTATION TESTS
    // ========================================
    
    function test_GetPrimePermutations_SingleDigit() public {
        uint256[] memory perms = simpleStorage.getPrimePermutations(2);
        assertEq(perms.length, 1);
        assertEq(perms[0], 2);
        
        perms = simpleStorage.getPrimePermutations(7);
        assertEq(perms.length, 1);
        assertEq(perms[0], 7);
    }
    
    function test_GetPrimePermutations_TwoDigits() public {
        uint256[] memory perms = simpleStorage.getPrimePermutations(13);
        assertEq(perms.length, 2);
        
        bool found13 = false;
        bool found31 = false;
        for (uint256 i = 0; i < perms.length; i++) {
            if (perms[i] == 13) found13 = true;
            if (perms[i] == 31) found31 = true;
        }
        assertTrue(found13);
        assertTrue(found31);
    }
    
    function test_GetPrimePermutations_TwoDigitsWithDuplicates() public {
        uint256[] memory perms = simpleStorage.getPrimePermutations(11);
        assertEq(perms.length, 1);
        assertEq(perms[0], 11);
    }
    
    function test_GetPrimePermutations_ThreeDigits() public {
        uint256[] memory perms = simpleStorage.getPrimePermutations(137);
        assertEq(perms.length, 6);
        
        bool[6] memory found;
        uint256[6] memory expected = [uint256(137), 173, 317, 371, 713, 731];
        
        for (uint256 i = 0; i < perms.length; i++) {
            for (uint256 j = 0; j < expected.length; j++) {
                if (perms[i] == expected[j]) {
                    found[j] = true;
                }
            }
        }
        
        for (uint256 i = 0; i < found.length; i++) {
            assertTrue(found[i]);
        }
    }
    
    function test_GetPrimePermutations_ThreeDigitsWithDuplicates() public {
        uint256[] memory perms = simpleStorage.getPrimePermutations(113);
        assertEq(perms.length, 3);
        
        bool found113 = false;
        bool found131 = false;
        bool found311 = false;
        
        for (uint256 i = 0; i < perms.length; i++) {
            if (perms[i] == 113) found113 = true;
            if (perms[i] == 131) found131 = true;
            if (perms[i] == 311) found311 = true;
        }
        
        assertTrue(found113);
        assertTrue(found131);
        assertTrue(found311);
    }
    
    function test_GetPrimePermutations_RevertsWithNonPrime() public {
        vm.expectRevert(abi.encodeWithSelector(InputNotPrime.selector, 4));
        simpleStorage.getPrimePermutations(4);
        
        vm.expectRevert(abi.encodeWithSelector(InputNotPrime.selector, 10));
        simpleStorage.getPrimePermutations(10);
        
        vm.expectRevert(abi.encodeWithSelector(InputNotPrime.selector, 100));
        simpleStorage.getPrimePermutations(100);
    }
    
    function test_GetPrimePermutations_RevertsWithOne() public {
        vm.expectRevert(abi.encodeWithSelector(InputNotPrime.selector, 1));
        simpleStorage.getPrimePermutations(1);
    }
    
    function test_GetPrimePermutations_RevertsWithZero() public {
        vm.expectRevert(abi.encodeWithSelector(InputNotPrime.selector, 0));
        simpleStorage.getPrimePermutations(0);
    }
    
    function test_GetPrimePermutations_NoDuplicatesInResult() public {
        uint256[] memory perms = simpleStorage.getPrimePermutations(11);
        
        for (uint256 i = 0; i < perms.length; i++) {
            for (uint256 j = i + 1; j < perms.length; j++) {
                assertTrue(perms[i] != perms[j]);
            }
        }
    }
    
    function test_GetPrimePermutations_LargePrime() public {
        uint256[] memory perms = simpleStorage.getPrimePermutations(97);
        assertEq(perms.length, 2);
        
        bool found97 = false;
        bool found79 = false;
        
        for (uint256 i = 0; i < perms.length; i++) {
            if (perms[i] == 97) found97 = true;
            if (perms[i] == 79) found79 = true;
        }
        
        assertTrue(found97);
        assertTrue(found79);
    }
    
    // ========================================
    // INTEGRATION TESTS
    // ========================================
    
    function test_MultipleUsersCanInteract() public {
        vm.prank(user1);
        simpleStorage.setValueGreaterThan(20);
        
        vm.prank(user2);
        simpleStorage.setValueOdd(25);
        
        assertEq(simpleStorage.getValue(), 25);
    }
    
    function test_GetValueIsViewFunction() public view {
        simpleStorage.getValue();
    }
    
    function test_CombinedConstraints() public {
        SimpleStorage storage2 = new SimpleStorage(3);
        
        // 3 is odd and prime
        storage2.setValuePrime(7);  // 7 is prime
        storage2.setValueOdd(9);    // 9 is odd
        storage2.setValueGreaterThan(15);  // 15 > 9
        
        assertEq(storage2.getValue(), 15);
    }
    
    // ========================================
    // FUZZ TESTS
    // ========================================
    
    function testFuzz_SetValueGreaterThan(uint256 randomValue) public {
        vm.assume(randomValue > INITIAL_VALUE);
        vm.assume(randomValue < type(uint256).max);
        
        simpleStorage.setValueGreaterThan(randomValue);
        assertEq(simpleStorage.getValue(), randomValue);
    }
    
    function testFuzz_SetValueMultiple(uint256 multiplier) public {
        vm.assume(multiplier > 0);
        vm.assume(multiplier < type(uint256).max / INITIAL_VALUE);
        
        uint256 multiple = INITIAL_VALUE * multiplier;
        simpleStorage.setValueMultiple(multiple);
        assertEq(simpleStorage.getValue(), multiple);
    }
    
    function testFuzz_SetValueOdd(uint256 randomValue) public {
        vm.assume(randomValue % 2 == 1);
        
        simpleStorage.setValueOdd(randomValue);
        assertEq(simpleStorage.getValue(), randomValue);
        assertTrue(simpleStorage.getValue() % 2 == 1);
    }
    
    function testFuzz_SetValueAlternateParity(uint256 newValue) public {
        bool currentIsEven = (INITIAL_VALUE % 2 == 0);
        bool newIsEven = (newValue % 2 == 0);
        
        if (currentIsEven != newIsEven) {
            simpleStorage.setValueAlternateParity(newValue);
            assertEq(simpleStorage.getValue(), newValue);
        } else {
            vm.expectRevert(
                abi.encodeWithSelector(ParityNotAlternating.selector, newValue, INITIAL_VALUE)
            );
            simpleStorage.setValueAlternateParity(newValue);
        }
    }
}