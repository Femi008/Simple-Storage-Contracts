// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {VRFV2PlusClient} from "chainlink-brownie-contracts/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

contract VRFCoordinatorV2_5Mock {
    uint96 public immutable BASE_FEE;
    uint96 public immutable GAS_PRICE_LINK;
    
    uint256 private s_currentSubId;
    uint256 private s_currentRequestId;
    
    struct Subscription {
        uint96 balance;
        uint96 nativeBalance;
        address owner;
        address[] consumers;
    }
    
    mapping(uint256 => Subscription) private s_subscriptions;
    mapping(uint256 => address) private s_requestConsumer;
    
    event SubscriptionCreated(uint256 indexed subId, address owner);
    event SubscriptionFunded(uint256 indexed subId, uint256 oldBalance, uint256 newBalance);
    event SubscriptionFundedWithNative(uint256 indexed subId, uint256 oldNativeBalance, uint256 newNativeBalance);
    event SubscriptionCanceled(uint256 indexed subId, address to, uint256 amount);
    event ConsumerAdded(uint256 indexed subId, address consumer);
    event ConsumerRemoved(uint256 indexed subId, address consumer);
    event RandomWordsRequested(
        bytes32 indexed keyHash,
        uint256 requestId,
        uint256 preSeed,
        uint256 indexed subId,
        uint16 minimumRequestConfirmations,
        uint32 callbackGasLimit,
        uint32 numWords,
        bytes extraArgs,
        address indexed sender
    );
    event RandomWordsFulfilled(
        uint256 indexed requestId,
        uint256 outputSeed,
        uint256 indexed subId,
        uint96 payment,
        bool nativePayment,
        bool success
    );

    constructor(uint96 _baseFee, uint96 _gasPriceLink) {
        BASE_FEE = _baseFee;
        GAS_PRICE_LINK = _gasPriceLink;
    }

    function createSubscription() external returns (uint256 subId) {
        s_currentSubId++;
        subId = s_currentSubId;
        s_subscriptions[subId].owner = msg.sender;
        emit SubscriptionCreated(subId, msg.sender);
        return subId;
    }

 
    function fundSubscription(uint256 subId, uint96 amount) external {
        uint96 oldBalance = s_subscriptions[subId].balance;
        s_subscriptions[subId].balance += amount;
        emit SubscriptionFunded(subId, oldBalance, s_subscriptions[subId].balance);
    }

   
    function fundSubscriptionWithNative(uint256 subId) external payable {
        uint96 oldBalance = s_subscriptions[subId].nativeBalance;
        s_subscriptions[subId].nativeBalance += uint96(msg.value);
        emit SubscriptionFundedWithNative(subId, oldBalance, s_subscriptions[subId].nativeBalance);
    }

    function addConsumer(uint256 subId, address consumer) external {
        s_subscriptions[subId].consumers.push(consumer);
        emit ConsumerAdded(subId, consumer);
    }

  
    function removeConsumer(uint256 subId, address consumer) external {
        address[] storage consumers = s_subscriptions[subId].consumers;
        for (uint256 i = 0; i < consumers.length; i++) {
            if (consumers[i] == consumer) {
                consumers[i] = consumers[consumers.length - 1];
                consumers.pop();
                emit ConsumerRemoved(subId, consumer);
                break;
            }
        }
    }

  
    function cancelSubscription(uint256 subId, address to) external {
        uint96 balance = s_subscriptions[subId].balance;
        delete s_subscriptions[subId];
        emit SubscriptionCanceled(subId, to, balance);
    }


    function requestRandomWords(
        VRFV2PlusClient.RandomWordsRequest calldata req
    ) external returns (uint256 requestId) {
        s_currentRequestId++;
        requestId = s_currentRequestId;
        s_requestConsumer[requestId] = msg.sender;
        
        emit RandomWordsRequested(
            req.keyHash,
            requestId,
            0,
            req.subId,
            req.requestConfirmations,
            req.callbackGasLimit,
            req.numWords,
            req.extraArgs,
            msg.sender
        );
        
        return requestId;
    }

    
    function fulfillRandomWords(uint256 requestId, address consumer) external {
        uint256[] memory randomWords = new uint256[](2);
        randomWords[0] = uint256(
            keccak256(abi.encodePacked(block.timestamp, block.prevrandao, requestId))
        );
        randomWords[1] = uint256(
            keccak256(abi.encodePacked(block.timestamp, block.prevrandao, requestId, uint256(1)))
        );
        
        (bool success, ) = consumer.call(
            abi.encodeWithSignature(
                "rawFulfillRandomWords(uint256,uint256[])",
                requestId,
                randomWords
            )
        );
        
        emit RandomWordsFulfilled(requestId, randomWords[0], 0, 0, false, success);
    }

   
    function fulfillRandomWordsWithOverride(
        uint256 requestId,
        address consumer,
        uint256[] memory randomWords
    ) external {
        (bool success, ) = consumer.call(
            abi.encodeWithSignature(
                "rawFulfillRandomWords(uint256,uint256[])",
                requestId,
                randomWords
            )
        );
        
        emit RandomWordsFulfilled(requestId, randomWords[0], 0, 0, false, success);
    }

   
    function getSubscription(uint256 subId)
        external
        view
        returns (
            uint96 balance,
            uint96 nativeBalance,
            uint64 reqCount,
            address owner,
            address[] memory consumers
        )
    {
        Subscription memory sub = s_subscriptions[subId];
        return (sub.balance, sub.nativeBalance, 0, sub.owner, sub.consumers);
    }

 
    function pendingRequestExists(uint256) external pure returns (bool) {
        return false;
    }
}