#include <string.h>
#include "app_embedded.h"

int main(void) {
    if (rcm_embed_a_txt_size != 13) return 1;
    if (memcmp(rcm_embed_a_txt, "Hello, Embed!", 13) != 0) return 2;
    if (rcm_embed_b_txt_size != 6) return 3;
    if (memcmp(rcm_embed_b_txt, "second", 6) != 0) return 4;
    return 0;
}