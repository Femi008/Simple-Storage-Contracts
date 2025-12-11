// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract SimpleStorage {
    // State variables
    uint256 private storedValue;
    uint256 private fibPrevious;
    uint256 private fibCurrent;

    // Events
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

   
    constructor(uint256 initialValue) {
        storedValue = initialValue;
        emit ValueUpdated(initialValue, msg.sender);
    }

    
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
        
        // Heap's algorithm implementation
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
}