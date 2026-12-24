#!/usr/bin/env python3
"""Check packaged native ELF alignment for 16 KB Android devices."""
import argparse
from pathlib import Path
import struct
import zipfile

parser = argparse.ArgumentParser()
parser.add_argument('artifact', type=Path)
parser.add_argument('--require-signature', action='store_true')
args = parser.parse_args()
failures = []
checked = 0
with zipfile.ZipFile(args.artifact) as archive:
    names = archive.namelist()
    if args.require_signature:
        signed = any(name.startswith('META-INF/') and name.endswith(('.RSA', '.EC', '.DSA')) for name in names)
        if not signed:
            failures.append('No upload-key signature present. This artifact cannot be uploaded to Play.')
    for info in archive.infolist():
        if not info.filename.endswith('.so') or not any(f'/{abi}/' in '/' + info.filename for abi in ['arm64-v8a', 'x86_64']):
            continue
        data = archive.read(info)
        if data[:4] != b'\x7fELF' or data[4] != 2:
            failures.append(f'{info.filename}: expected 64-bit ELF')
            continue
        endian = '<' if data[5] == 1 else '>'
        offset = struct.unpack_from(endian + 'Q', data, 32)[0]
        size, count = struct.unpack_from(endian + 'HH', data, 54)
        for index in range(count):
            header = offset + index * size
            kind = struct.unpack_from(endian + 'I', data, header)[0]
            alignment = struct.unpack_from(endian + 'Q', data, header + 48)[0]
            if kind == 1 and alignment < 16384:
                failures.append(f'{info.filename}: LOAD alignment {alignment}, expected >=16384')
        checked += 1
        if args.artifact.suffix == '.apk' and info.compress_type == zipfile.ZIP_STORED:
            with args.artifact.open('rb') as raw:
                raw.seek(info.header_offset + 26)
                name_size, extra_size = struct.unpack('<HH', raw.read(4))
            data_offset = info.header_offset + 30 + name_size + extra_size
            if data_offset % 16384:
                failures.append(f'{info.filename}: APK entry is not 16 KB aligned')
if not checked:
    failures.append('No 64-bit native libraries found.')
if failures:
    raise SystemExit('\n'.join(failures))
print(f'Passed 16 KB ELF alignment checks for {checked} native libraries in {args.artifact.name}.')
print('An emulator/device test with a 16 KB page-size image is still required.')
