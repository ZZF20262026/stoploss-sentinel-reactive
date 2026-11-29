// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { Script, console } from "forge-std/Script.sol";
import { IPayable } from "@reactive/src/interfaces/IPayable.sol";
import { MockToken } from "../src/MockToken.sol";
import { StopLossVault } from "../src/StopLossVault.sol";

/// @notice Step 3 (Ethereum Sepolia): deploy the vault, wired to the reactive
///         contract, funded with Sepolia ETH so it can pay for callbacks.
///         Env: REACTIVE (Lasna RSC address), ASSET, STABLE,
///              VAULT_FUND (ETH funding in wei, default 0.2 ether).
///         The callback proxy for Ethereum Sepolia is a fixed network address.
///         forge script script/DeployVault.s.sol --rpc-url $SEPOLIA_RPC --broadcast --private-key $PK
contract DeployVault is Script {
    address internal constant SEPOLIA_CALLBACK_PROXY = 0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4;

    function run() external {
        address reactive = vm.envAddress("REACTIVE");
        MockToken asset = MockToken(vm.envAddress("ASSET"));
        MockToken stable = MockToken(vm.envAddress("STABLE"));
        uint256 fund = vm.envOr("VAULT_FUND", uint256(0.2 ether));
        // The position beneficiary: the agent wallet by default (msg.sender is
        // not the broadcaster inside a script, so never rely on it here).
        address beneficiary =
            vm.envOr("BENEFICIARY", address(0x1359a91FeFf1dE87c4623E45d23C6B64a4547Ea1));

        vm.startBroadcast();
        StopLossVault vault = new StopLossVault{ value: fund }(
            IPayable(payable(SEPOLIA_CALLBACK_PROXY)), reactive, asset, stable, beneficiary
        );
        vm.stopBroadcast();

        console.log("VAULT=", address(vault));
    }
}
