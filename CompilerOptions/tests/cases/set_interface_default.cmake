include("${SRC}/../helpers.cmake")

add_library(profile INTERFACE)
rcmSetCompilerOptions(profile OPTIONS PIC FOR GCC)

expectedFlags(c C -fPIC)
expectedFlags(cxx CXX -fPIC)
assertProperty(profile INTERFACE_COMPILE_OPTIONS "${c};${cxx}")