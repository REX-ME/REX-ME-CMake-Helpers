#include <rcm/buildInfo.h>

int main(void) {
    uint32_t value = 7;
    size_t size = sizeof value;
    return (value == 7 && size == 4) ? 0 : 1;
}