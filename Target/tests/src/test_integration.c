#include <string.h>
#include "lib.h"

#ifndef _RCM_STATIC_
#error "DEFINE_LINKAGE did not propagate through LINK"
#endif
#ifndef FROM_PROFILE
#error "profile definition did not propagate through PROFILE"
#endif

int main(int argc, char **argv)
{
    if (argc != 3 || strcmp(argv[1], "alpha") != 0 || strcmp(argv[2], "beta") != 0) {
        return 2;
    }
    return rcm_answer() == 42 ? 0 : 3;
}