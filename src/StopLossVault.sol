// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { IPayable } from "@reactive/src/interfaces/IPayable.sol";
import { AbstractCallback } from "@reactive/src/base/AbstractCallback.sol";
import { MockToken } from "./MockToken.sol";

/// @title StopLossVault — the destination contract (Ethereum Sepolia).
/// @notice Holds a mock volatile-asset position for a beneficiary. When the
///         reactive contract reports that the stop price was breached, the
///         Reactive Network's callback proxy calls `executeStopLoss`, which
///         sells the entire position at the reported price into the vault's
///         mock USD liquidity and pays the proceeds to the beneficiary.
///         The vault is pre-funded with mock stablecoin liquidity that stands
///         in for a market maker / DEX pool (testnet demo).
contract StopLossVault is AbstractCallback {
    /// @notice Sink that receives the sold asset (stands in for the market).
    address public constant MARKET_SINK = 0x000000000000000000000000000000000000dEaD;

    MockToken public immutable asset;
    MockToken public immutable stable;
    address public immutable beneficiary;

    bool public liquidated;
    uint256 public liquidationPrice;
    uint256 public liquidatedAmount;
    uint256 public liquidationProceeds;

    event Deposited(address indexed from, uint256 amount);
    event StopLossExecuted(
        address indexed reactive, uint256 price, uint256 amountIn, uint256 amountOut
    );

    constructor(
        IPayable callbackProxy_,
        address reactive_,
        MockToken asset_,
        MockToken stable_,
        address beneficiary_
    ) payable AbstractCallback(callbackProxy_, reactive_) {
        asset = asset_;
        stable = stable_;
        beneficiary = beneficiary_;
    }

    /// @notice Deposit the volatile asset this vault protects.
    function deposit(uint256 amount_) external {
        require(asset.transferFrom(msg.sender, address(this), amount_), "StopLossVault: transfer failed");
        emit Deposited(msg.sender, amount_);
    }

    /// @notice Callback delivered by the Reactive Network. The first argument is
    ///         injected by the network (the reactive contract's address) and is
    ///         authenticated by `onlyCallbackSender`; the caller itself is
    ///         authenticated as the callback proxy by `onlyServiceProvider`.
    function executeStopLoss(address reactive_, uint256 price_)
        external
        onlyServiceProvider
        onlyCallbackSender(reactive_)
    {
        require(!liquidated, "StopLossVault: already liquidated");
        uint256 amountIn = asset.balanceOf(address(this));
        require(amountIn > 0, "StopLossVault: no position");

        // Proceeds = amountIn (18 dp) * price (USD, 1e8 scale) / 1e8.
        uint256 amountOut = (amountIn * price_) / 1e8;
        require(stable.balanceOf(address(this)) >= amountOut, "StopLossVault: insufficient liquidity");

        liquidated = true;
        liquidationPrice = price_;
        liquidatedAmount = amountIn;
        liquidationProceeds = amountOut;

        require(asset.transfer(MARKET_SINK, amountIn), "StopLossVault: asset transfer failed");
        require(stable.transfer(beneficiary, amountOut), "StopLossVault: stable transfer failed");

        emit StopLossExecuted(reactive_, price_, amountIn, amountOut);
    }

    /// @notice Settles any outstanding debt to the callback proxy from this
    ///         contract's own balance.
    function coverDebt() external {
        _coverDebt();
    }
}
