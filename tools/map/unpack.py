#!/usr/bin/env python3
"""Unpack the code blocks of the tape, for a disassembler.

usage: unpack.py SPYHUNTE.TAP FOLDER

Writes screen.bin (as at 0x753C) and game.bin (as the game runs, from 0x5B00).
They are parts of the original: keep them in build/, which git ignores.
"""
import sys


def stage1(block, org):
    """Matches and literals, from the end backwards, as the block's stub does it."""
    m = bytearray(65536)
    m[org:org + len(block)] = block
    n = m[org + 4] | m[org + 5] << 8
    stub = bytes(m[org + 14:org + 14 + n])
    dst, size = stub[1] | stub[2] << 8, stub[4] | stub[5] << 8
    j = stub.index(b'\xeb\x11')
    de = end = stub[j + 2] | stub[j + 3] << 8
    key = stub[stub.index(b'\x12\xd6') + 2]
    src = org + 14 + n
    m[dst:dst + size] = bytes(m[src:src + size])
    hl = dst + size
    while True:
        while True:
            hl -= 1
            de -= 1
            m[de] = m[hl]
            if m[de] == key:
                break
        hl -= 1
        a = m[hl]
        if a:
            hl -= 1
            s = ((a & 7) << 8 | m[hl]) + 1 + de
            for _ in range((a >> 3) + 3):
                m[de] = m[s]
                s -= 1
                de -= 1
            de += 1
        if hl == de:
            return m, end, stub[-2] | stub[-1] << 8


def stage2(m, entry, setup):
    """Runs, from the end backwards. setup: where the stub loads HL."""
    w = lambda a: m[a] | m[a + 1] << 8
    hl, de, bc = w(setup + 1), w(setup + 4), w(setup + 7)
    first, last = de - bc + 1, de
    while bc:
        c = m[hl]
        n = (c & 127) or 128
        hl -= 1
        for i in range(n):
            m[de] = m[hl]
            de -= 1
            bc -= 1
            if not c & 128 or i == n - 1:
                hl -= 1
            if not bc:
                break
    return first, bytes(m[first:last + 1])


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    tape = open(sys.argv[1], 'rb').read()
    for name, at, size, org, skip in (('screen', 215, 5293, 30000, 16),
                                      ('game', 5533, 27013, 0x6000, 12)):
        m, _, entry = stage1(tape[at:at + size], org)
        first, data = stage2(m, entry, entry + skip)
        if name == 'game':
            data = data[:0x8700]
        open(f'{sys.argv[2]}/{name}.bin', 'wb').write(data)
        print(f'{name}.bin: unpacked at 0x{first:04X}, {len(data)} bytes')


main()
