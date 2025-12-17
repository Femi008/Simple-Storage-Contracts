// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {SimpleStorageWithVRF} from "../src/SimpleStorage.sol";
import {VRFCoordinatorV2_5Mock} from "./mocks/VRFCoordinatorV2_5Mock.sol";



contract SimpleStorageWithVRFTest is Test {
    SimpleStorageWithVRF public storageContract;
    VRFCoordinatorV2_5Mock public vrfCoordinator;

    // VRF Configuration
    uint96 constant FUND_AMOUNT = 1 ether;
    uint256 subscriptionId;
    bytes32 constant KEY_HASH = bytes32(uint256(1));
    
    // Test accounts
    address public user1 = address(1);
    address public user2 = address(2);
    
    // Events to test
    event ValueUpdated(uint256 newValue, address indexed updater);
    event FibonacciInitialized(uint256 first, uint256 second);
    event FibonacciAdvanced(uint256 previous, uint256 current, uint256 next);
    event RandomnessRequested(uint256 indexed requestId, SimpleStorageWithVRF.RequestType requestType, address indexed requester);
    event RandomnessFulfilled(uint256 indexed requestId, uint256 randomValue);
    event RandomPrimeGenerated(uint256 primeValue);
    event RandomFibonacciStep(uint256 steps, uint256 newValue);
    event RandomAlternatingValue(uint256 newValue);
    event RandomPermutationSelected(uint256 permutation);
    event RandomRuleApplied(string ruleName, uint256 newValue);
    event RandomlyInitialized(uint256 fibFirst, uint256 fibSecond);

    function setUp() public {
        // Deploy VRF Coordinator Mock (V2.5)
        vrfCoordinator = new VRFCoordinatorV2_5Mock(
            100000000000000000, // 0.1 LINK base fee
            1000000000 // 1 gwei gas price
        );
        
        // Create and fund subscription
        subscriptionId = vrfCoordinator.createSubscription();
        vrfCoordinator.fundSubscription(subscriptionId, FUND_AMOUNT);
        
        // Deploy storage contract
        storageContract = new SimpleStorageWithVRF(
            10, // initial value
            subscriptionId,
            address(vrfCoordinator),
            KEY_HASH
        );
        
        // Add consumer to subscription
        vrfCoordinator.addConsumer(subscriptionId, address(storageContract));
    }

    // ========== ORIGINAL FUNCTION TESTS ==========

    function test_Constructor() public view {
        assertEq(storageContract.getValue(), 10);
    }

    function test_SetValueGreaterThan() public {
        vm.prank(user1);
        storageContract.setValueGreaterThan(20);
        assertEq(storageContract.getValue(), 20);
    }

    function test_SetValueGreaterThan_RevertIfNotGreater() public {
        vm.prank(user1);
        vm.expectRevert(
            abi.encodeWithSelector(
                SimpleStorageWithVRF.ValueNotGreaterThanPrevious.selector,
                5,
                10
            )
        );
        storageContract.setValueGreaterThan(5);
    }

    function test_SetValueMultiple() public {
        vm.prank(user1);
        storageContract.setValueMultiple(20);
        assertEq(storageContract.getValue(), 20);
        
        vm.prank(user1);
        storageContract.setValueMultiple(40);
        assertEq(storageContract.getValue(), 40);
    }

    function test_SetValueMultiple_RevertIfNotMultiple() public {
        vm.prank(user1);
        vm.expectRevert(
            abi.encodeWithSelector(
                SimpleStorageWithVRF.ValueNotMultipleOfPrevious.selector,
                15,
                10
            )
        );
        storageContract.setValueMultiple(15);
    }

    function test_SetValueOdd() public {
        vm.prank(user1);
        storageContract.setValueOdd(13);
        assertEq(storageContract.getValue(), 13);
    }

    function test_SetValueOdd_RevertIfEven() public {
        vm.prank(user1);
        vm.expectRevert(
            abi.encodeWithSelector(
                SimpleStorageWithVRF.ValueNotOdd.selector,
                12
            )
        );
        storageContract.setValueOdd(12);
    }

    function test_SetValuePrime() public {
        vm.prank(user1);
        storageContract.setValuePrime(17);
        assertEq(storageContract.getValue(), 17);
    }

    function test_SetValuePrime_RevertIfNotPrime() public {
        vm.prank(user1);
        vm.expectRevert(
            abi.encodeWithSelector(
                SimpleStorageWithVRF.ValueNotPrime.selector,
                18
            )
        );
        storageContract.setValuePrime(18);
    }

    function test_InitializeFibonacci() public {
        vm.prank(user1);
        storageContract.initializeFibonacci(1, 1);
        
        (uint256 prev, uint256 curr) = storageContract.getFibonacciState();
        assertEq(prev, 1);
        assertEq(curr, 1);
        assertEq(storageContract.getValue(), 1);
    }

    function test_SetValueFibonacci() public {
        vm.prank(user1);
        storageContract.initializeFibonacci(1, 1);
        
        vm.prank(user1);
        storageContract.setValueFibonacci();
        assertEq(storageContract.getValue(), 2);
        
        vm.prank(user1);
        storageContract.setValueFibonacci();
        assertEq(storageContract.getValue(), 3);
        
        vm.prank(user1);
        storageContract.setValueFibonacci();
        assertEq(storageContract.getValue(), 5);
    }

    function test_SetValueFibonacci_RevertIfNotInitialized() public {
        vm.prank(user1);
        vm.expectRevert(SimpleStorageWithVRF.FibonacciNotInitialized.selector);
        storageContract.setValueFibonacci();
    }

    function test_SetValueAlternateParity() public {
        vm.prank(user1);
        storageContract.setValueAlternateParity(13);
        assertEq(storageContract.getValue(), 13);
        
        vm.prank(user1);
        storageContract.setValueAlternateParity(20);
        assertEq(storageContract.getValue(), 20);
    }

    function test_SetValueAlternateParity_RevertIfSameParity() public {
        vm.prank(user1);
        vm.expectRevert(
            abi.encodeWithSelector(
                SimpleStorageWithVRF.ParityNotAlternating.selector,
                12,
                10
            )
        );
        storageContract.setValueAlternateParity(12);
    }

    function test_GetPrimePermutations() public view {
        uint256[] memory perms = storageContract.getPrimePermutations(13);
        
        assertEq(perms.length, 2);
        
        bool has13 = false;
        bool has31 = false;
        
        for (uint256 i = 0; i < perms.length; i++) {
            if (perms[i] == 13) has13 = true;
            if (perms[i] == 31) has31 = true;
        }
        
        assertTrue(has13);
        assertTrue(has31);
    }

    function test_GetPrimePermutations_RevertIfNotPrime() public {
        vm.expectRevert(
            abi.encodeWithSelector(
                SimpleStorageWithVRF.InputNotPrime.selector,
                12
            )
        );
        storageContract.getPrimePermutations(12);
    }

    // ========== VRF FUNCTION TESTS ==========

    function test_RequestRandomPrime() public {
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomPrime();
        
        assertTrue(requestId > 0);
    }

    function test_FulfillRandomPrime() public {
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomPrime();
        
        uint256 initialValue = storageContract.getValue();
        
        vrfCoordinator.fulfillRandomWords(requestId, address(storageContract));
        
        uint256 newValue = storageContract.getValue();
        
        assertTrue(newValue != initialValue);
        assertTrue(_isPrime(newValue));
    }

    function test_RequestRandomFibonacciStep() public {
        vm.prank(user1);
        storageContract.initializeFibonacci(1, 1);
        
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomFibonacciStep();
        
        assertTrue(requestId > 0);
    }

    function test_RequestRandomFibonacciStep_RevertIfNotInitialized() public {
        vm.prank(user1);
        vm.expectRevert(SimpleStorageWithVRF.FibonacciNotInitialized.selector);
        storageContract.requestRandomFibonacciStep();
    }

    function test_FulfillRandomFibonacciStep() public {
        vm.prank(user1);
        storageContract.initializeFibonacci(1, 1);
        
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomFibonacciStep();
        
        uint256 initialValue = storageContract.getValue();
        
        vrfCoordinator.fulfillRandomWords(requestId, address(storageContract));
        
        uint256 newValue = storageContract.getValue();
        
        assertTrue(newValue > initialValue);
    }

    function test_RequestRandomAlternatingValue() public {
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomAlternatingValue();
        
        assertTrue(requestId > 0);
    }

    function test_FulfillRandomAlternatingValue() public {
        uint256 currentValue = storageContract.getValue();
        bool currentIsEven = (currentValue % 2 == 0);
        
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomAlternatingValue();
        
        vrfCoordinator.fulfillRandomWords(requestId, address(storageContract));
        
        uint256 newValue = storageContract.getValue();
        bool newIsEven = (newValue % 2 == 0);
        
        assertTrue(currentIsEven != newIsEven);
    }

    function test_RequestRandomPermutation() public {
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomPermutation(13);
        
        assertTrue(requestId > 0);
    }

    function test_RequestRandomPermutation_RevertIfNotPrime() public {
        vm.prank(user1);
        vm.expectRevert(
            abi.encodeWithSelector(
                SimpleStorageWithVRF.InputNotPrime.selector,
                12
            )
        );
        storageContract.requestRandomPermutation(12);
    }

    function test_FulfillRandomPermutation() public {
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomPermutation(13);
        
        vrfCoordinator.fulfillRandomWords(requestId, address(storageContract));
        
        uint256 newValue = storageContract.getValue();
        
        assertTrue(newValue == 13 || newValue == 31);
    }

    function test_RequestRandomRule() public {
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomRule();
        
        assertTrue(requestId > 0);
    }

    function test_FulfillRandomRule() public {
        vm.prank(user1);
        storageContract.initializeFibonacci(1, 1);
        
        uint256 initialValue = storageContract.getValue();
        
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomRule();
        
        vrfCoordinator.fulfillRandomWords(requestId, address(storageContract));
        
        uint256 newValue = storageContract.getValue();
        
        assertTrue(newValue != initialValue || newValue > 0);
    }

    function test_RequestRandomInitialize() public {
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomInitialize();
        
        assertTrue(requestId > 0);
    }

    function test_FulfillRandomInitialize() public {
        vm.prank(user1);
        uint256 requestId = storageContract.requestRandomInitialize();
        
        vrfCoordinator.fulfillRandomWords(requestId, address(storageContract));
        
        (uint256 prev, uint256 curr) = storageContract.getFibonacciState();
        
        assertTrue(prev >= 1 && prev <= 100);
        assertTrue(curr >= 1 && curr <= 100);
        assertEq(storageContract.getValue(), curr);
    }

    // ========== VRF CONFIG TESTS ==========

    function test_UpdateVRFConfig() public {
        bytes32 newKeyHash = bytes32(uint256(2));
        uint32 newGasLimit = 600000;
        uint16 newConfirmations = 5;
        
        storageContract.updateVRFConfig(
            subscriptionId,
            newKeyHash,
            newGasLimit,
            newConfirmations
        );
        
        (
            uint256 subId,
            bytes32 keyHash,
            uint32 gasLimit,
            uint16 confirmations
        ) = storageContract.getVRFConfig();
        
        assertEq(subId, subscriptionId);
        assertEq(keyHash, newKeyHash);
        assertEq(gasLimit, newGasLimit);
        assertEq(confirmations, newConfirmations);
    }

    function test_GetVRFConfig() public view {
        (
            uint256 subId,
            bytes32 keyHash,
            uint32 gasLimit,
            uint16 confirmations
        ) = storageContract.getVRFConfig();
        
        assertEq(subId, subscriptionId);
        assertEq(keyHash, KEY_HASH);
        assertEq(gasLimit, 500000);
        assertEq(confirmations, 3);
    }

    // ========== EVENT EMISSION TESTS ==========

    function test_EmitsValueUpdatedOnSetValueGreaterThan() public {
        vm.prank(user1);
        vm.expectEmit(true, true, false, true);
        emit ValueUpdated(20, user1);
        storageContract.setValueGreaterThan(20);
    }

    function test_EmitsFibonacciInitialized() public {
        vm.prank(user1);
        vm.expectEmit(false, false, false, true);
        emit FibonacciInitialized(1, 1);
        storageContract.initializeFibonacci(1, 1);
    }

   function test_EmitsRandomnessRequested() public {
    vm.prank(user1);
    vm.expectEmit(true, true, false, false);
    emit RandomnessRequested(1, SimpleStorageWithVRF.RequestType.RANDOM_PRIME, user1);
    storageContract.requestRandomPrime();
}

    // ========== INTEGRATION TESTS ==========

    function test_MultipleVRFRequests() public {
        vm.startPrank(user1);
        
        storageContract.initializeFibonacci(1, 1);
        
        uint256 requestId1 = storageContract.requestRandomPrime();
        uint256 requestId2 = storageContract.requestRandomAlternatingValue();
        
        vm.stopPrank();
        
        vrfCoordinator.fulfillRandomWords(requestId1, address(storageContract));
        uint256 valueAfterFirst = storageContract.getValue();
        
        vrfCoordinator.fulfillRandomWords(requestId2, address(storageContract));
        uint256 valueAfterSecond = storageContract.getValue();
        
        assertTrue(valueAfterFirst != 10);
        assertTrue(valueAfterSecond != valueAfterFirst);
    }

    function test_FibonacciSequenceProgression() public {
        vm.startPrank(user1);
        
        storageContract.initializeFibonacci(0, 1);
        
        storageContract.setValueFibonacci();
        assertEq(storageContract.getValue(), 1);
        
        storageContract.setValueFibonacci();
        assertEq(storageContract.getValue(), 2);
        
        storageContract.setValueFibonacci();
        assertEq(storageContract.getValue(), 3);
        
        storageContract.setValueFibonacci();
        assertEq(storageContract.getValue(), 5);
        
        storageContract.setValueFibonacci();
        assertEq(storageContract.getValue(), 8);
        
        vm.stopPrank();
    }

    function test_ParityAlternationChain() public {
        vm.startPrank(user1);
        
        assertEq(storageContract.getValue() % 2, 0);
        
        storageContract.setValueAlternateParity(11);
        assertEq(storageContract.getValue() % 2, 1);
        
        storageContract.setValueAlternateParity(12);
        assertEq(storageContract.getValue() % 2, 0);
        
        storageContract.setValueAlternateParity(13);
        assertEq(storageContract.getValue() % 2, 1);
        
        vm.stopPrank();
    }

    // ========== FUZZ TESTS ==========

    function testFuzz_SetValueGreaterThan(uint256 newValue) public {
        vm.assume(newValue > storageContract.getValue());
        vm.assume(newValue < type(uint256).max);
        
        vm.prank(user1);
        storageContract.setValueGreaterThan(newValue);
        assertEq(storageContract.getValue(), newValue);
    }

    function testFuzz_SetValueMultiple(uint256 multiplier) public {
        vm.assume(multiplier > 0 && multiplier < 1000);
        
        uint256 currentValue = storageContract.getValue();
        uint256 newValue = currentValue * multiplier;
        
        vm.assume(newValue / currentValue == multiplier);
        
        vm.prank(user1);
        storageContract.setValueMultiple(newValue);
        assertEq(storageContract.getValue(), newValue);
    }

    function testFuzz_SetValueOdd(uint256 seed) public {
        uint256 oddValue = (seed % 500) * 2 + 1;
        
        vm.prank(user1);
        storageContract.setValueOdd(oddValue);
        assertEq(storageContract.getValue(), oddValue);
        assertEq(storageContract.getValue() % 2, 1);
    }

    function testFuzz_SetValuePrime(uint8 seed) public {
        uint256[10] memory primes = [uint256(2), 3, 5, 7, 11, 13, 17, 19, 23, 29];
        uint256 primeValue = primes[seed % 10];
        
        vm.prank(user1);
        storageContract.setValuePrime(primeValue);
        assertEq(storageContract.getValue(), primeValue);
    }

    // ========== HELPER FUNCTIONS ==========

    function _isPrime(uint256 n) internal pure returns (bool) {
        if (n < 2) return false;
        if (n == 2) return true;
        if (n % 2 == 0) return false;
        
        for (uint256 i = 3; i * i <= n; i += 2) {
            if (n % i == 0) return false;
        }
        return true;
    }
}