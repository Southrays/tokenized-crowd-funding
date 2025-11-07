//SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {TokenizedCrowdFunding} from "../src/TokenizedCrowdFunding.sol";

contract DeployTokenizedCrowdFunding is Script {
        address tokenAddress = 0x1739eeB518e869DC2Ef68Fe2c03A294D3B40278f;
        address fundsDistributionWallet = 0x574E6544Cd695fB7C60E780097268EE5E9033A1D;
        
    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerKey);
        TokenizedCrowdFunding tokenizedCrowdFunding = new TokenizedCrowdFunding(tokenAddress, fundsDistributionWallet);
        vm.stopBroadcast();

        console.log("Contract address:", address(tokenizedCrowdFunding));
    }
}