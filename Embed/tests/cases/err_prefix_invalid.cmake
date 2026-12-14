include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupEmbedCase()
add_executable(app "${SRC}/main.c")
rcmEmbedFiles(TARGET app PREFIX 1BAD FILES "${DATA}/a.txt")
