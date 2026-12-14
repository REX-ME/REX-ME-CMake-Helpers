include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupEmbedCase()
add_executable(app "${SRC}/main.c")
rcmEmbedFiles(TARGET app HEADER ../x.h FILES "${DATA}/a.txt")
