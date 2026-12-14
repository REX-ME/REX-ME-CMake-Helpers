include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupEmbedCase()

add_executable(app "${SRC}/basic.c")
rcmEmbedFiles(TARGET app FILES "${DATA}/a.txt" "${DATA}/b.txt")
add_test(NAME run_basic COMMAND app)