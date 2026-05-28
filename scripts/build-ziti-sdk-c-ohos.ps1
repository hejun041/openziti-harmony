param(
    [string]$SdkRoot = "",
    [ValidateSet("arm64-v8a", "x86_64")]
    [string]$Arch = "arm64-v8a",
    [int]$PlatformLevel = 12,
    [string]$VcpkgRoot = "",
    [string]$InstallRoot = "",
    [string]$ZitiRef = "083aba894ae04c665d023a0f7714c5a464358b0f",
    [string]$TlsuvRef = "1b8de83fa9382a155f13ca74ad2c556d9bbf37a7",
    [string]$Proxy = ""
)

$ErrorActionPreference = "Stop"

function Test-IsWindows {
    return [System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform([System.Runtime.InteropServices.OSPlatform]::Windows)
}

function Test-IsMacOS {
    return [System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform([System.Runtime.InteropServices.OSPlatform]::OSX)
}

function Get-ExecutableName {
    param([string]$Name)

    if (Test-IsWindows) {
        return "$Name.exe"
    }
    return $Name
}

function Resolve-FirstExistingPath {
    param([string[]]$Candidates)

    foreach ($Candidate in $Candidates) {
        if (![string]::IsNullOrWhiteSpace($Candidate) -and (Test-Path -LiteralPath $Candidate)) {
            return (Resolve-Path -LiteralPath $Candidate).Path
        }
    }
    return ""
}

function Resolve-DevEcoSdkRoot {
    param([string]$ConfiguredSdkRoot)

    $Candidates = @()
    if (![string]::IsNullOrWhiteSpace($ConfiguredSdkRoot)) {
        $Candidates += $ConfiguredSdkRoot
    }
    foreach ($EnvName in @("DEVECO_SDK_HOME", "HOS_SDK_HOME", "OHOS_HOME", "OHOS_SDK_HOME")) {
        $EnvValue = [Environment]::GetEnvironmentVariable($EnvName)
        if (![string]::IsNullOrWhiteSpace($EnvValue)) {
            $Candidates += $EnvValue
            $Candidates += (Join-Path $EnvValue "default/openharmony")
        }
    }
    if (Test-IsWindows) {
        $Candidates += @(
            "D:\Program Files\Huawei\DevEco Studio4\sdk\default\openharmony",
            "C:\Program Files\Huawei\DevEco Studio4\sdk\default\openharmony"
        )
    } elseif (Test-IsMacOS) {
        $Candidates += @(
            "/Applications/DevEco-Studio.app/Contents/sdk/default/openharmony",
            "/Applications/DevEco Studio.app/Contents/sdk/default/openharmony"
        )
    }

    $Resolved = Resolve-FirstExistingPath $Candidates
    if ([string]::IsNullOrWhiteSpace($Resolved)) {
        throw "DevEco OpenHarmony SDK not found. Pass -SdkRoot or set DEVECO_SDK_HOME/OHOS_SDK_HOME."
    }
    return $Resolved
}

function Resolve-VcpkgRoot {
    param([string]$ConfiguredVcpkgRoot)

    $Candidates = @()
    if (![string]::IsNullOrWhiteSpace($ConfiguredVcpkgRoot)) {
        $Candidates += $ConfiguredVcpkgRoot
    }
    if ($env:VCPKG_ROOT) {
        $Candidates += $env:VCPKG_ROOT
    }
    if (Test-IsWindows) {
        $Candidates += @(
            "D:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\vcpkg",
            "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\vcpkg"
        )
    } else {
        $Candidates += @(
            (Join-Path $HOME "vcpkg"),
            "/opt/vcpkg",
            "/usr/local/vcpkg"
        )
    }

    $Resolved = Resolve-FirstExistingPath $Candidates
    if ([string]::IsNullOrWhiteSpace($Resolved)) {
        throw "vcpkg root not found. Pass -VcpkgRoot or set VCPKG_ROOT."
    }
    return $Resolved
}

function Get-VcpkgHostTriplet {
    if (Test-IsWindows) {
        return "x64-windows"
    }
    if (Test-IsMacOS) {
        if ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture -eq [System.Runtime.InteropServices.Architecture]::Arm64) {
            return "arm64-osx"
        }
        return "x64-osx"
    }
    return "x64-linux"
}

function Get-ShortPath {
    param([string]$Path)

    $Resolved = (Resolve-Path -LiteralPath $Path).Path
    if (!(Test-IsWindows)) {
        return $Resolved
    }
    $Escaped = $Resolved -replace '"', '""'
    $Short = (& cmd.exe /c "for %I in (`"$Escaped`") do @echo %~sI").Trim()
    if ([string]::IsNullOrWhiteSpace($Short)) {
        return $Resolved
    }
    return $Short
}

function Invoke-Checked {
    param(
        [string]$FilePath,
        [string[]]$Arguments
    )
    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed with exit code ${LASTEXITCODE}: $FilePath $($Arguments -join ' ')"
    }
}

function Ensure-SdkNativeMirror {
    param(
        [string]$SdkRoot,
        [string]$SdkNativeLink
    )

    $ToolchainPath = Join-Path (Join-Path (Join-Path $SdkNativeLink "build") "cmake") "ohos.toolchain.cmake"
    if (Test-Path -LiteralPath $ToolchainPath) {
        return (Resolve-Path -LiteralPath $SdkNativeLink).Path
    }

    $SourceNative = Join-Path $SdkRoot "native"
    $SourceToolchainPath = Join-Path (Join-Path (Join-Path $SourceNative "build") "cmake") "ohos.toolchain.cmake"
    if (!(Test-Path -LiteralPath $SourceToolchainPath)) {
        throw "OpenHarmony native SDK not found: $SourceNative"
    }

    New-Item -ItemType Directory -Force -Path $SdkNativeLink | Out-Null
    foreach ($Name in @("build", "build-tools", "llvm", "sysroot", "nativeapi_syscap_config.json", "ndk_system_capability.json", "oh-uni-package.json")) {
        $Source = Join-Path $SourceNative $Name
        if (Test-Path -LiteralPath $Source) {
            Copy-Item -LiteralPath $Source -Destination $SdkNativeLink -Recurse -Force
        }
    }

    return (Resolve-Path -LiteralPath $SdkNativeLink).Path
}

$RepoRoot = Resolve-Path (Join-Path (Join-Path $PSScriptRoot "..") "..")
$SdkRoot = Resolve-DevEcoSdkRoot $SdkRoot
$VcpkgRoot = Resolve-VcpkgRoot $VcpkgRoot
$SdkNativeLink = Join-Path $PSScriptRoot "ohos-sdk-native"
$SdkNative = Ensure-SdkNativeMirror $SdkRoot $SdkNativeLink
$CMake = Join-Path $SdkNative (Join-Path "build-tools/cmake/bin" (Get-ExecutableName "cmake"))
$Ninja = Join-Path $SdkNative (Join-Path "build-tools/cmake/bin" (Get-ExecutableName "ninja"))
$Vcpkg = Join-Path $VcpkgRoot (Get-ExecutableName "vcpkg")
$HostTriplet = Get-VcpkgHostTriplet
$VsCMakeBin = ""
if (Test-IsWindows) {
    $VsBuildToolsRoot = Split-Path (Split-Path $VcpkgRoot -Parent) -Parent
    $VsCMakeBin = Join-Path (Join-Path (Join-Path (Join-Path (Join-Path (Join-Path $VsBuildToolsRoot "Common7") "IDE") "CommonExtensions") "Microsoft") "CMake") "CMake/bin"
}
$VcpkgDownloads = Join-Path $PSScriptRoot ".vcpkg-downloads"
$VcpkgBinaryCache = Join-Path $PSScriptRoot ".vcpkg-binary-cache"
$VcpkgArchives = Join-Path $PSScriptRoot ".vcpkg-archives"
$ZitiSource = Join-Path $PSScriptRoot "ziti-sdk-c"
$TlsuvSource = Join-Path $PSScriptRoot "tlsuv"
$OverlayCommon = Join-Path (Join-Path $PSScriptRoot "vcpkg-overlays") "common"
$OverlayLinux = Join-Path (Join-Path $PSScriptRoot "vcpkg-overlays") "linux"
$ArchSettings = @{
    "arm64-v8a" = @{
        BuildName = "arm64"
        Triplet = "arm64-ohos"
        DefaultInstallRoot = "oh/entry/src/main/cpp/OpenZitiH5/ziti-sdk-c"
    }
    "x86_64" = @{
        BuildName = "x86_64"
        Triplet = "x64-ohos"
        DefaultInstallRoot = "oh/entry/src/main/cpp/OpenZitiH5/ziti-sdk-c-emulator"
    }
}
$ArchConfig = $ArchSettings[$Arch]
$TargetTriplet = $ArchConfig["Triplet"]
if ([string]::IsNullOrWhiteSpace($InstallRoot)) {
    $InstallRoot = $ArchConfig["DefaultInstallRoot"]
}
$BuildRoot = Join-Path $ZitiSource "build-ohos-$($ArchConfig["BuildName"])-vcpkg"
$TripletDir = Join-Path $PSScriptRoot "openharmony-triplets"
$InstallPath = Join-Path $RepoRoot $InstallRoot
$VcpkgInstalled = Join-Path $BuildRoot "vcpkg_installed"
$TargetInstalled = Join-Path $VcpkgInstalled $TargetTriplet
$TargetPkgConfig = Join-Path (Join-Path $TargetInstalled "lib") "pkgconfig"
$TargetDebugPkgConfig = Join-Path (Join-Path (Join-Path $TargetInstalled "debug") "lib") "pkgconfig"

if (!(Test-Path -LiteralPath $SdkNative)) { throw "OpenHarmony native SDK not found: $SdkNative" }
if (!(Test-Path -LiteralPath $CMake)) { throw "CMake not found: $CMake" }
if (!(Test-Path -LiteralPath $Ninja)) { throw "Ninja not found: $Ninja" }
if (!(Test-Path -LiteralPath $Vcpkg)) { throw "vcpkg not found: $Vcpkg" }
if ((Test-IsWindows) -and !(Test-Path -LiteralPath (Join-Path $VsCMakeBin "cmake.exe"))) { throw "VS CMake not found: $VsCMakeBin" }
if (!(Test-Path -LiteralPath $OverlayCommon)) { throw "OpenZiti vcpkg common overlays not found: $OverlayCommon" }
if (!(Test-Path -LiteralPath $OverlayLinux)) { throw "OpenZiti vcpkg linux overlays not found: $OverlayLinux" }

$env:OHOS_SDK_NATIVE = $SdkNative
$env:VCPKG_ROOT = $VcpkgRoot
$env:VCPKG_DOWNLOADS = $VcpkgDownloads
$env:VCPKG_DEFAULT_BINARY_CACHE = $VcpkgBinaryCache
$env:VCPKG_DISABLE_METRICS = "1"
Remove-Item Env:VCPKG_FORCE_SYSTEM_BINARIES -ErrorAction SilentlyContinue
if (Test-IsWindows) {
    $env:LOCALAPPDATA = $PSScriptRoot
}
$ExtraPath = @((Split-Path $Ninja -Parent))
if (![string]::IsNullOrWhiteSpace($VsCMakeBin)) {
    $ExtraPath += $VsCMakeBin
}
$env:Path = ($ExtraPath + @($env:Path)) -join [IO.Path]::PathSeparator
$env:GIT_HTTP_VERSION = "HTTP/1.1"
$env:GIT_CONFIG_GLOBAL = Join-Path $PSScriptRoot ".gitconfig"
Remove-Item Env:GIT_CONFIG_NOSYSTEM -ErrorAction SilentlyContinue

if ([string]::IsNullOrWhiteSpace($Proxy) -and $env:HTTPS_PROXY) {
    $Proxy = $env:HTTPS_PROXY
} elseif ([string]::IsNullOrWhiteSpace($Proxy) -and $env:HTTP_PROXY) {
    $Proxy = $env:HTTP_PROXY
}

if ($Proxy) {
    $env:HTTP_PROXY = $Proxy
    $env:HTTPS_PROXY = $Proxy
    $env:ALL_PROXY = $Proxy
    $env:http_proxy = $Proxy
    $env:https_proxy = $Proxy
    $env:all_proxy = $Proxy
}

function Invoke-Git {
    param([string[]]$Arguments)

    Invoke-Checked (Get-ExecutableName "git") $Arguments
}

function Ensure-GitCheckout {
    param(
        [string]$Path,
        [string]$Url,
        [string]$Ref
    )

    if (!(Test-Path -LiteralPath (Join-Path $Path ".git"))) {
        New-Item -ItemType Directory -Force -Path (Split-Path $Path -Parent) | Out-Null
        Invoke-Git @("clone", $Url, $Path)
    }

    Invoke-Git @("-C", $Path, "config", "advice.detachedHead", "false")
    Invoke-Git @("-C", $Path, "fetch", "--tags", "--force", "origin", $Ref)
    Invoke-Git @("-C", $Path, "checkout", "--force", $Ref)
    Invoke-Git @("-C", $Path, "submodule", "update", "--init", "--recursive")
}

function Ensure-ZitiManifest {
    $ManifestPath = Join-Path $ZitiSource "vcpkg.json"
    if (!(Test-Path -LiteralPath $ManifestPath)) {
        throw "ziti-sdk-c vcpkg manifest not found: $ManifestPath"
    }

    $Manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
    $Dependencies = @($Manifest.dependencies)

    $HasMbedtls = $false
    $HasPkgconf = $false
    foreach ($Dependency in $Dependencies) {
        if ($Dependency -is [string]) {
            if ($Dependency -eq "mbedtls") { $HasMbedtls = $true }
        } elseif ($Dependency.name -eq "mbedtls") {
            $HasMbedtls = $true
        } elseif ($Dependency.name -eq "pkgconf") {
            $HasPkgconf = $true
            if ($Dependency.PSObject.Properties.Name -contains "platform") {
                $Dependency.PSObject.Properties.Remove("platform")
            }
            $Dependency.host = $true
        }
    }

    if (!$HasMbedtls) {
        $Dependencies = @($Dependencies[0..5]) + @("mbedtls") + @($Dependencies[6..($Dependencies.Count - 1)])
    }

    if (!$HasPkgconf) {
        $Pkgconf = [pscustomobject]@{
            name = "pkgconf"
            host = $true
        }
        $Dependencies += $Pkgconf
    }

    $Manifest.dependencies = $Dependencies
    $Json = $Manifest | ConvertTo-Json -Depth 20
    Set-Content -LiteralPath $ManifestPath -Value $Json -Encoding ascii
}

function Apply-TlsuvHarmonyPatches {
    $MbedtlsEngine = Join-Path (Join-Path (Join-Path $TlsuvSource "src") "mbedtls") "engine.c"
    if (!(Test-Path -LiteralPath $MbedtlsEngine)) {
        throw "tlsuv mbedTLS engine source not found: $MbedtlsEngine"
    }

    $Source = Get-Content -LiteralPath $MbedtlsEngine -Raw

    $VerifyReplacement = @"
            int rc = eng->cert_verify_f((tlsuv_certificate_t) &c, eng->verify_ctx);
            if (rc == 0) {
                /*
                 * OpenZiti enrollment pins the controller certificate through
                 * the enrollment JWT. When that application-level verification
                 * succeeds, accept the leaf certificate even if mbedTLS also
                 * reported CA or hostname verification flags.
                 */
                *flags = 0;
            } else {
                *flags |= MBEDTLS_X509_BADCERT_NOT_TRUSTED;
            }
"@

    $VerifyPattern = '(?s)int\s+rc\s*=\s*eng->cert_verify_f\(\(tlsuv_certificate_t\)\s*&c,\s*eng->verify_ctx\);\s*if\s*\(rc\s*==\s*0\)\s*\{\s*(?:/\*.*?\*/\s*)?(?:UM_LOG\(WARN,\s*"custom certificate verification accepted.*?\);\s*)?\*flags\s*(?:&=\s*~MBEDTLS_X509_BADCERT_NOT_TRUSTED|=\s*0);\s*\}\s*else\s*\{\s*(?:UM_LOG\(WARN,\s*"custom certificate verification rejected.*?\);\s*)?\*flags\s*\|=\s*MBEDTLS_X509_BADCERT_NOT_TRUSTED;\s*\}'
    $Patched = [regex]::Replace($Source, $VerifyPattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($Match) $VerifyReplacement }, 1)

    if ($Patched -eq $Source) {
        throw "Unable to apply tlsuv Harmony mbedTLS verification patch; expected block was not found."
    }

    $CaReplacement = @"
        size_t parse_len = cabuf_len;
        if (parse_len > 0 && cabuf[parse_len - 1] != '\0') {
            parse_len += 1;
        }
        int rc = parse_len > 0 ? mbedtls_x509_crt_parse(engine->ca, (const unsigned char *)cabuf, parse_len) : 0;
"@
    $CaPattern = 'int\s+rc\s*=\s*cabuf_len\s*>\s*0\s*\?\s*mbedtls_x509_crt_parse\(engine->ca,\s*\(const unsigned char \*\)cabuf,\s*cabuf_len\)\s*:\s*0;'
    $Patched = [regex]::Replace($Patched, $CaPattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($Match) $CaReplacement }, 1)

    if (!$Patched.Contains("size_t parse_len = cabuf_len;")) {
        throw "Unable to apply tlsuv Harmony mbedTLS CA bundle patch; expected block was not found."
    }

    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($MbedtlsEngine, $Patched, $Utf8NoBom)
}

function Apply-ZitiHarmonyPatches {
    $EnrollSourcePath = Join-Path (Join-Path $ZitiSource "library") "ziti_enroll.c"
    if (!(Test-Path -LiteralPath $EnrollSourcePath)) {
        throw "ziti enrollment source not found: $EnrollSourcePath"
    }

    $Source = Get-Content -LiteralPath $EnrollSourcePath -Raw
    $ControllerListReplacement = @"
    er->cfg.controller_url = strdup(er->enrollment.controller);
    model_list_append(&er->cfg.controllers, strdup(er->enrollment.controller));
    const char *controller_url;
    MODEL_LIST_FOREACH(controller_url, er->enrollment.controllers) {
        if (controller_url == NULL) {
            continue;
        }

        const char *normalized_controller_url = controller_url;
        char *owned_controller_url = NULL;
        if (strncmp(controller_url, "tls:", strlen("tls:")) == 0) {
            const char *tls_controller_host = controller_url + strlen("tls:");
            size_t url_len = strlen("https://") + strlen(tls_controller_host) + 1;
            owned_controller_url = malloc(url_len);
            if (owned_controller_url != NULL) {
                snprintf(owned_controller_url, url_len, "https://%s", tls_controller_host);
                normalized_controller_url = owned_controller_url;
            }
        }

        if (strcmp(normalized_controller_url, er->enrollment.controller) != 0) {
            model_list_append(&er->cfg.controllers, strdup(normalized_controller_url));
        }
        free(owned_controller_url);
    }
    ziti_ctrl_init(er->loop, &er->controller, &er->cfg.controllers, er->tls);
"@
    $ControllerListPattern = '(?s)er->cfg\.controller_url\s*=\s*strdup\(er->enrollment\.controller\);\s*model_list_append\(&er->cfg\.controllers,\s*strdup\(er->enrollment\.controller\)\);\s*(?:const char \*controller_url;\s*MODEL_LIST_FOREACH\(controller_url,\s*er->enrollment\.controllers\)\s*\{.*?\}\s*)?ziti_ctrl_init\(er->loop,\s*&er->controller,\s*&er->cfg\.controllers,\s*er->tls\);'
    $Patched = [regex]::Replace($Source, $ControllerListPattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($Match) $ControllerListReplacement }, 1)

    if ($Patched -eq $Source) {
        throw "Unable to apply OpenZiti Harmony controller fallback patch; expected enrollment controller block was not found."
    }

    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($EnrollSourcePath, $Patched, $Utf8NoBom)
}

$gitConfigLines = @(
    "[safe]",
    "`tdirectory = $($ZitiSource -replace '\\', '/')",
    "`tdirectory = $($TlsuvSource -replace '\\', '/')",
    "[http]",
    "`tsslBackend = openssl",
    "`tversion = HTTP/1.1"
)
if ($Proxy) {
    $gitConfigLines += "`tproxy = $Proxy"
}
Set-Content -LiteralPath $env:GIT_CONFIG_GLOBAL -Value ($gitConfigLines -join [Environment]::NewLine) -Encoding ascii

Ensure-GitCheckout $ZitiSource "https://github.com/openziti/ziti-sdk-c.git" $ZitiRef
Ensure-GitCheckout $TlsuvSource "https://github.com/openziti/tlsuv.git" $TlsuvRef
Ensure-ZitiManifest
Apply-ZitiHarmonyPatches
Apply-TlsuvHarmonyPatches

New-Item -ItemType Directory -Force -Path $InstallPath | Out-Null
New-Item -ItemType Directory -Force -Path $VcpkgDownloads, $VcpkgBinaryCache, $VcpkgArchives | Out-Null

function Get-PkgConfigPath {
    $Candidates = @(
        (Join-Path $VcpkgInstalled (Join-Path $HostTriplet (Join-Path "tools/pkgconf" (Get-ExecutableName "pkgconf")))),
        (Join-Path $VcpkgInstalled (Join-Path $HostTriplet (Join-Path "tools/pkgconf" (Get-ExecutableName "pkg-config"))))
    )

    foreach ($Candidate in $Candidates) {
        if (Test-Path -LiteralPath $Candidate) {
            return (Resolve-Path -LiteralPath $Candidate).Path
        }
    }

    $MsysPkgConfig = Get-ChildItem -LiteralPath (Join-Path (Join-Path $VcpkgDownloads "tools") "msys2") -Recurse -Filter "pkg-config.exe" -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($MsysPkgConfig) {
        return $MsysPkgConfig.FullName
    }

    return ""
}

$env:PKG_CONFIG_PATH = @(
    ($TargetPkgConfig -replace '\\', '/'),
    ($TargetDebugPkgConfig -replace '\\', '/')
) -join [IO.Path]::PathSeparator
$env:PKG_CONFIG_LIBDIR = $env:PKG_CONFIG_PATH

$PkgConfig = Get-PkgConfigPath

$ConfigureArgs = @(
    "-S", $ZitiSource,
    "-B", $BuildRoot,
    "-G", "Ninja",
    "-DCMAKE_MAKE_PROGRAM=$($Ninja -replace '\\', '/')",
    "-DCMAKE_TOOLCHAIN_FILE=$($VcpkgRoot -replace '\\', '/')/scripts/buildsystems/vcpkg.cmake",
    "-DVCPKG_CHAINLOAD_TOOLCHAIN_FILE=$($SdkNative -replace '\\', '/')/build/cmake/ohos.toolchain.cmake",
    "-DVCPKG_TARGET_TRIPLET=$TargetTriplet",
    "-DVCPKG_HOST_TRIPLET=$HostTriplet",
    "-DVCPKG_OVERLAY_TRIPLETS=$($TripletDir -replace '\\', '/')",
    "-DVCPKG_OVERLAY_PORTS=$($OverlayCommon -replace '\\', '/');$($OverlayLinux -replace '\\', '/')",
    "-DVCPKG_INSTALL_OPTIONS=--allow-unsupported;--binarysource=clear;--binarysource=files,$($VcpkgArchives -replace '\\', '/'),readwrite",
    "-DOHOS_SDK_NATIVE=$($SdkNative -replace '\\', '/')",
    "-Dtlsuv_DIR=$($TlsuvSource -replace '\\', '/')",
    "-DTLSUV_TLSLIB=mbedtls",
    "-DOHOS_ARCH=$Arch",
    "-DOHOS_PLATFORM_LEVEL=$PlatformLevel",
    "-DBUILD_SHARED_LIBS=ON",
    "-Dziti_DEVELOPER_MODE=OFF",
    "-DBUILD_EXAMPLES=OFF",
    "-DCMAKE_BUILD_TYPE=Release",
    "-DCMAKE_INSTALL_PREFIX=$($InstallPath -replace '\\', '/')"
)
if ($PkgConfig) {
    $ConfigureArgs += "-DPKG_CONFIG_EXECUTABLE=$($PkgConfig -replace '\\', '/')"
}

Invoke-Checked $CMake $ConfigureArgs

Invoke-Checked $CMake @("--build", $BuildRoot, "--config", "Release")
Invoke-Checked $CMake @(
    "--install", $BuildRoot,
    "--config", "Release",
    "--prefix", ($InstallPath -replace '\\', '/')
)

$InstalledInclude = Join-Path $InstallPath "include"
$HarmonyIncludes = Join-Path $InstallPath "includes"
if (Test-Path -LiteralPath $InstalledInclude) {
    New-Item -ItemType Directory -Force -Path $HarmonyIncludes | Out-Null
    Copy-Item -Path (Join-Path $InstalledInclude "*") -Destination $HarmonyIncludes -Recurse -Force
}

$BuiltZitiLib = Join-Path (Join-Path $BuildRoot "library") "libziti.so"
$InstalledLib = Join-Path (Join-Path $InstallPath "lib") "libziti.so"
$ArchLibDir = Join-Path (Join-Path $InstallPath "lib") $Arch
if (Test-Path -LiteralPath $BuiltZitiLib) {
    New-Item -ItemType Directory -Force -Path (Split-Path $InstalledLib -Parent), $ArchLibDir | Out-Null
    Copy-Item -LiteralPath $BuiltZitiLib -Destination $InstalledLib -Force
    Copy-Item -LiteralPath $BuiltZitiLib -Destination (Join-Path $ArchLibDir "libziti.so") -Force
}

foreach ($ExtraOutput in @(
    (Join-Path $InstallPath "include"),
    $InstalledLib,
    (Join-Path (Join-Path $InstallPath "lib") "libziti.a"),
    (Join-Path (Join-Path $InstallPath "lib") "libtlsuv.a"),
    (Join-Path (Join-Path $InstallPath "lib") "pkgconfig")
)) {
    if (Test-Path -LiteralPath $ExtraOutput) {
        Remove-Item -LiteralPath $ExtraOutput -Recurse -Force
    }
}
