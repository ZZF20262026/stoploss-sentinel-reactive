// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { Script, console } from "forge-std/Script.sol";
import { StopLossReactive } from "../src/StopLossReactive.sol";

/// @notice Step 2 (Reactive Lasna): deploy the reactive contract, funded with
///         lREACT so it can pay for reactive transactions.
///         Env: FEED (Sepolia feed address), STOP_PRICE (1e8 scale, default $2,500),
///              RSC_FUND (lREACT funding in wei, default 2 ether).
///         forge script script/DeployReactive.s.sol --rpc-url $LASNA_RPC --broadcast --private-key $PK
contract DeployReactive is Script {
    function run() external {
        address feed = vm.envAddress("FEED");
        uint256 stopPrice = vm.envOr("STOP_PRICE", uint256(250_000_000_000));
        uint256 fund = vm.envOr("RSC_FUND", uint256(2 ether));
        uint256 sepolia = 11155111;

        vm.startBroadcast();
        StopLossReactive reactive =
            new StopLossReactive{ value: fund }(sepolia, sepolia, feed, stopPrice);
        vm.stopBroadcast();

        console.log("REACTIVE=", address(reactive));
    }
}
