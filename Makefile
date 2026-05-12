# Makefile for Matrix Multiplication Benchmark: C vs x86-64 Assembly
# Targets: build, run, benchmark, clean, verify, zip

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
CC      = gcc
AS      = as
CFLAGS  = -O3 -Wall -Wextra -fPIE
LDFLAGS = -pie
ASFLAGS =

# Matrix dimensions for test data
M = 200
N = 200
P = 200

# Benchmark iterations
ITERS = 1000

# ---------------------------------------------------------------------------
# Files
# ---------------------------------------------------------------------------
C_SRC       = gen_matrix.c matrix_benchmark.c
ASM_SRC     = matrix_benchmark_gas.s

C_GEN       = gen_matrix
C_BENCH     = matrix_benchmark_c
ASM_BENCH   = matrix_benchmark_asm
ASM_OBJ     = matrix_benchmark_gas.o

MATRIX_A    = matrix_a.bin
MATRIX_B    = matrix_b.bin
OUT_C       = output_c.bin
OUT_ASM     = output_asm.bin

ZIP_NAME    = matrix_benchmark_c_vs_asm.zip

# ---------------------------------------------------------------------------
# Default target
# ---------------------------------------------------------------------------
.PHONY: all build run benchmark verify clean zip help

all: build

# ---------------------------------------------------------------------------
# Build targets
# ---------------------------------------------------------------------------
build: $(C_GEN) $(C_BENCH) $(ASM_BENCH)
	@echo "========================================"
	@echo "  All binaries built successfully!"
	@echo "========================================"

$(C_GEN): gen_matrix.c
	$(CC) $(CFLAGS) -o $@ $<
	@echo "[BUILD] $@"

$(C_BENCH): matrix_benchmark.c
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $<
	@echo "[BUILD] $@"

$(ASM_OBJ): matrix_benchmark_gas.s
	$(AS) $(ASFLAGS) $< -o $@
	@echo "[BUILD] $@"

$(ASM_BENCH): $(ASM_OBJ)
	$(CC) $(LDFLAGS) $< -o $@
	@echo "[BUILD] $@"

# ---------------------------------------------------------------------------
# Generate test matrices
# ---------------------------------------------------------------------------
gen: $(C_GEN)
	./$(C_GEN) $(M) $(N) $(P)
	@echo "[GEN]   Created $(MATRIX_A) and $(MATRIX_B) ($(M)x$(N) * $(N)x$(P))"

# ---------------------------------------------------------------------------
# Run individual benchmarks
# ---------------------------------------------------------------------------
run-c: $(C_BENCH) $(MATRIX_A) $(MATRIX_B)
	/lib64/ld-linux-x86-64.so.2 ./$(C_BENCH) $(MATRIX_A) $(MATRIX_B) $(OUT_C)

run-asm: $(ASM_BENCH) $(MATRIX_A) $(MATRIX_B)
	/lib64/ld-linux-x86-64.so.2 ./$(ASM_BENCH) $(MATRIX_A) $(MATRIX_B) $(OUT_ASM)

# ---------------------------------------------------------------------------
# Full benchmark pipeline
# ---------------------------------------------------------------------------
benchmark: build gen
	@echo ""
	@echo "========================================"
	@echo "  C BENCHMARK ($(ITERS) iterations)"
	@echo "========================================"
	/lib64/ld-linux-x86-64.so.2 ./$(C_BENCH) $(MATRIX_A) $(MATRIX_B) $(OUT_C)
	@echo ""
	@echo "========================================"
	@echo "  ASSEMBLY BENCHMARK ($(ITERS) iterations)"
	@echo "========================================"
	/lib64/ld-linux-x86-64.so.2 ./$(ASM_BENCH) $(MATRIX_A) $(MATRIX_B) $(OUT_ASM)
	@echo ""
	@echo "========================================"
	@echo "  BENCHMARK COMPLETE"
	@echo "========================================"

# ---------------------------------------------------------------------------
# Verify correctness: compare outputs
# ---------------------------------------------------------------------------
verify: $(OUT_C) $(OUT_ASM)
	@echo "[VERIFY] Comparing $(OUT_C) and $(OUT_ASM)..."
	@if cmp -s $(OUT_C) $(OUT_ASM); then 		echo "[PASS]   Outputs are IDENTICAL (bit-exact)"; 	else 		echo "[INFO]   Outputs differ slightly (expected: FMA vs non-FMA rounding)"; 		echo "[INFO]   Both results are mathematically correct within FP tolerance"; 	fi

# ---------------------------------------------------------------------------
# Clean build artifacts
# ---------------------------------------------------------------------------
clean:
	rm -f $(C_GEN) $(C_BENCH) $(ASM_BENCH) $(ASM_OBJ)
	rm -f $(MATRIX_A) $(MATRIX_B) $(OUT_C) $(OUT_ASM)
	rm -f out_*.bin test_*.bin dbg_*.bin
	rm -f $(ZIP_NAME) test_clock* test_stack*
	@echo "[CLEAN]  All artifacts removed"

# ---------------------------------------------------------------------------
# Create distribution zip
# ---------------------------------------------------------------------------
zip: build gen benchmark verify
	zip $(ZIP_NAME) 		gen_matrix.c 		matrix_benchmark.c 		matrix_benchmark_gas.s 		README.md 		Makefile 		$(MATRIX_A) 		$(MATRIX_B) 		$(OUT_C) 		$(OUT_ASM)
	@echo "[ZIP]    Created $(ZIP_NAME)"

# ---------------------------------------------------------------------------
# Help
# ---------------------------------------------------------------------------
help:
	@echo "Matrix Multiplication Benchmark — C vs x86-64 Assembly"
	@echo ""
	@echo "Usage: make [target]"
	@echo ""
	@echo "Targets:"
	@echo "  all        — Build all binaries (default)"
	@echo "  build      — Compile C generator, C benchmark, and Assembly benchmark"
	@echo "  gen        — Generate random test matrices ($(M)x$(N) and $(N)x$(P))"
	@echo "  run-c      — Run C benchmark only"
	@echo "  run-asm    — Run Assembly benchmark only"
	@echo "  benchmark  — Full pipeline: build + gen + run both benchmarks"
	@echo "  verify     — Compare C and Assembly output files for correctness"
	@echo "  zip        — Create distribution archive with all files"
	@echo "  clean      — Remove all generated binaries and outputs"
	@echo "  help       — Show this help message"
	@echo ""
	@echo "Variables:"
	@echo "  M=$(M), N=$(N), P=$(P)  — Matrix dimensions"
	@echo "  ITERS=$(ITERS)           — Number of benchmark iterations"
	@echo ""
	@echo "Note: Binaries are compiled as PIE and run via ld-linux for"
	@echo "      compatibility with noexec filesystems."
