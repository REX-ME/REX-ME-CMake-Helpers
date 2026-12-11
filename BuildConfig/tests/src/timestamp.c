#include <rcm/buildInfo.h>
#include <string.h>

static int matches(const char *text, const char *pattern) {
    for (; *pattern; ++pattern, ++text) {
        if (*pattern == 'd' ? (*text < '0' || *text > '9') : (*text != *pattern)) return 0;
    }
    return *text == '\0';
}

int main(void) {
    return (matches(RCM_BUILD_TIMESTAMP, "dddd-dd-ddTdd:dd:ddZ") &&
            matches(RCM_BUILD_DATE, "dddd-dd-dd") &&
            matches(RCM_BUILD_TIME, "dd:dd:dd") &&
            strncmp(RCM_BUILD_TIMESTAMP, RCM_BUILD_DATE, 10) == 0) ? 0 : 1;
}