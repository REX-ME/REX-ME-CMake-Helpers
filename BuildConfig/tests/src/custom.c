#include <rcm/buildInfo.h>
#include <string.h>

#ifdef CP_B
#error "entry B uses the inline prefix"
#endif
#ifdef RCM_A
#error "entry A uses CUSTOM_PREFIX"
#endif

int main(void) {
    return (CP_A == 1 && Q_B == 2 && strcmp(CP_C, "text") == 0 && CP_D == 3) ? 0 : 1;
}