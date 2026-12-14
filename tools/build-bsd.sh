#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu

version=${1:?pass the release version}
payloads=$(pwd)/xsixel-payloads
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

case $(uname -s) in
    OpenBSD)
        platform=openbsd
        # OpenBSD 8.0 has SDL3 in ports. Link SDL3_ttf into the client.
        ttf=SDL3_ttf-3.2.2
        curl -fsSL --retry 3 -o "$work/ttf.tar.gz" \
            "https://github.com/libsdl-org/SDL_ttf/releases/download/release-3.2.2/$ttf.tar.gz"
        test "$(sha256 -q "$work/ttf.tar.gz")" = 63547d58d0185c833213885b635a2c0548201cc8f301e6587c0be1a67e1e045d
        tar -xzf "$work/ttf.tar.gz" -C "$work"
        cmake -S "$work/$ttf" -B "$work/ttf-build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX="$work/deps" -DBUILD_SHARED_LIBS=OFF -DSDLTTF_SAMPLES=OFF \
            -DSDLTTF_PLUTOSVG=OFF
        cmake --build "$work/ttf-build" --parallel 3
        cmake --install "$work/ttf-build"
        ;;
    FreeBSD) platform=freebsd ;;
    *) echo "Expected OpenBSD or FreeBSD" >&2; exit 2 ;;
esac
test "$(uname -m)" = amd64
for arch in x86_64 aarch64; do
    mkdir "$work/$arch"
    tar -xzf "$payloads/xsixel-linux-$arch.tar.gz" -C "$work/$arch"
done
cmake -S . -B "$work/build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="$work/deps;/usr/local;/usr/X11R6" -DSIXEL_BUILD_VERSION="$version" \
    "-DSIXEL_XSIXEL_BINARIES=$work/x86_64/Xsixel;$work/aarch64/Xsixel" \
    -DSIXEL_XSIXEL_NOTICES="$work/x86_64/licenses"
cmake --build "$work/build" --parallel 3
ctest --test-dir "$work/build" --output-on-failure --no-tests=error
cmake --install "$work/build" --strip --prefix "$work/stage"
if [ "$platform" = openbsd ]; then
    cp "$work/$ttf/LICENSE.txt" "$work/stage/share/sixel-desktop/licenses/SDL3_ttf.txt"
fi

archive="sixel-desktop-$platform-amd64.tar.gz"
tar -czf "$archive" -C "$work/stage" bin share
mkdir "$work/relocated"
tar -xzf "$archive" -C "$work/relocated"
client="$work/relocated/bin/sixel-desktop"
test "$("$client" --version)" = "sixel-desktop $version"
"$client" --xsixel-architectures > "$work/architectures"
printf '%s\n' x86_64 aarch64 | diff -u - "$work/architectures"
cmp assets/fonts/DejaVuSansMono.ttf "$work/relocated/share/sixel-desktop/fonts/DejaVuSansMono.ttf"
