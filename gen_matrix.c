// gen_matrix.c
// gcc -o gen_matrix gen_matrix.c
// ./gen_matrix 200 200 200

#include <stdio.h>
#include <stdlib.h>
#include <time.h>

int main(int argc, char **argv) {
    if (argc != 4) {
        fprintf(stderr, "Usage: %s <m> <n> <p>\n", argv[0]);
        return 1;
    }
    int m = atoi(argv[1]), n = atoi(argv[2]), p = atoi(argv[3]);

    FILE *fa = fopen("matrix_a.bin", "wb");
    FILE *fb = fopen("matrix_b.bin", "wb");

    fwrite(&m, sizeof(int), 1, fa); fwrite(&n, sizeof(int), 1, fa);
    fwrite(&n, sizeof(int), 1, fb); fwrite(&p, sizeof(int), 1, fb);

    srand(time(NULL));
    for (int i = 0; i < m * n; i++) {
        double v = (double)rand() / RAND_MAX;
        fwrite(&v, sizeof(double), 1, fa);
    }
    for (int i = 0; i < n * p; i++) {
        double v = (double)rand() / RAND_MAX;
        fwrite(&v, sizeof(double), 1, fb);
    }

    fclose(fa); fclose(fb);
    printf("Generated A(%dx%d) and B(%dx%d)\n", m, n, n, p);
    return 0;
}
