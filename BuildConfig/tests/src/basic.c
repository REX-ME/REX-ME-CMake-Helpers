#include <rcm/buildInfo.h>
#include <stdio.h>
#include <string.h>

#ifdef RCM_BUILD_TIMESTAMP
#error "timestamp macros must be absent without INCLUDE_TIMESTAMP"
#endif

static int failures;

#define CHECK(cond) \
    do { if (!(cond)) { printf("FAILED: %s\n", #cond); failures++; } } while (0)

int main(void) {
    CHECK(strcmp(RCM_PROJECT_NAME, "BuildConfigCase") == 0);
    CHECK(strcmp(RCM_PROJECT_DESCRIPTION, "Quoted \"text\" and a back\\slash") == 0);
    CHECK(strcmp(RCM_PROJECT_VERSION, "1.2.3.4") == 0);
    CHECK(RCM_VERSION_MAJOR == 1);
    CHECK(RCM_VERSION_MINOR == 2);
    CHECK(RCM_VERSION_PATCH == 3);
    CHECK(RCM_VERSION_TWEAK == 4);

    CHECK(!(RCM_IS_DEBUG && RCM_IS_RELEASE));
    CHECK((strcmp(RCM_BUILD_TYPE, "Debug") == 0) == (RCM_IS_DEBUG == 1));

    CHECK(strlen(RCM_COMPILER_ID) > 0);
    CHECK(RCM_C_STANDARD == 11);
    CHECK(strlen(RCM_SYSTEM_NAME) > 0);
    CHECK(RCM_POINTER_SIZE == (int)sizeof(void *));
    CHECK(RCM_ANSWER == 42);

    return failures != 0;
}