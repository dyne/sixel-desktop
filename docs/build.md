# Build ssh-desktop from source

Desktop builds embed all six static Xsixel servers. CMake downloads the release
archives and checks each SHA-256 before embedding. For a build from local
archives, set `SIXEL_XSIXEL_ARCHIVE_DIR` to the directory containing all six
`xsixel-*.tar.gz` files. CI uses the archives built from the same commit.

On Linux, follow [Build ssh-desktop on Linux](linux-desktop.md).

## macOS

Install the build dependencies with Homebrew.

```sh
brew install cmake ninja sdl3 sdl3_ttf libssh2 zstd
cmake -S . -B build-macos -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH="$(brew --prefix)"
cmake --build build-macos
ctest --test-dir build-macos --output-on-failure
open build-macos/ssh-desktop.app
```

After moving the app to Applications, link its executable into a directory on your PATH to launch it from Terminal.

```sh
mkdir -p "$HOME/.local/bin"
ln -s /Applications/ssh-desktop.app/Contents/MacOS/ssh-desktop "$HOME/.local/bin/ssh-desktop"
export PATH="$HOME/.local/bin:$PATH"
ssh-desktop alice@workstation
```

## OpenBSD and FreeBSD

The release workflow builds amd64 clients on OpenBSD 8.0 and FreeBSD 14.4.
Both use the system SDL3, libssh2 and Zstd libraries. FreeBSD supplies
SDL3_ttf as a package. On OpenBSD the build links SDL3_ttf into the client.
To reproduce the release, install the build packages from the BSD workflow
job, place all six `xsixel-*.tar.gz` archives in
`xsixel-payloads/`, and run `sh tools/build-bsd.sh VERSION` from the checkout.
Replace `VERSION` with the numeric release version, for example `0.17.0`.

## Windows x64 and Arm64

CI builds and tests each Windows client on a matching native runner with MSVC and static vcpkg libraries. Use the configure command
in the Windows job of the [release workflow](https://github.com/dyne/ssh-desktop/blob/main/.github/workflows/release.yml).
The `xsixel` vcpkg feature supplies the Zstd library and compression tool.
With Inno Setup 6 installed, build the installer from PowerShell.

```powershell
cmake --build build --config Release --target win-installer
```

Setup appears in `build/installer`. After a default installation, you can
also run the app from PowerShell.

```powershell
$app = "$env:LOCALAPPDATA\Programs\ssh-desktop\bin\ssh-desktop.exe"
& $app alice@workstation
```

## Headless libraries

To work on the decoder and terminal without SDL, configure with
`-DSSH_DESKTOP=OFF`. On Linux you can run the headless tests with the
address and undefined behaviour sanitizers.

```sh
cmake -S . -B build-sanitize -DCMAKE_BUILD_TYPE=Debug \
  -DSIXEL_SANITIZERS=ON -DSSH_DESKTOP=OFF
cmake --build build-sanitize
ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 \
  ctest --test-dir build-sanitize --output-on-failure
```
