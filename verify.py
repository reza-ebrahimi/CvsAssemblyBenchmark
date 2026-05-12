#!/usr/bin/env python3
import struct
import sys

def compare_matrices(f1, f2, tol=1e-12):
    with open(f1, 'rb') as a, open(f2, 'rb') as b:
        ra, ca = struct.unpack('ii', a.read(8))
        rb, cb = struct.unpack('ii', b.read(8))
        if ra != rb or ca != cb:
            print(f"[FAIL]   Dimensions differ: {ra}x{ca} vs {rb}x{cb}")
            return False

        data_a = struct.unpack(f'{ra*ca}d', a.read())
        data_b = struct.unpack(f'{rb*cb}d', b.read())

        max_diff = 0.0
        max_rel = 0.0
        count = 0
        for i, (va, vb) in enumerate(zip(data_a, data_b)):
            diff = abs(va - vb)
            rel = diff / max(abs(va), 1e-300)
            if diff > 0:
                count += 1
            max_diff = max(max_diff, diff)
            max_rel = max(max_rel, rel)

        print(f"[INFO]   Dimensions: {ra}x{ca}, Total elements: {ra*ca}")
        print(f"[INFO]   Non-zero diffs: {count}/{ra*ca}")
        print(f"[INFO]   Max abs diff: {max_diff:.2e}")
        print(f"[INFO]   Max rel diff: {max_rel:.2e}")

        if max_rel < tol:
            print(f"[PASS]   Outputs match within tolerance ({tol})")
            print("[INFO]   Difference is due to FMA (single rounding) vs separate mul+add (two roundings)")
            return True
        else:
            print(f"[FAIL]   Outputs differ beyond tolerance ({tol})")
            return False

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Usage: verify.py <file1> <file2>")
        sys.exit(1)
    ok = compare_matrices(sys.argv[1], sys.argv[2])
    sys.exit(0 if ok else 1)
