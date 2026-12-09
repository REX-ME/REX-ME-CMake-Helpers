include("${SRC}/../helpers.cmake")

expectedFlags(cxxOnly CXX -fno-rtti)
rcmGetCompilerOptions(rtti OPTIONS NO_RTTI FOR GCC)
assertEqual("${rtti}" "${cxxOnly}" "NO_RTTI is C++ only")

rcmGetCompilerOptions(noopGcc OPTIONS MSVC_RUNTIME_INFO FOR GCC)
assertEqual("${noopGcc}" "" "MSVC_RUNTIME_INFO is a no-op for GCC")

rcmGetCompilerOptions(noopMsvc OPTIONS PIC FOR MSVC)
assertEqual("${noopMsvc}" "" "PIC is a no-op for MSVC")

rcmGetCompilerOptions(noopClang OPTIONS UTF8 FOR CLANG)
assertEqual("${noopClang}" "" "UTF8 is a no-op for CLANG")

# The case project only enables C, so SELECTED must never emit CXX-only flags
rcmGetCompilerOptions(selected OPTIONS NO_RTTI NO_EXCEPTIONS)
assertEqual("${selected}" "" "C++ keywords with only C enabled")