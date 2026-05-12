// matrix_benchmark.c
// gcc -O3 -o matrix_benchmark_c matrix_benchmark.c
// ./matrix_benchmark_c matrix_a.bin matrix_b.bin output_c.bin

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

typedef struct {
    int rows;
    int cols;
    double *data;
} Matrix;

static Matrix* matrix_load(const char *filename) {
    FILE *fp = fopen(filename, "rb");
    if (!fp) { perror("fopen"); exit(1); }

    Matrix *m = malloc(sizeof(Matrix));
    if (fread(&m->rows, sizeof(int), 1, fp) != 1 ||
        fread(&m->cols, sizeof(int), 1, fp) != 1) {
        fprintf(stderr, "Bad header\n"); exit(1);
    }

    size_t n = (size_t)m->rows * m->cols;
    m->data = malloc(n * sizeof(double));
    if (fread(m->data, sizeof(double), n, fp) != n) {
        fprintf(stderr, "Bad data\n"); exit(1);
    }
    fclose(fp);
    return m;
}

static void matrix_save(const char *filename, const Matrix *m) {
    FILE *fp = fopen(filename, "wb");
    fwrite(&m->rows, sizeof(int), 1, fp);
    fwrite(&m->cols, sizeof(int), 1, fp);
    fwrite(m->data, sizeof(double), (size_t)m->rows * m->cols, fp);
    fclose(fp);
}

static Matrix* matrix_create(int rows, int cols) {
    Matrix *m = malloc(sizeof(Matrix));
    m->rows = rows; m->cols = cols;
    size_t n = (size_t)rows * cols;
    m->data = malloc(n * sizeof(double));
    memset(m->data, 0, n * sizeof(double));
    return m;
}

static void matrix_free(Matrix *m) {
    free(m->data); free(m);
}

/* Cache-friendly i-k-j order */
static void matrix_mul(const Matrix *A, const Matrix *B, Matrix *C) {
    int m = A->rows, n = A->cols, p = B->cols;
    memset(C->data, 0, (size_t)m * p * sizeof(double));

    for (int i = 0; i < m; i++) {
        for (int k = 0; k < n; k++) {
            double a = A->data[i * n + k];
            double *c_row = &C->data[i * p];
            const double *b_row = &B->data[k * p];
            for (int j = 0; j < p; j++) {
                c_row[j] += a * b_row[j];
            }
        }
    }
}

int main(int argc, char **argv) {
    if (argc != 4) {
        fprintf(stderr, "Usage: %s <matA> <matB> <output>\n", argv[0]);
        return 1;
    }

    Matrix *A = matrix_load(argv[1]);
    Matrix *B = matrix_load(argv[2]);

    if (A->cols != B->rows) {
        fprintf(stderr, "Incompatible: %dx%d * %dx%d\n",
                A->rows, A->cols, B->rows, B->cols);
        return 1;
    }

    Matrix *C = matrix_create(A->rows, B->cols);

    struct timespec t0, t1;
    clock_gettime(CLOCK_MONOTONIC, &t0);

    const int ITERS = 1000;
    for (int i = 0; i < ITERS; i++) {
        matrix_mul(A, B, C);
    }

    clock_gettime(CLOCK_MONOTONIC, &t1);
    long sec = t1.tv_sec - t0.tv_sec;
    long nsec = t1.tv_nsec - t0.tv_nsec;
    if (nsec < 0) { sec--; nsec += 1000000000L; }

    printf("[C]   %d multiplications of %dx%d * %dx%d: %ld.%09ld s\n",
           ITERS, A->rows, A->cols, B->rows, B->cols, sec, nsec);

    matrix_save(argv[3], C);
    matrix_free(A); matrix_free(B); matrix_free(C);
    return 0;
}
