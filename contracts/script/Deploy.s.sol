// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/WisdomMarket.sol";

contract DeployScript is Script {
    function setUp() public {}

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        WisdomMarket market = new WisdomMarket();
        
        console.log("WisdomMarket deployed to:", address(market));
        console.log("Total quotes available:", market.getTotalQuotes());
        
        vm.stopBroadcast();
    }
}