#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Identify a supported static Xsixel executable without running target code."""
from pathlib import Path
import struct
import sys


def identify(path):
    if not 64 <= path.stat().st_size <= 64 * 1024 * 1024:
        raise ValueError('expected an executable between 64 bytes and 64 MiB')
    data = path.read_bytes()
    if data[:4] != b'\x7fELF' or data[4] not in (1, 2) or data[5:7] != b'\x01\x01':
        raise ValueError('expected a little-endian ELF executable')
    wide = data[4] == 2
    header = '<HHIQQQIHHH' if wide else '<HHIIIIIHHH'
    kind, machine, _, entry, phoff, _, flags, _, phsize, phnum = struct.unpack_from(header, data, 16)
    if kind not in (2, 3) or not entry or not phnum or phsize != (56 if wide else 32):
        raise ValueError('expected an executable with program headers and an entry point')
    for i in range(phnum):
        offset = phoff + i * phsize
        if wide:
            segment, _, start, _, _, size, _, _ = struct.unpack_from('<IIQQQQQQ', data, offset)
        else:
            segment, start, _, _, size, _, _, _ = struct.unpack_from('<IIIIIIII', data, offset)
        if segment == 3:  # PT_INTERP
            raise ValueError('contains a dynamic interpreter')
        if segment == 2:  # Static PIE may have PT_DYNAMIC, but cannot require shared libraries.
            if start + size > len(data):
                raise ValueError('truncated dynamic segment')
            for tag, _ in struct.iter_unpack('<QQ' if wide else '<II', data[start:start + size]):
                if tag == 0:
                    break
                if tag == 1:  # DT_NEEDED
                    raise ValueError('requires a shared library')

    abi = data[7]
    if abi in (9, 12) and wide and machine == 62:
        return 'freebsd-amd64' if abi == 9 else 'openbsd-amd64'
    if abi in (0, 3):
        if wide and machine in (62, 183, 243):
            return {62: 'x86_64', 183: 'aarch64', 243: 'riscv64'}[machine]
        if not wide and machine == 40 and flags & 0x400:
            return 'armhf'
    raise ValueError(f'unsupported ELF OS ABI {abi}, machine {machine}, flags {flags:#x}')


if __name__ == '__main__':
    try:
        print(identify(Path(sys.argv[1])))
    except (OSError, ValueError, struct.error) as error:
        sys.exit(f'{sys.argv[1]}: {error}')
