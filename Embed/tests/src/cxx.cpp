#include <cstring>
#include "app_embedded.h"

int main() {
    if (rcm_embed_a_txt_size != 13) return 1;
    return std::memcmp(rcm_embed_a_txt, "Hello, Embed!", 13) == 0 ? 0 : 2;
}