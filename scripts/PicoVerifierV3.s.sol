// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../lib/forge-std/src/Script.sol";
import {Verifier as Groth16VerifierV3} from "../src/pico/v3/Groth16Verifier.sol";
import {IGroth16Verifier, PicoVerifierCompat} from "../src/pico/v3/PicoVerifierCompat.sol";

// Deploys the Pico 3.x Groth16 verifier and the 8-word adapter in front of it. Register the adapter
// as a market version with BrevisMarket.setPicoVerifier(version, adapter) (owner only).
// usage: forge script scripts/PicoVerifierV3.s.sol --rpc-url $RPC_URL --broadcast --verify -vv

contract DeployPicoVerifierV3 is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        Groth16VerifierV3 verifier = new Groth16VerifierV3();
        PicoVerifierCompat compat = new PicoVerifierCompat(IGroth16Verifier(address(verifier)));
        console.log("Pico 3.x Groth16 verifier deployed at ", address(verifier));
        console.log("PicoVerifierCompat deployed at ", address(compat));
        vm.stopBroadcast();
    }
}
