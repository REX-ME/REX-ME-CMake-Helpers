#include <buildInfo.h>
#include <string.h>

#ifdef RCM_PROJECT_NAME
#error "the default prefix must not be used"
#endif

int main(void) {
    return (strcmp(APP_PROJECT_NAME, "BuildConfigCase") == 0 && APP_VERSION_MAJOR == 1) ? 0 : 1;
}