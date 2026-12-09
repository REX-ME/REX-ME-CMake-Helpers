rcmConfigureProfile(prof DEFINE FROM_PROFILE)
rcmAddLibrary(answer STATIC DEFINE_LINKAGE
    SOURCES "${SRC}/lib.c"
    PUBLIC_INCLUDE "${SRC}")
rcmAddTest(integration
    SOURCES "${SRC}/test_integration.c"
    PROFILE prof
    LINK answer
    ARGS alpha beta)