# OpenZiti HarmonyOS Prebuilt

Prebuilt `libziti.so` and headers for using the OpenZiti C SDK in HarmonyOS/OpenHarmony native modules.

This repository is intended for application projects that want to consume a ready-to-use HarmonyOS build instead of cross-compiling `openziti/ziti-sdk-c` locally.

## Artifacts

| ABI | Use case | Library |
| --- | --- | --- |
| `arm64-v8a` | HarmonyOS real devices | `prebuilt/arm64-v8a/lib/arm64-v8a/libziti.so` |
| `x86_64` | HarmonyOS emulator | `prebuilt/x86_64/lib/x86_64/libziti.so` |

Headers are under:

- `prebuilt/arm64-v8a/includes`
- `prebuilt/x86_64/includes`

See `VERSION.md` for source commits and SHA-256 checksums.

## Use In A HarmonyOS CMake Module

Choose the ABI-specific prebuilt root in your own CMake configuration, then link `libziti.so`.

```cmake
set(ZITI_SDK_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/ziti-sdk-c")

target_include_directories(your_native_module PRIVATE
    "${ZITI_SDK_ROOT}/includes"
)

target_link_libraries(your_native_module PUBLIC
    "${ZITI_SDK_ROOT}/lib/${OHOS_ARCH}/libziti.so"
)
```

For emulator builds, use `prebuilt/x86_64`. Do not package `x86_64` libraries into real-device release builds.

## Rebuild

Requirements:

- DevEco Studio with OpenHarmony native SDK.
- vcpkg.
- Git.
- Windows PowerShell on Windows, or PowerShell Core `pwsh` on macOS/Linux.

Build both ABIs:

```bash
npm run build
```

Build only real-device `arm64-v8a`:

```bash
npm run build:device
```

Build only emulator `x86_64`:

```bash
npm run build:emulator
```

If GitHub access needs a proxy:

```powershell
$env:HTTP_PROXY="http://127.0.0.1:7897"
$env:HTTPS_PROXY="http://127.0.0.1:7897"
npm run build
```

The rebuild script writes temporary source, vcpkg, and SDK mirror data into `.build/`. Final outputs are written back to `prebuilt/`.

## Source And License

Built from:

- `openziti/ziti-sdk-c@083aba894ae04c665d023a0f7714c5a464358b0f`
- `openziti/tlsuv@1b8de83fa9382a155f13ca74ad2c556d9bbf37a7`

License files are included in `licenses/`.
