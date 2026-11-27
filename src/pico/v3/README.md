# Pico 3.x verifier

- `Groth16Verifier.sol`: the Groth16 verifier gnark exports for the Pico 3.2.0 wrap circuit, kept byte
  for byte as exported (sha256 `7d32e094f198103fc8d4…`). Proofs are 12 words; the public inputs are
  the program's vkey hash and the public values digest.
- `PicoVerifierCompat.sol`: accepts the gnark compressed proof as the 8 words the existing callers
  pass (`IPicoVerifier`'s two `verifyPicoProof` functions), and also the native 12-word form.

The version-0 verifier (`../PicoVerifier.sol`) checks proofs of the previous Pico version.

## Deployments (2026-11-25)

Compiled with solc 0.8.33, optimizer 200 runs, default EVM version. The deployed adapter's source
differs from this file only in comments.

| Chain | Contract | Address | Deployment tx |
|---|---|---|---|
| Base | Groth16 verifier | `0x94A4Ff92A90e386c01effc602E07eEb203047b0d` | `0xe66eb5e6393980f18bf50f4c0ba3396891b96dc68d8adb05471acf26d24a1967` |
| Base | PicoVerifierCompat (`groth16` = above) | `0xD2cDD1D422E8c418A99be7Ac8D866B690540fb64` | `0xd8251ec6ca118709b7474f2a0e97b3d8aff9175b2f4dfdff42db69f0b671102d` |
| BSC | Groth16 verifier | `0xc1e2f3197d3BF70f712Df0712C32834cF766586b` | `0x068b9bf02e733191b885d96cbe64e530a6682bcacb59c808a4e0edd2f538a007` |
| BSC | PicoVerifierCompat (`groth16` = above) | `0xD2cDD1D422E8c418A99be7Ac8D866B690540fb64` | `0xa48811d39ddf32e98b145d2e8049dab73f9360c2c36eca714a79f36f173aade3` |

The adapter has the same address on both chains; each instance points at its own chain's verifier.

- Base: BrevisMarket `0xcCec2a9FE35b6B5F23bBF303A4e14e5895DeA127` registered the adapter as market
  version 1 on 2026-11-27 (`setPicoVerifier(1, 0xD2cD…fb64)`, tx
  `0x3bcdd17bf0516ceee798356e93f6137a4be7869008b673940b647feb04b79391`).
- BSC: the viphook SimpleBrevisRequest uses the adapter as its Pico verifier.
