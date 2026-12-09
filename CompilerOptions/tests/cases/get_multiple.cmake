include("${SRC}/../helpers.cmake")

expectedFlags(cSpeed C -O3)
expectedFlags(cxxSpeed CXX -O3)
expectedFlags(cDebug C -g)
expectedFlags(cxxDebug CXX -g)
rcmGetCompilerOptions(flags OPTIONS OPT_SPEED DEBUG_INFO FOR GCC)
assertEqual("${flags}" "${cSpeed};${cxxSpeed};${cDebug};${cxxDebug}" "keyword order")