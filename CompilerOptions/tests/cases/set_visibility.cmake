include("${SRC}/../helpers.cmake")

add_library(libPrivate STATIC "${SRC}/main.c")
add_library(libPublic STATIC "${SRC}/main.c")
add_library(libInterface STATIC "${SRC}/main.c")
add_library(libNoop STATIC "${SRC}/main.c")

rcmSetCompilerOptions(libPrivate OPTIONS PIC FOR GCC)
rcmSetCompilerOptions(libPublic PUBLIC OPTIONS PIC FOR GCC)
rcmSetCompilerOptions(libInterface INTERFACE OPTIONS PIC FOR GCC)
rcmSetCompilerOptions(libNoop OPTIONS PIC FOR MSVC)

expectedFlags(c C -fPIC)
expectedFlags(cxx CXX -fPIC)

assertProperty(libPrivate COMPILE_OPTIONS "${c};${cxx}")
assertProperty(libPrivate INTERFACE_COMPILE_OPTIONS "")
assertProperty(libPublic COMPILE_OPTIONS "${c};${cxx}")
assertProperty(libPublic INTERFACE_COMPILE_OPTIONS "${c};${cxx}")
assertProperty(libInterface COMPILE_OPTIONS "")
assertProperty(libInterface INTERFACE_COMPILE_OPTIONS "${c};${cxx}")
assertProperty(libNoop COMPILE_OPTIONS "")
assertProperty(libNoop INTERFACE_COMPILE_OPTIONS "")