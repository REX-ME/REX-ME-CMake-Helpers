#include <stdio.h>
#include <string.h>

#include "app_embedded.h"

int main(void) {
    if (rcm_embed_hello_txt_size < 5 || memcmp(rcm_embed_hello_txt, "hello", 5) != 0) {
        fputs("embedded data does not match\n", stderr);
        return 1;
    }
    return 0;
}