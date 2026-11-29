// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { Script, console } from "forge-std/Script.sol";
import { MockToken } from "../src/MockToken.sol";
import { StopLossVault } from "../src/StopLossVault.sol";

/// @notice Step 4 (Ethereum Sepolia): fund the demo position — mint 10 mETH to
///         the deployer and deposit it into the vault; mint 1,000,000 mUSD of
///         market liquidity to the vault.
///         Env: ASSET, STABLE, VAULT.
///         forge script script/SetupDemo.s.sol --rpc-url $SEPOLIA_RPC --broadcast --private-key $PK
contract SetupDemo is Script {
    function run() external {
        MockToken asset = MockToken(vm.envAddress("ASSET"));
        MockToken stable = MockToken(vm.envAddress("STABLE"));
        StopLossVault vault = StopLossVault(payable(vm.envAddress("VAULT")));

        address deployer =
            vm.envOr("DEPLOYER", address(0x1359a91FeFf1dE87c4623E45d23C6B64a4547Ea1));

        vm.startBroadcast();
        asset.mint(deployer, 10 ether);
        asset.approve(address(vault), 10 ether);
        vault.deposit(10 ether);
        stable.mint(address(vault), 1_000_000 ether);
        vm.stopBroadcast();

        console.log("Position deposited: 10 mETH; liquidity: 1,000,000 mUSD");
    }
}
