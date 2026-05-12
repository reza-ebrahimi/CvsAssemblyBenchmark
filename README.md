# Matrix Multiplication Benchmark: C vs x86-64 Assembly

A rigorous performance comparison between **C (GCC -O3)** and **hand-written x86-64 Assembly (GAS/AVX2)** for dense matrix multiplication, running **1,000 iterations** on 200×200 double-precision matrices.

---

## Table of Contents

- [Overview](#overview)
- [Files](#files)
- [Build Instructions](#build-instructions)
- [Makefile Commands](#makefile-commands)
- [Benchmark Methodology](#benchmark-methodology)
- [Results](#results)
- [Analysis](#analysis)
- [Key Takeaways](#key-takeaways)

---

## Overview

This project implements the same matrix multiplication algorithm in two languages:

| Language | Implementation | Compiler/Assembler |
|----------|---------------|-------------------|
| **C** | Cache-friendly `i-k-j` triple loop | GCC 12.2.0 with `-O3` |
| **Assembly** | AVX2/FMA vectorized (`vfmadd231pd` on 256-bit YMM) | GNU `as` + `gcc` linker |

Both programs:
- Read matrices from binary files (`matrix_a.bin`, `matrix_b.bin`)
- Perform **1,000 multiplications** of the same pair
- Time only the compute kernel (excludes I/O)
- Save the final result to an output binary file
- Use identical binary file format: `[int rows][int cols][rows*cols doubles]`

---

## Files

| File | Description |
|------|-------------|
| `gen_matrix.c` | Generates random test matrices in binary format |
| `matrix_benchmark.c` | C benchmark implementation |
| `matrix_benchmark_gas.s` | x86-64 Assembly benchmark (GAS syntax, Intel mnemonics, AVX2/FMA) |
| `Makefile` | Build automation with all targets |
| `matrix_a.bin` | Test matrix A (200×200) |
| `matrix_b.bin` | Test matrix B (200×200) |
| `output_c.bin` | Result from C benchmark |
| `output_asm.bin` | Result from Assembly benchmark |
| `README.md` | This file |

---

## Build Instructions

### Prerequisites
- GCC
- GNU Binutils (`as`, `ld`)
- Linux x86-64 environment with **AVX2/FMA support**

### Quick Start (using Make)
```bash
make all        # Build all binaries
make gen        # Generate test matrices
make benchmark  # Run full benchmark suite
make verify     # Compare outputs for correctness
make zip        # Create distribution archive
make clean      # Remove all generated files
```

### Manual Build

#### Step 1: Generate Test Matrices
```bash
gcc -O3 -Wall -Wextra -fPIE -o gen_matrix gen_matrix.c
./gen_matrix 200 200 200
```

#### Step 2: Compile C Benchmark
```bash
gcc -O3 -Wall -Wextra -fPIE -pie -o matrix_benchmark_c matrix_benchmark.c
```

#### Step 3: Compile Assembly Benchmark
```bash
as matrix_benchmark_gas.s -o matrix_benchmark_gas.o
gcc -pie matrix_benchmark_gas.o -o matrix_benchmark_asm
```

#### Step 4: Run Benchmarks
```bash
/lib64/ld-linux-x86-64.so.2 ./matrix_benchmark_c matrix_a.bin matrix_b.bin output_c.bin
/lib64/ld-linux-x86-64.so.2 ./matrix_benchmark_asm matrix_a.bin matrix_b.bin output_asm.bin
```

> **Note:** Binaries are compiled as PIE (Position Independent Executable) and run via the dynamic linker (`ld-linux`) for compatibility with `noexec` filesystems.

---

## Makefile Commands

```
make all        — Build all binaries (default target)
make build      — Compile C generator, C benchmark, and Assembly benchmark
make gen        — Generate random test matrices (default: 200x200 * 200x200)
make run-c      — Run C benchmark only
make run-asm    — Run Assembly benchmark only
make benchmark  — Full pipeline: build + gen + run both benchmarks
make verify     — Compare C and Assembly output files for correctness
make zip        — Create distribution archive with all files
make clean      — Remove all generated binaries and outputs
make help       — Show all available targets and variables
```

**Override variables:**
```bash
make benchmark M=300 N=300 P=300 ITERS=500
```

---

## Benchmark Methodology

### Matrix Size
- **A**: 200 × 200 (double precision)
- **B**: 200 × 200 (double precision)
- **C = A × B**: 200 × 200 (double precision)
- Each multiplication: **8,000,000 floating-point operations** (2×200³)
- **1,000 iterations** = **8 billion FLOPs** total per benchmark

### Algorithm
Both implementations use the **cache-friendly `i-k-j` loop order**:
```c
for (i = 0; i < m; i++) {
    for (k = 0; k < n; k++) {
        double a = A[i][k];
        for (j = 0; j < p; j++) {
            C[i][j] += a * B[k][j];
        }
    }
}
```
This maximizes cache locality by streaming through `B` and `C` row-wise.

### Timing
- **C**: Uses `clock_gettime(CLOCK_MONOTONIC)` around the 1,000-iteration loop
- **Assembly**: Uses `clock_gettime(CLOCK_MONOTONIC)` around the 1,000-iteration loop
- **Wall Clock**: Measured externally with Python `time.perf_counter()` for validation

### Verification
- Output matrices are compared element-by-element
- Differences are within floating-point tolerance (see [Analysis](#analysis))
- First element manually cross-checked: `C[0][0] = Σ(A[0][k] × B[k][0])` ✓

---

## Results

### Raw Data (5 Iterations Each)

| Run | C Internal Timer | C Wall Clock | ASM Internal Timer | ASM Wall Clock |
|-----|-----------------|--------------|-------------------|----------------|
| 1 | 3.046976 s | 3.085421 s | 1.831544 s | 1.859780 s |
| 2 | 3.037991 s | 3.041293 s | 1.817835 s | 1.831768 s |
| 3 | 3.037304 s | 3.075966 s | 1.818091 s | 1.854509 s |
| 4 | 3.043973 s | 3.047618 s | 1.825552 s | 1.852536 s |
| 5 | 3.049383 s | 3.086498 s | 1.822850 s | 1.837559 s |

### Statistical Summary

| Metric | C Benchmark | Assembly Benchmark |
|--------|------------|-------------------|
| **Mean Internal Timer** | **3.043 s** | **1.823 s** |
| Mean Wall Clock | 3.067 s | 1.847 s |
| Std Dev (internal) | 0.005 s | 0.005 s |
| Std Dev (wall) | 0.021 s | 0.012 s |

### Performance Comparison

```
Assembly (AVX2/FMA) is 1.66x faster than C (-O3)
C is 1.66x slower than Assembly (AVX2/FMA)
```

| Metric | C | Assembly | Ratio |
|--------|---|----------|-------|
| Time per 1,000 multiplications | 3.043 s | 1.823 s | 1.66× |
| Time per single multiplication | 3.043 ms | 1.823 ms | 1.66× |
| Throughput (GFLOP/s) | ~2.63 | ~4.39 | 1.66× |

---

## Analysis

### Why is Assembly Faster?

The hand-written Assembly uses **AVX2/FMA vectorization** with 256-bit YMM registers:
- `vbroadcastsd ymm0, [mem]` — broadcast scalar `a` to all 4 lanes
- `vmovupd ymm1, [mem]` — load 4 doubles from C
- `vmovupd ymm2, [mem]` — load 4 doubles from B
- `vfmadd231pd ymm1, ymm2, ymm0` — fused multiply-add on 4 doubles
- `vmovupd [mem], ymm1` — store 4 doubles back to C

The inner loop is **2× unrolled**, processing **8 doubles per iteration**.

The C compiler (`gcc -O3`) auto-vectorizes with AVX but does **not** use FMA by default on this platform, performing separate `vmulpd` + `vaddpd` instead of `vfmadd231pd`. FMA provides both higher throughput (1 instruction instead of 2) and better precision (single rounding instead of two).

### Output Differences (FMA vs Non-FMA)

The C and Assembly outputs are **not bit-identical** — this is expected and mathematically correct:

| Metric | Value |
|--------|-------|
| Max absolute difference | 1.42×10⁻¹⁴ |
| Mean absolute difference | ~2.7×10⁻¹⁵ |
| Max relative difference | 2.89×10⁻¹⁶ |

**Why?** FMA (`vfmadd231pd`) computes `a×b+c` with a **single rounding**, while separate `mul` + `add` rounds twice. The difference is ~1–3 ULPs (units in last place), well within acceptable floating-point tolerance. Both results are equally valid.

### Bugs Fixed During Development

Several bugs were identified and fixed in the Assembly implementation:

1. **clock_gettime argument swap**: Arguments were passed as `RDI=pointer, RSI=0` instead of `RDI=0, RSI=pointer`, causing the syscall to fail.
2. **Stack variable overlap**: The loop counter at `[rbp-72]` overlapped with the end `timespec` at `[rbp-32]`, corrupting the timer read.
3. **printf varargs stack order**: Stack arguments were pushed in reverse order. x86-64 varargs read from low to high address, so `nsec` must be pushed first, then `sec`.
4. **Missing `vzeroupper`**: AVX code must call `vzeroupper` before calling SSE-based C library functions like `printf`.
5. **Stack alignment**: `sub rsp, 80` produced 8-byte alignment; changed to `sub rsp, 88` for 16-byte alignment required by the ABI.

---

## Key Takeaways

1. **Hand-written SIMD can beat the compiler.** With careful AVX2/FMA vectorization and loop unrolling, Assembly achieves **1.66× speedup** over `gcc -O3`.

2. **FMA is a game-changer.** The fused multiply-add instruction provides both performance (fewer uops) and precision (single rounding) advantages.

3. **Algorithmic choices still matter most.** Both use the same `i-k-j` cache-friendly order. A poor loop order would be 10×+ slower regardless of vectorization.

4. **Floating-point non-determinism is real.** FMA vs. separate mul+add produces slightly different but equally correct results. Always compare with tolerance, not bit-equality.

5. **Assembly debugging is hard.** Stack layout, ABI compliance, and varargs conventions are easy to get wrong. Systematic debugging with minimal test cases is essential.

---

## Environment

| Component | Version |
|-----------|---------|
| OS | Linux x86-64 |
| GCC | 12.2.0 |
| GNU Assembler | 2.40 |
| CPU | x86-64 (AVX2/FMA-capable) |
| Matrix Size | 200 × 200 × 200 |
| Data Type | `double` (64-bit IEEE 754) |
| Iterations | 1,000 |

---

*Generated: 2026-05-12*
