include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupEmbedCase()
add_executable(app "${SRC}/main.c")
rcmEmbedFiles(TARGET ghost FILES "${DATA}/a.txt")
