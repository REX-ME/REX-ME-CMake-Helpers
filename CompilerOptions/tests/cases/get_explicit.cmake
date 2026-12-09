include("${SRC}/../helpers.cmake")

expectedFlags(c C -Wall -Wextra)
expectedFlags(cxx CXX -Wall -Wextra)
rcmGetCompilerOptions(gcc OPTIONS WARN_DEFAULT FOR GCC)
assertEqual("${gcc}" "${c};${cxx}" "WARN_DEFAULT for GCC")

rcmGetCompilerOptions(clang OPTIONS WARN_DEFAULT FOR CLANG)
assertEqual("${clang}" "${c};${cxx}" "WARN_DEFAULT for CLANG")

rcmGetCompilerOptions(apple OPTIONS WARN_DEFAULT FOR APPLECLANG)
assertEqual("${apple}" "${clang}" "APPLECLANG uses the CLANG flags")

expectedFlags(cMsvc C /W3)
expectedFlags(cxxMsvc CXX /W3)
rcmGetCompilerOptions(msvc OPTIONS WARN_DEFAULT FOR MSVC)
assertEqual("${msvc}" "${cMsvc};${cxxMsvc}" "WARN_DEFAULT for MSVC")

expectedFlags(cAll C -Wall -Wextra -Wpedantic -Wshadow -Wconversion)
expectedFlags(cxxAll CXX -Wall -Wextra -Wpedantic -Wshadow -Wconversion)
rcmGetCompilerOptions(gccAll OPTIONS WARN_ALL FOR GCC)
assertEqual("${gccAll}" "${cAll};${cxxAll}" "WARN_ALL for GCC")

expectedFlags(cEverything C -Weverything)
expectedFlags(cxxEverything CXX -Weverything)
rcmGetCompilerOptions(clangAll OPTIONS WARN_ALL FOR CLANG)
assertEqual("${clangAll}" "${cEverything};${cxxEverything}" "WARN_ALL for CLANG")