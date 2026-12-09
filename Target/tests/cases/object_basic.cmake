rcmConfigureProfile(prof DEFINE FROM_PROFILE)
rcmConfigureObject(objlib
    ALIAS Rcm::objlib
    SOURCES "${SRC}/lib.c"
    PROFILE prof
    INCLUDE "${SRC}"
    DEFINE OBJ_DEF)

assertProperty(objlib TYPE OBJECT_LIBRARY)
assertAlias(Rcm::objlib objlib)
assertPropertyContains(objlib INTERFACE_INCLUDE_DIRECTORIES "${SRC}")
assertPropertyContains(objlib INTERFACE_COMPILE_DEFINITIONS OBJ_DEF)
assertPropertyContains(objlib LINK_LIBRARIES prof)