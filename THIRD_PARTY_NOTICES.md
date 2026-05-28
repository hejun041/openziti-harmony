# Third-Party Notices

This repository contains prebuilt OpenZiti C SDK artifacts for HarmonyOS/OpenHarmony.

Included source projects:

- `openziti/ziti-sdk-c`: Apache License 2.0. See `licenses/ziti-sdk-c-Apache-2.0.txt`.
- `openziti/tlsuv`: MIT License. See `licenses/tlsuv-MIT.txt`.

The binaries are built with vcpkg dependencies including json-c, libsodium,
libuv, llhttp, mbedTLS, protobuf-c, stc, and zlib. Their package metadata is
resolved by vcpkg during rebuild. If you redistribute modified binaries, keep
the corresponding upstream notices required by those packages.
