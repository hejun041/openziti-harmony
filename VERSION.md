# Build Manifest

- Package version: `1.16.0-ohos.1`
- Build date: `2026-05-28`
- OpenZiti SDK C source: `openziti/ziti-sdk-c@083aba894ae04c665d023a0f7714c5a464358b0f`
- tlsuv source: `openziti/tlsuv@1b8de83fa9382a155f13ca74ad2c556d9bbf37a7`
- HarmonyOS/OpenHarmony platform level: `12`
- TLS backend: `mbedtls`

## Prebuilt Artifacts

| ABI | Target | Path | SHA-256 |
| --- | --- | --- | --- |
| `arm64-v8a` | real device | `prebuilt/arm64-v8a/lib/arm64-v8a/libziti.so` | `E0A2095A1BDAD2D2C0C34BC64D8E72358FF2057652E87DE0D75D1CE12409B55D` |
| `x86_64` | emulator | `prebuilt/x86_64/lib/x86_64/libziti.so` | `B5DBCF9E34B810B128823B9E9FF46E5FB82B7F58E4C3B6D37A9E9EF10785653E` |

## Local Harmony Patches

- tlsuv mbedTLS verification patch: accept the enrollment JWT pinned certificate when the SDK-level verification callback succeeds.
- tlsuv CA parse patch: parse non-null-terminated CA buffers safely with mbedTLS.
- ziti enrollment controller fallback patch: include all controller URLs from the JWT `ctrls` list, not only the primary controller URL.
