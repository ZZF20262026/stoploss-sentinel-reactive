// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { Script, console } from "forge-std/Script.sol";
import { MockToken } from "../src/MockToken.sol";
import { PriceFeed } from "../src/PriceFeed.sol";

/// @notice Step 1 (Ethereum Sepolia): deploy the mock tokens and the price feed.
///         forge script script/DeployOrigin.s.sol --rpc-url $SEPOLIA_RPC --broadcast --private-key $PK
contract DeployOrigin is Script {
    function run() external {
        vm.startBroadcast();

        MockToken asset = new MockToken("Mock Ether", "mETH");
        MockToken stable = new MockToken("Mock USD", "mUSD");
        PriceFeed feed = new PriceFeed(300_000_000_000); // $3,000.00 (1e8 scale)

        vm.stopBroadcast();

        console.log("ASSET=", address(asset));
        console.log("STABLE=", address(stable));
        console.log("FEED=", address(feed));
    }
}
