# SPDX-License-Identifier: GPL-3.0-or-later
param([Parameter(Mandatory)][string]$Executable)
$reader = [IO.BinaryReader]::new([IO.File]::OpenRead($Executable))
try {
    if ($reader.ReadUInt16() -ne 0x5a4d) { throw "Missing MZ signature in $Executable" }
    $reader.BaseStream.Position = 0x3c
    $reader.BaseStream.Position = $reader.ReadUInt32()
    if ($reader.ReadUInt32() -ne 0x4550) { throw "Missing PE signature in $Executable" }
    switch ($reader.ReadUInt16()) {
        0x8664 { 'x86_64' }
        0xaa64 { 'arm64' }
        default { throw "Unsupported PE machine $_ in $Executable" }
    }
} finally {
    $reader.Dispose()
}
