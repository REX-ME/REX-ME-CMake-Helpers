include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupEmbedCase()
enable_language(CXX)

add_executable(app "${SRC}/cxx.cpp")
rcmEmbedFiles(TARGET app FILES "${DATA}/a.txt")
add_test(NAME run_cxx COMMAND app)