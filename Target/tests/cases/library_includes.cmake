rcmAddLibrary(lib
    SOURCES "${SRC}/lib.c"
    PUBLIC_INCLUDE "${SRC}/public"
    INCLUDE "${SRC}/private"
    DEFINE PRIV_DEF)

assertProperty(lib INTERFACE_INCLUDE_DIRECTORIES "${SRC}/public")
assertPropertyContains(lib INCLUDE_DIRECTORIES "${SRC}/public")
assertPropertyContains(lib INCLUDE_DIRECTORIES "${SRC}/private")
assertProperty(lib INTERFACE_COMPILE_DEFINITIONS "")
assertPropertyContains(lib COMPILE_DEFINITIONS PRIV_DEF)