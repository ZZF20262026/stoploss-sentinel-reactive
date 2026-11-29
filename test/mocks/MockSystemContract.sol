// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { ISystemContract } from "@reactive/src/interfaces/ISystemContract.sol";

/// @notice Test double for the Reactive system contract. Deployed normally in
///         tests, then etched onto the real system address
///         (0x8888888888888888888888888888888888888888) so reactive contracts
///         talk to it exactly as they would talk to the network.
contract MockSystemContract is ISystemContract {
    uint256 public subscriptions;
    uint256 public callbackRequests;

    uint256 public lastCallbackChainId;
    address public lastCallbackRecipient;
    uint64 public lastCallbackGasLimit;
    bytes public lastCallbackPayload;

    function subscribe(uint256, address, uint256, uint256, uint256, uint256) external override {
        subscriptions += 1;
    }

    function unsubscribe(uint256, address, uint256, uint256, uint256, uint256) external override {
        subscriptions -= 1;
    }

    function requestCallback(CallbackVersion, bytes memory) external override {
        callbackRequests += 1;
    }

    function requestCallbackV_1_0(CallbackConfiguration_V_1_0 memory config_) external override {
        callbackRequests += 1;
        lastCallbackChainId = config_.chainId;
        lastCallbackRecipient = config_.recipient;
        lastCallbackGasLimit = config_.gasLimit;
        lastCallbackPayload = config_.payload;
    }

    function debt(address) external pure override returns (uint256) {
        return 0;
    }

    receive() external payable override {}
}
