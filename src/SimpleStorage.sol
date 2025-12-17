// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {VRFConsumerBaseV2Plus} from "chainlink-brownie-contracts/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "chainlink-brownie-contracts/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";


contract SimpleStorageWithVRF is VRFConsumerBaseV2Plus {
    // State variables
    uint256 private storedValue;
    uint256 private fibPrevious;
    uint256 private fibCurrent;
    
    // VRF Configuration
    uint256 private s_subscriptionId;
    bytes32 private s_keyHash;
    uint32 private s_callbackGasLimit;
    uint16 private s_requestConfirmations;
    
    // Request tracking
    enum RequestType {
        RANDOM_PRIME,
        RANDOM_FIBONACCI_STEP,
        RANDOM_ALTERNATING,
        RANDOM_PERMUTATION,
        RANDOM_RULE,
        RANDOM_INITIALIZE
    }
    
    struct VRFRequest {
        RequestType requestType;
        address requester;
        uint256 additionalData; // For permutation input or other data
    }
    
    mapping(uint256 => VRFRequest) private s_requests;

    // Events
    event ValueUpdated(uint256 newValue, address indexed updater);
    event FibonacciInitialized(uint256 first, uint256 second);
    event FibonacciAdvanced(uint256 previous, uint256 current, uint256 next);
    event RandomnessRequested(uint256 indexed requestId, RequestType requestType, address indexed requester);
    event RandomnessFulfilled(uint256 indexed requestId, uint256 randomValue);
    event RandomPrimeGenerated(uint256 primeValue);
    event RandomFibonacciStep(uint256 steps, uint256 newValue);
    event RandomAlternatingValue(uint256 newValue);
    event RandomPermutationSelected(uint256 permutation);
    event RandomRuleApplied(string ruleName, uint256 newValue);
    event RandomlyInitialized(uint256 fibFirst, uint256 fibSecond);

    // Custom errors
    error ValueNotGreaterThanPrevious(uint256 provided, uint256 current);
    error ValueNotMultipleOfPrevious(uint256 provided, uint256 current);
    error ValueNotOdd(uint256 provided);
    error ValueNotPrime(uint256 provided);
    error ParityNotAlternating(uint256 provided, uint256 current);
    error InputNotPrime(uint256 provided);
    error FibonacciNotInitialized();
    error OnlyRequesterCanView(address requester, address caller);
    error InvalidRequestId(uint256 requestId);

    constructor(
        uint256 initialValue,
        uint256 subscriptionId,
        address vrfCoordinator,  
        bytes32 keyHash
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        storedValue = initialValue;
        s_subscriptionId = subscriptionId;
        s_keyHash = keyHash;
        s_callbackGasLimit = 500000; 
        s_requestConfirmations = 3;
        
        emit ValueUpdated(initialValue, msg.sender);
    }


// Functions 

    function setValueGreaterThan(uint256 newValue) external {
        if (newValue <= storedValue) {
            revert ValueNotGreaterThanPrevious(newValue, storedValue);
        }
        storedValue = newValue;
        emit ValueUpdated(newValue, msg.sender);
    }

    function setValueMultiple(uint256 newValue) external {
        if (storedValue == 0) {
            revert ValueNotMultipleOfPrevious(newValue, storedValue);
        }
        if (newValue % storedValue != 0) {
            revert ValueNotMultipleOfPrevious(newValue, storedValue);
        }
        storedValue = newValue;
        emit ValueUpdated(newValue, msg.sender);
    }

    function setValueOdd(uint256 newValue) external {
        if (newValue % 2 == 0) {
            revert ValueNotOdd(newValue);
        }
        storedValue = newValue;
        emit ValueUpdated(newValue, msg.sender);
    }

    function setValuePrime(uint256 newValue) external {
        if (!_isPrime(newValue)) {
            revert ValueNotPrime(newValue);
        }
        storedValue = newValue;
        emit ValueUpdated(newValue, msg.sender);
    }

    function initializeFibonacci(uint256 first, uint256 second) external {
        fibPrevious = first;
        fibCurrent = second;
        storedValue = second;
        emit FibonacciInitialized(first, second);
        emit ValueUpdated(second, msg.sender);
    }

    function setValueFibonacci() external {
        if (fibCurrent == 0 && fibPrevious == 0) {
            revert FibonacciNotInitialized();
        }
        
        uint256 nextFib = fibPrevious + fibCurrent;
        
        fibPrevious = fibCurrent;
        fibCurrent = nextFib;
        storedValue = nextFib;
        
        emit FibonacciAdvanced(fibPrevious, fibCurrent, nextFib);
        emit ValueUpdated(nextFib, msg.sender);
    }

    function setValueAlternateParity(uint256 newValue) external {
        bool currentIsEven = (storedValue % 2 == 0);
        bool newIsEven = (newValue % 2 == 0);
        
        if (currentIsEven == newIsEven) {
            revert ParityNotAlternating(newValue, storedValue);
        }
        storedValue = newValue;
        emit ValueUpdated(newValue, msg.sender);
    }

    function getPrimePermutations(uint256 primeNumber) external pure returns (uint256[] memory) {
        if (!_isPrime(primeNumber)) {
            revert InputNotPrime(primeNumber);
        }

        uint256[] memory digits = _numberToDigits(primeNumber);
        uint256 digitCount = digits.length;
        uint256 factorial = _factorial(digitCount);
        
        uint256[] memory allPermutations = new uint256[](factorial);
        uint256[] memory indicesState = new uint256[](digitCount);
        
        allPermutations[0] = primeNumber;
        uint256 permCount = 1;
        
        uint256 i = 0;
        while (i < digitCount && permCount < factorial) {
            if (indicesState[i] < i) {
                if (i % 2 == 0) {
                    (digits[0], digits[i]) = (digits[i], digits[0]);
                } else {
                    (digits[indicesState[i]], digits[i]) = (digits[i], digits[indicesState[i]]);
                }
                
                allPermutations[permCount] = _digitsToNumber(digits);
                permCount++;
                
                indicesState[i]++;
                i = 0;
            } else {
                indicesState[i] = 0;
                i++;
            }
        }

        return _removeDuplicates(allPermutations);
    }

    function getValue() external view returns (uint256) {
        return storedValue;
    }

    function getFibonacciState() external view returns (uint256 previous, uint256 current) {
        return (fibPrevious, fibCurrent);
    }

    
    function requestRandomPrime() external returns (uint256 requestId) {
        requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: s_requestConfirmations,
                callbackGasLimit: s_callbackGasLimit,
                numWords: 1,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        
        s_requests[requestId] = VRFRequest({
            requestType: RequestType.RANDOM_PRIME,
            requester: msg.sender,
            additionalData: 0
        });
        
        emit RandomnessRequested(requestId, RequestType.RANDOM_PRIME, msg.sender);
    }

   
    function requestRandomFibonacciStep() external returns (uint256 requestId) {
        if (fibCurrent == 0 && fibPrevious == 0) {
            revert FibonacciNotInitialized();
        }
        
        requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: s_requestConfirmations,
                callbackGasLimit: s_callbackGasLimit,
                numWords: 1,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        
        s_requests[requestId] = VRFRequest({
            requestType: RequestType.RANDOM_FIBONACCI_STEP,
            requester: msg.sender,
            additionalData: 0
        });
        
        emit RandomnessRequested(requestId, RequestType.RANDOM_FIBONACCI_STEP, msg.sender);
    }

  
    function requestRandomAlternatingValue() external returns (uint256 requestId) {
        requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: s_requestConfirmations,
                callbackGasLimit: s_callbackGasLimit,
                numWords: 1,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        
        s_requests[requestId] = VRFRequest({
            requestType: RequestType.RANDOM_ALTERNATING,
            requester: msg.sender,
            additionalData: 0
        });
        
        emit RandomnessRequested(requestId, RequestType.RANDOM_ALTERNATING, msg.sender);
    }

 
    function requestRandomPermutation(uint256 primeNumber) external returns (uint256 requestId) {
        if (!_isPrime(primeNumber)) {
            revert InputNotPrime(primeNumber);
        }
        
        requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: s_requestConfirmations,
                callbackGasLimit: s_callbackGasLimit,
                numWords: 1,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        
        s_requests[requestId] = VRFRequest({
            requestType: RequestType.RANDOM_PERMUTATION,
            requester: msg.sender,
            additionalData: primeNumber
        });
        
        emit RandomnessRequested(requestId, RequestType.RANDOM_PERMUTATION, msg.sender);
    }

  
    function requestRandomRule() external returns (uint256 requestId) {
        requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: s_requestConfirmations,
                callbackGasLimit: s_callbackGasLimit,
                numWords: 2, // Need 2 random words: one for rule, one for value
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        
        s_requests[requestId] = VRFRequest({
            requestType: RequestType.RANDOM_RULE,
            requester: msg.sender,
            additionalData: 0
        });
        
        emit RandomnessRequested(requestId, RequestType.RANDOM_RULE, msg.sender);
    }

   
    function requestRandomInitialize() external returns (uint256 requestId) {
        requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: s_requestConfirmations,
                callbackGasLimit: s_callbackGasLimit,
                numWords: 2, // Need 2 random values for fibonacci initialization
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        
        s_requests[requestId] = VRFRequest({
            requestType: RequestType.RANDOM_INITIALIZE,
            requester: msg.sender,
            additionalData: 0
        });
        
        emit RandomnessRequested(requestId, RequestType.RANDOM_INITIALIZE, msg.sender);
    }

  
    function fulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) internal override {
        VRFRequest memory request = s_requests[requestId];
        
        emit RandomnessFulfilled(requestId, randomWords[0]);
        
        if (request.requestType == RequestType.RANDOM_PRIME) {
            _fulfillRandomPrime(randomWords[0]);
        } else if (request.requestType == RequestType.RANDOM_FIBONACCI_STEP) {
            _fulfillRandomFibonacciStep(randomWords[0]);
        } else if (request.requestType == RequestType.RANDOM_ALTERNATING) {
            _fulfillRandomAlternating(randomWords[0]);
        } else if (request.requestType == RequestType.RANDOM_PERMUTATION) {
            _fulfillRandomPermutation(randomWords[0], request.additionalData);
        } else if (request.requestType == RequestType.RANDOM_RULE) {
            _fulfillRandomRule(randomWords[0], randomWords[1]);
        } else if (request.requestType == RequestType.RANDOM_INITIALIZE) {
            _fulfillRandomInitialize(randomWords[0], randomWords[1]);
        }
        
        delete s_requests[requestId];
    }

    // ========== INTERNAL VRF FULFILLMENT FUNCTIONS ==========

    function _fulfillRandomPrime(uint256 randomValue) internal {
        // Generate a random prime in range [2, 1000]
        uint256 candidate = 2 + (randomValue % 999);
        
        // Find next prime starting from candidate
        while (!_isPrime(candidate) && candidate < 10000) {
            candidate++;
        }
        
        if (_isPrime(candidate)) {
            storedValue = candidate;
            emit RandomPrimeGenerated(candidate);
            emit ValueUpdated(candidate, address(this));
        }
    }

    function _fulfillRandomFibonacciStep(uint256 randomValue) internal {
        // Random steps between 1 and 10
        uint256 steps = 1 + (randomValue % 10);
        
        uint256 prev = fibPrevious;
        uint256 curr = fibCurrent;
        
        for (uint256 i = 0; i < steps; i++) {
            uint256 next = prev + curr;
            prev = curr;
            curr = next;
        }
        
        fibPrevious = prev;
        fibCurrent = curr;
        storedValue = curr;
        
        emit RandomFibonacciStep(steps, curr);
        emit ValueUpdated(curr, address(this));
    }

    function _fulfillRandomAlternating(uint256 randomValue) internal {
        // Generate value in [1, 1000] with opposite parity
        bool currentIsEven = (storedValue % 2 == 0);
        uint256 newValue = 1 + (randomValue % 1000);
        
        // Ensure opposite parity
        bool newIsEven = (newValue % 2 == 0);
        if (currentIsEven == newIsEven) {
            newValue = newValue == 1 ? 2 : newValue - 1;
        }
        
        storedValue = newValue;
        emit RandomAlternatingValue(newValue);
        emit ValueUpdated(newValue, address(this));
    }

    function _fulfillRandomPermutation(uint256 randomValue, uint256 primeNumber) internal {
        uint256[] memory digits = _numberToDigits(primeNumber);
        uint256 digitCount = digits.length;
        uint256 factorial = _factorial(digitCount);
        
        uint256[] memory allPermutations = new uint256[](factorial);
        uint256[] memory indicesState = new uint256[](digitCount);
        
        allPermutations[0] = primeNumber;
        uint256 permCount = 1;
        
        uint256 i = 0;
        while (i < digitCount && permCount < factorial) {
            if (indicesState[i] < i) {
                if (i % 2 == 0) {
                    (digits[0], digits[i]) = (digits[i], digits[0]);
                } else {
                    (digits[indicesState[i]], digits[i]) = (digits[i], digits[indicesState[i]]);
                }
                
                allPermutations[permCount] = _digitsToNumber(digits);
                permCount++;
                
                indicesState[i]++;
                i = 0;
            } else {
                indicesState[i] = 0;
                i++;
            }
        }
        
        uint256[] memory uniquePerms = _removeDuplicates(allPermutations);
        uint256 selectedIndex = randomValue % uniquePerms.length;
        uint256 selectedPerm = uniquePerms[selectedIndex];
        
        storedValue = selectedPerm;
        emit RandomPermutationSelected(selectedPerm);
        emit ValueUpdated(selectedPerm, address(this));
    }

    function _fulfillRandomRule(uint256 randomValue1, uint256 randomValue2) internal {
        // Select rule: 0=prime, 1=odd, 2=multiple, 3=fibonacci, 4=parity
        uint256 ruleChoice = randomValue1 % 5;
        
        if (ruleChoice == 0) {
            // Random prime
            _fulfillRandomPrime(randomValue2);
            emit RandomRuleApplied("prime", storedValue);
        } else if (ruleChoice == 1) {
            // Random odd
            uint256 newValue = 1 + (randomValue2 % 1000);
            if (newValue % 2 == 0) newValue++;
            storedValue = newValue;
            emit RandomRuleApplied("odd", newValue);
            emit ValueUpdated(newValue, address(this));
        } else if (ruleChoice == 2) {
            // Random multiple
            if (storedValue > 0) {
                uint256 multiplier = 2 + (randomValue2 % 10);
                storedValue = storedValue * multiplier;
                emit RandomRuleApplied("multiple", storedValue);
                emit ValueUpdated(storedValue, address(this));
            }
        } else if (ruleChoice == 3) {
            // Fibonacci step
            if (fibCurrent > 0 || fibPrevious > 0) {
                _fulfillRandomFibonacciStep(randomValue2);
                emit RandomRuleApplied("fibonacci", storedValue);
            }
        } else {
            // Alternating parity
            _fulfillRandomAlternating(randomValue2);
            emit RandomRuleApplied("parity", storedValue);
        }
    }

    function _fulfillRandomInitialize(uint256 randomValue1, uint256 randomValue2) internal {
        // Generate two random starting values for Fibonacci
        uint256 first = (randomValue1 % 100) + 1; // [1, 100]
        uint256 second = (randomValue2 % 100) + 1; // [1, 100]
        
        fibPrevious = first;
        fibCurrent = second;
        storedValue = second;
        
        emit RandomlyInitialized(first, second);
        emit FibonacciInitialized(first, second);
        emit ValueUpdated(second, address(this));
    }

    // ========== INTERNAL HELPER FUNCTIONS ==========

    function _isPrime(uint256 n) private pure returns (bool) {
        if (n < 2) return false;
        if (n == 2) return true;
        if (n % 2 == 0) return false;
        
        for (uint256 i = 3; i * i <= n; i += 2) {
            if (n % i == 0) return false;
        }
        return true;
    }

    function _numberToDigits(uint256 num) private pure returns (uint256[] memory) {
        if (num == 0) {
            uint256[] memory result = new uint256[](1);
            result[0] = 0;
            return result;
        }

        uint256 temp = num;
        uint256 digitCount = 0;
        while (temp > 0) {
            digitCount++;
            temp /= 10;
        }

        uint256[] memory digits = new uint256[](digitCount);
        temp = num;
        for (uint256 i = digitCount; i > 0; i--) {
            digits[i - 1] = temp % 10;
            temp /= 10;
        }

        return digits;
    }

    function _digitsToNumber(uint256[] memory digits) private pure returns (uint256) {
        uint256 num = 0;
        uint256 multiplier = 1;
        
        for (uint256 i = digits.length; i > 0; i--) {
            num += digits[i - 1] * multiplier;
            multiplier *= 10;
        }
        
        return num;
    }

    function _factorial(uint256 n) private pure returns (uint256) {
        if (n <= 1) return 1;
        uint256 result = 1;
        for (uint256 i = 2; i <= n; i++) {
            result *= i;
        }
        return result;
    }

    function _removeDuplicates(uint256[] memory arr) private pure returns (uint256[] memory) {
        if (arr.length == 0) return arr;

        uint256 uniqueCount = 0;
        for (uint256 i = 0; i < arr.length; i++) {
            bool isDuplicate = false;
            for (uint256 j = 0; j < i; j++) {
                if (arr[i] == arr[j]) {
                    isDuplicate = true;
                    break;
                }
            }
            if (!isDuplicate) {
                uniqueCount++;
            }
        }

        uint256[] memory result = new uint256[](uniqueCount);
        uint256 resultIndex = 0;
        
        for (uint256 i = 0; i < arr.length; i++) {
            bool isDuplicate = false;
            for (uint256 j = 0; j < i; j++) {
                if (arr[i] == arr[j]) {
                    isDuplicate = true;
                    break;
                }
            }
            if (!isDuplicate) {
                result[resultIndex] = arr[i];
                resultIndex++;
            }
        }

        return result;
    }

    // ========== ADMIN FUNCTIONS ==========

    function updateVRFConfig(
        uint256 subscriptionId,
        bytes32 keyHash,
        uint32 callbackGasLimit,
        uint16 requestConfirmations
    ) external {
        s_subscriptionId = subscriptionId;
        s_keyHash = keyHash;
        s_callbackGasLimit = callbackGasLimit;
        s_requestConfirmations = requestConfirmations;
    }

    function getVRFConfig() external view returns (
        uint256 subscriptionId,
        bytes32 keyHash,
        uint32 callbackGasLimit,
        uint16 requestConfirmations
    ) {
        return (s_subscriptionId, s_keyHash, s_callbackGasLimit, s_requestConfirmations);
    }
}