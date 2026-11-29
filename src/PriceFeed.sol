// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

/// @title PriceFeed — the origin contract (Ethereum Sepolia).
/// @notice A Chainlink-style price feed stand-in. Every price push emits
///         `PriceUpdated`, which is the event the reactive contract subscribes to.
///         Prices are USD values scaled by 1e8 (e.g. $3,000.00 = 300000000000).
contract PriceFeed {
    address public immutable owner;

    uint256 public price;
    uint256 public round;

    event PriceUpdated(uint256 indexed round, uint256 price);

    constructor(uint256 initialPrice_) {
        owner = msg.sender;
        price = initialPrice_;
        round = 0;
    }

    /// @notice Push a new price. Emits the event that triggers the reactive contract.
    function setPrice(uint256 newPrice_) external {
        require(msg.sender == owner, "PriceFeed: not owner");
        price = newPrice_;
        round += 1;
        emit PriceUpdated(round, newPrice_);
    }
}
