// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import {Verifier as Groth16VerifierV3} from "../../src/pico/v3/Groth16Verifier.sol";
import {IGroth16Verifier, PicoVerifierCompat} from "../../src/pico/v3/PicoVerifierCompat.sol";

contract PicoVerifierCompatTest is Test {
    PicoVerifierCompat internal compat;

    struct Case {
        bytes32 vk;
        bytes32 digest;
        bytes publicValues;
        uint256[8] proof;
    }

    function setUp() public {
        compat = new PicoVerifierCompat(IGroth16Verifier(address(new Groth16VerifierV3())));
    }

    /// Fibonacci (pico's fib example), proved with Pico 3.2.0 under the deployed keys.
    function fib() internal pure returns (Case memory c) {
        c.vk = 0x0080bebfd15ab4d950e106a51e0c49f809355bdcdc4d8e189bb043d9fa1f1736;
        c.digest = 0x04493d44b2efbac210ab923746a19e0fe379768ccfc6631e6f45e504d21c7313;
        c.publicValues =
            hex"00000000000000000000000000000000000000000000000000000000000186a00000000000000000000000000000000000000000000000000000000034164a7b00000000000000000000000000000000000000000000000000000000287ebc5d";
        c.proof = [
            0x5808e073d7adc18b4c41017e9f755953085f00c47996d7e1c2f8ad356f5efb89,
            0x1b2036770e59c7da847fec8e52dc874d5a2e6ccabd0e24868402fb33829601f5,
            0x687c7b3b809baf4dc88d900f8099df3f849090bd515c20d08e6d22da23e37ffe,
            0x0c2328f997872647b137f037e53d5f5a1fa34a09191bd87cf41ad87a5cb49208,
            0x0fb8420a48cf9e6abd66f7453d9870db9887b5d19a9b2e21f0a337ce2f1da324,
            0x0d9ea3eb94b579962a905a010afbedf2f33dad7fb527484d6605757fe3c7e4a3,
            uint256(0),
            uint256(0)
        ];
    }

    /// A trading-volume proof settled on Base mainnet: request
    /// 0x80bbf23e47a8e95c86b4a409d3239046886ae613fafc448d77362a69128cc0a6, submitProof tx
    /// 0xf81502bfd4c9c813f80719100f1eaf2966adce7e8496eeff851a2e7d068e5fc7 (2026-11-27).
    function tradingVolume() internal pure returns (Case memory c) {
        c.vk = 0x0017115b14c8bf7d7555ffdc1f3a039c5f28fd7c52ea29bfbc1b7bed72e4cab5;
        c.digest = 0x034f658eb2bbaaf76c811d8c4904763309357729b17b123da9a51d080add48cd;
        c.publicValues =
            hex"1400000000000000ef1c6e67703c7bd7107eed8303fbe6ec2554bf6b640000000000000080c3c901000000002000000000000000000000000000000000000000000000000000000000000000000000002b369f3f20000000000000000387ebcea38bd7639961be0ef174ad1a00c43efed7611a068215d6ded17e34fc";
        c.proof = [
            0x2a4df37f67041d039d7807b39bc48a36cedf5efe20b682ab4d0d03cd5c68ba0c,
            0x2541afdc38dcdd51073996f09e917082fd178ce6c646c9ff9b2127a6bfbeb8c3,
            0x970a0f2d6bbd8a5460544214dd97213373a542d2a86efd8bd44ed074a86f98a5,
            0x297c7e975d7eb24e4cd4faa7d72d3af5ef9627def5bca4dffdc0915ceb3e038d,
            0x43df410572062d5c0b27e83a27936b12f2e429f828fe35fe9d94e36791e581bd,
            0x25b6125698c5abf44dd9fa8e43e77d38418b6acc8c26e5e4d91fcea12afcdc2f,
            uint256(0),
            uint256(0)
        ];
    }

    /// The same trading-volume statement proved under a different (test) Groth16 setup.
    function otherKeys() internal pure returns (Case memory c) {
        c = tradingVolume();
        c.proof = [
            0x12b0eb8777326cc1a8809d1a0accac1e9167c435d169f37be28449f85cf498a1,
            0x1f37d2985910ebfcd39444c94a2d316ec1b88f3c2063a5d94345fa5311693bfb,
            0x2b0ef9ad2c387b241dcc137b011684e3646b6672cd752aa62e0e49af426c855a,
            0x14dd09d9623072096b35cbf1c7594de1dd8d4e678c93c9498dadc5d22a21e51c,
            0x1f0153674ab174a9df186364a9f142f8362daba1d01b24559eaf4d2a45f52a85,
            0x416f86380ea25aecd98f976d868a38941fa22403fd8055434318f7201b3f0174,
            uint256(0),
            uint256(0)
        ];
    }

    function test_HashPublicValues() public view {
        Case memory f = fib();
        Case memory t = tradingVolume();
        assertEq(compat.hashPublicValues(f.publicValues), f.digest);
        assertEq(compat.hashPublicValues(t.publicValues), t.digest);
    }

    function test_VerifiesWithDigest() public view {
        Case memory f = fib();
        compat.verifyPicoProof(f.vk, f.digest, f.proof);
        Case memory t = tradingVolume();
        compat.verifyPicoProof(t.vk, t.digest, t.proof);
    }

    function test_VerifiesWithPublicValues() public view {
        Case memory f = fib();
        compat.verifyPicoProof(f.vk, f.publicValues, f.proof);
        Case memory t = tradingVolume();
        compat.verifyPicoProof(t.vk, t.publicValues, t.proof);
    }

    function test_RevertsOnWrongVk() public {
        Case memory t = tradingVolume();
        vm.expectRevert();
        compat.verifyPicoProof(bytes32(uint256(t.vk) ^ 1), t.digest, t.proof);
    }

    function test_RevertsOnWrongDigest() public {
        Case memory t = tradingVolume();
        vm.expectRevert();
        compat.verifyPicoProof(t.vk, bytes32(uint256(t.digest) ^ 1), t.proof);
    }

    function test_RevertsOnWrongPublicValues() public {
        Case memory t = tradingVolume();
        t.publicValues[0] = 0x15;
        vm.expectRevert();
        compat.verifyPicoProof(t.vk, t.publicValues, t.proof);
    }

    function test_RevertsOnNonZeroPadding() public {
        Case memory t = tradingVolume();
        t.proof[7] = 1;
        vm.expectRevert(PicoVerifierCompat.NonZeroPadding.selector);
        compat.verifyPicoProof(t.vk, t.digest, t.proof);
    }

    function test_RevertsOnProofUnderOtherKeys() public {
        Case memory o = otherKeys();
        vm.expectRevert();
        compat.verifyPicoProof(o.vk, o.digest, o.proof);
    }
}
