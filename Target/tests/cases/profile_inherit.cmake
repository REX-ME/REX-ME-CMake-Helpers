rcmConfigureProfile(base DEFINE BASE_DEF)
rcmConfigureProfile(extra DEFINE EXTRA_DEF)
rcmConfigureProfile(derived INHERIT base LINK extra DEFINE DERIVED_DEF)

assertProperty(derived INTERFACE_LINK_LIBRARIES "base;extra")
assertProperty(derived INTERFACE_COMPILE_DEFINITIONS DERIVED_DEF)