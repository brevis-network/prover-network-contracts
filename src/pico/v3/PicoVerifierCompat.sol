// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// Verifies Pico 3.x proofs (gnark Groth16 over the wrap circuit, 12 words) through the 8-word
/// interface existing callers use, and also exposes the native 3.x interface:
///   1. BrevisMarket.submitProof (Base) calls verifyPicoProof(bytes32 riscvVkey, bytes32 publicValuesHash,
///      uint256[8]), selector 0xf39751a8.
///   2. SimpleBrevisRequest (BSC) calls verifyPicoProof(bytes32 riscvVkey, bytes publicValues, uint256[8]),
///      selector 0xee87de37, and leaves hashing the public values to the verifier.
///   3. Pico 3.x's own verifyPicoProof(bytes32, bytes, uint256[12]), selector 0xa7367759.
/// The 8-word form is the gnark verifier's compressed proof: A, B and C compressed into 4 words, the
/// Pedersen commitment into 1 word and its proof of knowledge into 1 word, 6 words in all. The last
/// 2 words must be 0.
/// Deployments are listed in README.md next to this file.
interface IGroth16Verifier {
    function verifyProof(
        uint256[8] calldata proof,
        uint256[2] calldata commitments,
        uint256[2] calldata commitmentPok,
        uint256[2] calldata input
    ) external view;

    function verifyCompressedProof(
        uint256[4] calldata compressedProof,
        uint256[1] calldata compressedCommitments,
        uint256 compressedCommitmentPok,
        uint256[2] calldata input
    ) external view;
}

contract PicoVerifierCompat {
    error NonZeroPadding();

    IGroth16Verifier public immutable groth16;

    constructor(IGroth16Verifier _groth16) {
        groth16 = _groth16;
    }

    /// The wrap circuit's second public input: the SHA-256 of the public values with the top 3 bits
    /// cleared, so that it fits in a BN254 scalar. The same hash as PicoVerifier.sha256PublicValues,
    /// and the market's publicValuesDigest.
    function hashPublicValues(bytes calldata publicValues) public pure returns (bytes32) {
        return sha256(publicValues) & bytes32(uint256((1 << 253) - 1));
    }

    /// 1. BrevisMarket: the digest is passed in.
    function verifyPicoProof(bytes32 riscvVkey, bytes32 publicValuesHash, uint256[8] calldata proof) public view {
        _verify8(riscvVkey, publicValuesHash, proof);
    }

    /// 2. SimpleBrevisRequest (BSC): the raw public values are passed in.
    function verifyPicoProof(bytes32 riscvVkey, bytes calldata publicValues, uint256[8] calldata proof) external view {
        _verify8(riscvVkey, hashPublicValues(publicValues), proof);
    }

    /// 3. Pico 3.x native: 12 words, uncompressed.
    function verifyPicoProof(bytes32 riscvVkey, bytes calldata publicValues, uint256[12] calldata proof) external view {
        uint256[8] memory g;
        for (uint256 i = 0; i < 8; i++) {
            g[i] = proof[i];
        }
        groth16.verifyProof(
            g,
            [proof[8], proof[9]],
            [proof[10], proof[11]],
            [uint256(riscvVkey), uint256(hashPublicValues(publicValues))]
        );
    }

    function _verify8(bytes32 riscvVkey, bytes32 publicValuesHash, uint256[8] calldata proof) internal view {
        if (proof[6] != 0 || proof[7] != 0) revert NonZeroPadding();
        groth16.verifyCompressedProof(
            [proof[0], proof[1], proof[2], proof[3]],
            [proof[4]],
            proof[5],
            [uint256(riscvVkey), uint256(publicValuesHash)]
        );
    }
}
