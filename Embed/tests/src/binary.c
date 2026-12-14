#include <stddef.h>
#include "app_embedded.h"

int main(void) {
    if (rcm_embed_bytes_bin_size != 256) return 1;
    for (size_t i = 0; i < 256; ++i) {
        if (rcm_embed_bytes_bin[i] != (unsigned char)i) return 2;
    }
    return 0;
}