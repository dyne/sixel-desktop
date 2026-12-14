#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
repo=$(pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
test "$(uname -m)" = amd64
case $(uname -s) in
    OpenBSD) os=openbsd; xprefix=/usr/X11R6; fonts=/usr/X11R6/lib/X11/fonts ;;
    FreeBSD) os=freebsd; xprefix=/usr/local; fonts=/usr/local/share/fonts ;;
    *) exit 2 ;;
esac
deps=$work/deps
package=$work/package
mkdir -p "$deps/lib/pkgconfig" "$package/licenses"
export PKG_CONFIG_PATH="$deps/lib/pkgconfig:$deps/libdata/pkgconfig:$xprefix/lib/pkgconfig:$xprefix/share/pkgconfig"
if [ "$os" = openbsd ]; then
    # Xenocara's static FreeType uses libpng, absent from its private link metadata.
    sed '/^Requires.private:/s/$/ libpng/' "$xprefix/lib/pkgconfig/freetype2.pc" \
        > "$deps/lib/pkgconfig/freetype2.pc"
else
    cp tools/xsixel-freebsd-sources.txt "$work/sources"
    awk '$2 ~ /^libxkbfile-/' tools/xsixel-sources.txt >> "$work/sources"
fi
awk '$2 ~ /^(libsixel-|xlibre-xserver-)/' tools/xsixel-sources.txt >> "$work/sources"
while read -r digest name url; do
    archive=$work/${url##*/}
    curl -fsSL --retry 3 -o "$archive" "$url"
    test "$(sha256 -q "$archive")" = "$digest"
    mkdir "$work/$name"
    case "$url" in
        *.tar.xz) tar -xJf "$archive" -C "$work/$name" ;;
        *) tar -xzf "$archive" -C "$work/$name" ;;
    esac
    set -- "$work/$name"/*
    source_dir=$1
    for license in "$source_dir"/COPYING* "$source_dir"/LICENSE*; do
        if [ -f "$license" ]; then cp "$license" "$package/licenses/$name-${license##*/}"; fi
    done
    case "$name" in
        pixman-*)
            meson setup "$work/pixman-build" "$source_dir" --prefix "$deps" --libdir lib \
                --default-library static -Dtests=disabled -Ddemos=disabled
            meson install -C "$work/pixman-build"
            ;;
        freetype-*)
            cmake -S "$source_dir" -B "$work/ft-build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
                -DCMAKE_INSTALL_PREFIX="$deps" -DBUILD_SHARED_LIBS=OFF -DFT_DISABLE_BROTLI=ON \
                -DFT_DISABLE_PNG=ON -DFT_DISABLE_BZIP2=ON -DFT_DISABLE_HARFBUZZ=ON
            cmake --build "$work/ft-build" --target install --parallel 3
            cp "$source_dir/docs/FTL.TXT" "$package/licenses/freetype.txt"
            ;;
        libxkbfile-*)
            (cd "$source_dir" && ./configure --prefix="$deps" --disable-shared --enable-static &&
                make -j3 && make install)
            ;;
        libsixel-*)
            meson setup "$work/sixel-build" "$source_dir" --prefix "$deps" --libdir lib \
                --default-library static -Dimg2sixel=disabled -Dsixel2png=disabled \
                -Dgd=disabled -Dpng=disabled -Djpeg=disabled
            meson install -C "$work/sixel-build"
            ;;
        xlibre-xserver-*) server=$source_dir ;;
    esac
done < "$work/sources"

# XLibre unconditionally selects epoll-shim on BSD. Its interposer uses
# dynamic symbol lookup. Use the server's poll backend for this static DDX.
patch -d "$server" -p1 < "$repo/tools/xsixel-bsd-poll.patch"
if ! pkg-config --exists ncursesw; then
    printf '%s\n' 'Name: ncursesw' 'Description: BSD base curses' 'Version: 1' \
        'Libs: -lncursesw' > "$deps/lib/pkgconfig/ncursesw.pc"
fi
meson setup "$work/build" "$server" --prefix "$xprefix" --buildtype release --wrap-mode=nofallback \
    --default-library static -Dprefer_static=true -Dc_link_args=-static \
    -Dxsixel=true -Dxorg=false -Dxvfb=false -Dxnest=false -Dglx=false -Dglamor=false \
    -Ddri1=false -Ddri2=false -Ddri3=false -Ddrm=false -Dudev=false -Dudev_kms=false \
    -Dseatd_libseat=false -Ddocs=false -Ddevel-docs=false -Dtests=false \
    -Dfontrootdir="$fonts" -Dxkb_dir="$xprefix/share/X11/xkb" -Dxkb_bin_dir="$xprefix/bin"
meson compile -C "$work/build" -j 3 Xsixel
binary=$package/Xsixel
cp "$work/build/hw/xsixel/Xsixel" "$binary"
strip "$binary"
readelf -l -d "$binary" > "$work/elf.txt"
if grep -Eq 'INTERP|\(NEEDED\)' "$work/elf.txt"; then
    echo "Expected a static $os Xsixel" >&2
    exit 1
fi
python3 "$server/test/scripts/xsixel_protocol.py" "$binary"
tar -czf "xsixel-$os-amd64.tar.gz" -C "$package" .
