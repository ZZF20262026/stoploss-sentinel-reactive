// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { IPayable } from "@reactive/src/interfaces/IPayable.sol";

/// @notice Test double for the destination-chain callback proxy. In tests the
///         proxy's role in callback delivery is played by pranking this
///         contract's address; only its `debt()` behaviour is needed here.
contract MockCallbackProxy is IPayable {
    function debt(address) external pure override returns (uint256) {
        return 0;
    }

    receive() external payable {}
}
