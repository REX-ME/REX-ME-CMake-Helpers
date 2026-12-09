rcmConfigureProfile(base
    INCLUDE "${SRC}"
    DEFINE BASE_DEF
    OPTIONS -DBASE_OPT
    LINK_OPTIONS -Wl,--rcm)

assertProperty(base TYPE INTERFACE_LIBRARY)
assertProperty(base INTERFACE_INCLUDE_DIRECTORIES "${SRC}")
assertProperty(base INTERFACE_COMPILE_DEFINITIONS BASE_DEF)
assertProperty(base INTERFACE_COMPILE_OPTIONS -DBASE_OPT)
assertProperty(base INTERFACE_LINK_OPTIONS -Wl,--rcm)