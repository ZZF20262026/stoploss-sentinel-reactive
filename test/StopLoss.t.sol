// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { Test } from "forge-std/Test.sol";
import { IReactive } from "@reactive/src/interfaces/IReactive.sol";
import { IPayable } from "@reactive/src/interfaces/IPayable.sol";
import { AbstractPayer } from "@reactive/src/base/AbstractPayer.sol";
import { AbstractCallback } from "@reactive/src/base/AbstractCallback.sol";

import { MockToken } from "../src/MockToken.sol";
import { PriceFeed } from "../src/PriceFeed.sol";
import { StopLossReactive } from "../src/StopLossReactive.sol";
import { StopLossVault } from "../src/StopLossVault.sol";
import { MockSystemContract } from "./mocks/MockSystemContract.sol";
import { MockCallbackProxy } from "./mocks/MockCallbackProxy.sol";

contract StopLossTest is Test {
    address payable internal constant SYSTEM_ADDR =
        payable(0x8888888888888888888888888888888888888888);
    uint256 internal constant SEPOLIA = 11155111;

    uint256 internal constant PRICE_TOPIC0 = uint256(keccak256("PriceUpdated(uint256,uint256)"));

    // Prices are USD scaled by 1e8.
    uint256 internal constant START_PRICE = 300_000_000_000; // $3,000
    uint256 internal constant STOP_PRICE = 250_000_000_000; // $2,500
    uint256 internal constant DIP_PRICE = 280_000_000_000; // $2,800 (above stop)
    uint256 internal constant CRASH_PRICE = 240_000_000_000; // $2,400 (below stop)

    MockSystemContract internal sys;
    MockCallbackProxy internal proxy;
    MockToken internal asset;
    MockToken internal stable;
    PriceFeed internal feed;
    StopLossReactive internal reactive;
    StopLossVault internal vault;

    address internal beneficiary = address(0xB0B);

    function setUp() public {
        // Etch the mock system contract onto the real system address.
        sys = new MockSystemContract();
        vm.etch(SYSTEM_ADDR, address(sys).code);
        sys = MockSystemContract(SYSTEM_ADDR);

        proxy = new MockCallbackProxy();
        asset = new MockToken("Mock Ether", "mETH");
        stable = new MockToken("Mock USD", "mUSD");
        feed = new PriceFeed(START_PRICE);

        reactive = new StopLossReactive{ value: 1 ether }(SEPOLIA, SEPOLIA, address(feed), STOP_PRICE);
        vault = new StopLossVault{ value: 1 ether }(
            IPayable(payable(address(proxy))), address(reactive), asset, stable, beneficiary
        );
        reactive.setRecipient(address(vault));

        // Position: 10 mETH in the vault, backed by 1,000,000 mUSD of market liquidity.
        asset.mint(address(this), 10 ether);
        asset.approve(address(vault), 10 ether);
        vault.deposit(10 ether);
        stable.mint(address(vault), 1_000_000 ether);
    }

    function _priceLog(uint256 price) internal view returns (IReactive.LogRecord memory) {
        return IReactive.LogRecord({
            chainId: SEPOLIA,
            contractAddress: address(feed),
            topic0: PRICE_TOPIC0,
            topic1: 1,
            topic2: 0,
            topic3: 0,
            data: abi.encode(price),
            blockNumber: block.number,
            opCode: 2,
            blockHash: 0,
            txHash: 0,
            logIndex: 0
        });
    }

    function test_SubscribesOnDeploy() public view {
        assertEq(sys.subscriptions(), 1);
    }

    function test_PriceAboveStopDoesNothing() public {
        vm.prank(SYSTEM_ADDR);
        reactive.react(_priceLog(DIP_PRICE));

        assertEq(reactive.lastPrice(), DIP_PRICE);
        assertEq(reactive.reactions(), 1);
        assertFalse(reactive.triggered());
        assertEq(sys.callbackRequests(), 0);
    }

    function test_PriceAtStopTriggersCallbackRequest() public {
        vm.prank(SYSTEM_ADDR);
        reactive.react(_priceLog(STOP_PRICE));

        assertTrue(reactive.triggered());
        assertEq(sys.callbackRequests(), 1);
        assertEq(sys.lastCallbackChainId(), SEPOLIA);
        assertEq(sys.lastCallbackRecipient(), address(vault));
        assertEq(sys.lastCallbackGasLimit(), 1000000);

        bytes memory expectedPayload =
            abi.encodeWithSignature("executeStopLoss(address,uint256)", address(0), STOP_PRICE);
        assertEq(sys.lastCallbackPayload(), expectedPayload);
    }

    function test_TriggerLatchesUntilRearmed() public {
        vm.prank(SYSTEM_ADDR);
        reactive.react(_priceLog(CRASH_PRICE));
        vm.prank(SYSTEM_ADDR);
        reactive.react(_priceLog(CRASH_PRICE));
        assertEq(sys.callbackRequests(), 1);

        reactive.rearm();
        vm.prank(SYSTEM_ADDR);
        reactive.react(_priceLog(CRASH_PRICE));
        assertEq(sys.callbackRequests(), 2);
    }

    function test_FullLoopLiquidatesPosition() public {
        // 1. Crash event reaches the reactive contract.
        vm.prank(SYSTEM_ADDR);
        reactive.react(_priceLog(CRASH_PRICE));
        assertEq(sys.callbackRequests(), 1);

        // 2. The network delivers the callback through the proxy.
        vm.prank(address(proxy));
        vault.executeStopLoss(address(reactive), CRASH_PRICE);

        // 3. Position sold at $2,400: 10 mETH -> 24,000 mUSD to the beneficiary.
        assertTrue(vault.liquidated());
        assertEq(vault.liquidationPrice(), CRASH_PRICE);
        assertEq(vault.liquidatedAmount(), 10 ether);
        assertEq(vault.liquidationProceeds(), 24_000 ether);
        assertEq(asset.balanceOf(address(vault)), 0);
        assertEq(asset.balanceOf(vault.MARKET_SINK()), 10 ether);
        assertEq(stable.balanceOf(beneficiary), 24_000 ether);
        assertEq(stable.balanceOf(address(vault)), 1_000_000 ether - 24_000 ether);
    }

    function test_SecondLiquidationReverts() public {
        vm.prank(address(proxy));
        vault.executeStopLoss(address(reactive), CRASH_PRICE);

        vm.prank(address(proxy));
        vm.expectRevert(bytes("StopLossVault: already liquidated"));
        vault.executeStopLoss(address(reactive), CRASH_PRICE);
    }

    function test_CallbackFromNonProxyReverts() public {
        vm.expectRevert(
            abi.encodeWithSelector(
                AbstractPayer.NotAuthorized.selector, address(this), address(proxy)
            )
        );
        vault.executeStopLoss(address(reactive), CRASH_PRICE);
    }

    function test_CallbackWithWrongSenderReverts() public {
        vm.prank(address(proxy));
        vm.expectRevert(
            abi.encodeWithSelector(
                AbstractCallback.CallbackNotAuthorized.selector, address(0xBAD), address(reactive)
            )
        );
        vault.executeStopLoss(address(0xBAD), CRASH_PRICE);
    }

    function test_ReactFromNonSystemReverts() public {
        vm.expectRevert(
            abi.encodeWithSelector(
                AbstractPayer.NotAuthorized.selector, address(this), SYSTEM_ADDR
            )
        );
        reactive.react(_priceLog(CRASH_PRICE));
    }

    function test_UnrelatedEventIgnored() public {
        IReactive.LogRecord memory log = _priceLog(CRASH_PRICE);
        log.topic0 = uint256(keccak256("SomethingElse(uint256)"));

        vm.prank(SYSTEM_ADDR);
        reactive.react(log);

        assertEq(reactive.reactions(), 0);
        assertEq(sys.callbackRequests(), 0);
    }

    function test_FeedEmitsSubscribedEvent() public {
        vm.expectEmit(true, false, false, true, address(feed));
        emit PriceFeed.PriceUpdated(1, DIP_PRICE);
        feed.setPrice(DIP_PRICE);
        assertEq(feed.price(), DIP_PRICE);
    }
}
