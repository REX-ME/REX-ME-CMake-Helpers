#include <stdio.h>
#include <string.h>

static const char hexDigits[] = "0123456789abcdef";

static int writeArray(FILE *out, const char *path, const char *symbol, int terminate) {
    unsigned char buffer[8192];
    unsigned long long total = 0;
    size_t count, i;
    int column = 0;
    FILE *in = fopen(path, "rb");

    if (in == NULL) {
        fprintf(stderr, "rcm_embed_tool: cannot open '%s'\n", path);
        return 1;
    }
    fprintf(out, "const unsigned char %s[] = {\n", symbol);
    while ((count = fread(buffer, 1, sizeof buffer, in)) > 0) {
        for (i = 0; i < count; ++i) {
            putc('0', out);
            putc('x', out);
            putc(hexDigits[buffer[i] >> 4], out);
            putc(hexDigits[buffer[i] & 15], out);
            putc(',', out);
            if (++column == 16) {
                putc('\n', out);
                column = 0;
            }
        }
        total += count;
    }
    if (ferror(in)) {
        fprintf(stderr, "rcm_embed_tool: cannot read '%s'\n", path);
        fclose(in);
        return 1;
    }
    fclose(in);
    if (terminate || total == 0) {
        fputs("0x00,", out);
    }
    fprintf(out, "\n};\nconst size_t %s_size = %llu;\n\n", symbol, total);
    return 0;
}

int main(int argc, char **argv) {
    FILE *out;
    int i, status = 0;

    /* Probe used by RCM_Embed.cmake to check that a prebuilt binary runs on this host. */
    if (argc == 2 && strcmp(argv[1], "--version") == 0) {
        puts("rcm_embed_tool 1");
        return 0;
    }
    if (argc < 6 || (argc - 4) % 2 != 0) {
        fputs("usage: rcm_embed_tool <output> <header> <0|1> (<file> <symbol>)...\n", stderr);
        return 2;
    }
    out = fopen(argv[1], "wb");
    if (out == NULL) {
        fprintf(stderr, "rcm_embed_tool: cannot write '%s'\n", argv[1]);
        return 1;
    }
    fprintf(out, "#include \"%s\"\n\n", argv[2]);
    for (i = 4; i < argc && status == 0; i += 2) {
        status = writeArray(out, argv[i], argv[i + 1], argv[3][0] == '1');
    }
    if (fclose(out) != 0) {
        status = 1;
    }
    if (status != 0) {
        remove(argv[1]);
    }
    return status;
}