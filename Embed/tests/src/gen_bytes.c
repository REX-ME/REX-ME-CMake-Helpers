#include <stdio.h>

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    FILE *f = fopen(argv[1], "wb");
    if (!f) return 1;
    for (int i = 0; i < 256; ++i) fputc(i, f);
    return fclose(f) == 0 ? 0 : 1;
}