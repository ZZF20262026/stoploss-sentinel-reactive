// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { ISystemContract } from "@reactive/src/interfaces/ISystemContract.sol";
import { IReactive } from "@reactive/src/interfaces/IReactive.sol";
import { AbstractReactive } from "@reactive/src/base/AbstractReactive.sol";

/// @title StopLossReactive — the reactive contract (Reactive Lasna testnet).
/// @notice Subscribes to `PriceUpdated` events from a PriceFeed on the origin chain.
///         The moment the reported price falls to or below the configured stop price,
///         it requests a callback that liquidates the protected position on the
///         destination chain. No keeper, no polling, no off-chain bot: the network
///         itself delivers the reaction within seconds of the price event.
contract StopLossReactive is AbstractReactive {
    /// @notice keccak256("PriceUpdated(uint256,uint256)")
    uint256 private constant PRICE_UPDATED_TOPIC0 =
        uint256(keccak256("PriceUpdated(uint256,uint256)"));

    uint64 private constant CALLBACK_GAS_LIMIT = 1000000;

    address public immutable owner;
    uint256 public immutable originChainId;
    uint256 public immutable destinationChainId;
    address public immutable feed;

    /// @notice USD stop price, scaled by 1e8 like the feed.
    uint256 public stopPrice;

    /// @notice Callback recipient (the StopLossVault) on the destination chain.
    address public recipient;

    /// @notice Latched once the stop-loss has fired; `rearm()` resets it.
    bool public triggered;

    /// @notice Last price observed from the feed.
    uint256 public lastPrice;

    /// @notice How many price events this contract has reacted to.
    uint256 public reactions;

    event Observed(uint256 price, bool atOrBelowStop);
    event Triggered(uint256 price, uint256 stopPrice);
    event RecipientSet(address recipient);
    event StopPriceSet(uint256 stopPrice);
    event Rearmed();

    modifier onlyOwner() {
        require(msg.sender == owner, "StopLossReactive: not owner");
        _;
    }

    constructor(
        uint256 originChainId_,
        uint256 destinationChainId_,
        address feed_,
        uint256 stopPrice_
    ) payable {
        owner = msg.sender;
        originChainId = originChainId_;
        destinationChainId = destinationChainId_;
        feed = feed_;
        stopPrice = stopPrice_;

        SYSTEM.subscribe(
            originChainId_,
            feed_,
            PRICE_UPDATED_TOPIC0,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE
        );
    }

    function setRecipient(address recipient_) external onlyOwner {
        recipient = recipient_;
        emit RecipientSet(recipient_);
    }

    function setStopPrice(uint256 stopPrice_) external onlyOwner {
        stopPrice = stopPrice_;
        emit StopPriceSet(stopPrice_);
    }

    /// @notice Reset the trigger latch so the guardian can protect a new position.
    function rearm() external onlyOwner {
        triggered = false;
        emit Rearmed();
    }

    /// @notice Settles any outstanding debt to the system contract from this
    ///         contract's own balance (anyone may call; funds only ever flow
    ///         from this contract to the system contract).
    function coverDebt() external {
        _coverDebt();
    }

    /// @inheritdoc IReactive
    function react(LogRecord memory log_) external onlySystem {
        if (log_.topic0 != PRICE_UPDATED_TOPIC0) {
            return; // Not our event: fall through and cost nothing extra.
        }

        uint256 price = abi.decode(log_.data, (uint256));
        lastPrice = price;
        reactions += 1;

        bool atOrBelowStop = price <= stopPrice;
        emit Observed(price, atOrBelowStop);

        if (!triggered && atOrBelowStop && recipient != address(0)) {
            triggered = true;

            bytes memory payload = abi.encodeWithSignature(
                "executeStopLoss(address,uint256)",
                address(0), // placeholder: the network overwrites this with this contract's address
                price
            );

            SYSTEM.requestCallbackV_1_0(
                ISystemContract.CallbackConfiguration_V_1_0({
                    chainId: destinationChainId,
                    recipient: recipient,
                    gasLimit: CALLBACK_GAS_LIMIT,
                    payload: payload
                })
            );

            emit Triggered(price, stopPrice);
        }
    }
}
