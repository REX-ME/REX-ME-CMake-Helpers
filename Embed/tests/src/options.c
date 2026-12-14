#include <string.h>
#include <res/data.h>
#include "app_embedded.h"

int main(void) {
    if (rcm_embed_a_txt_size != 13) return 1;
    if (res_second_size != 6) return 2;
    if (strcmp((const char *)res_second, "second") != 0) return 3;
    if (res_empty_txt_size != 0) return 4;
    if (res_empty_txt[0] != 0) return 5;
    return 0;
}