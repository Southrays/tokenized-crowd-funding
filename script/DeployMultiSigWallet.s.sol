//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {MultiSigWallet} from "../src/multi-sig-funds-distribution/MultiSigWallet.sol";

contract DeployMultiSigWallet is Script {
        address[] s_ownersList = [
            0xd8149f39f9d9228cD831efbC408F79F6ae939044,
            0x2000000000000000000000000000000000000001,
            0x3000000000000000000000000000000000000002,
            0x3000000000000000000000000000000000000003,
            0x3000000000000000000000000000000000000004
        ];
    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerKey);
        MultiSigWallet multiSigWallet = new MultiSigWallet(s_ownersList);
        vm.stopBroadcast();

        console.log("Contract address:", address(multiSigWallet));
    }
}