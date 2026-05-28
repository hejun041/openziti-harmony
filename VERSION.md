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
| `arm64-v8a` | real device | `prebuilt/arm64-v8a/lib/arm64-v8a/libziti.so` | `26C31ED42EEDB35CEC87B689C533462A2435F4ED12C637740FB63DE95ADBDA56` |
| `x86_64` | emulator | `prebuilt/x86_64/lib/x86_64/libziti.so` | `D5B79C05BAE0D5D946211EF6A4C44B921CFDE3D6DDAD8B51BE281B48EB3BC774` |

## Local Harmony Patches

- tlsuv mbedTLS verification patch: accept the enrollment JWT pinned certificate when the SDK-level verification callback succeeds.
- tlsuv CA parse patch: parse non-null-terminated CA buffers safely with mbedTLS.
- ziti enrollment controller fallback patch: include all controller URLs from the JWT `ctrls` list, not only the primary controller URL.
- ziti enrollment controller URL normalization patch: convert JWT `tls:host:port` controller values to `https://host:port` before passing them to tlsuv.
