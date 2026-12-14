include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupEmbedCase()

add_executable(app "${SRC}/options.c")
rcmEmbedFiles(TARGET app FILES "${DATA}/a.txt")
rcmEmbedFiles(TARGET app HEADER res/data.h PREFIX res_ NULL_TERMINATE
    FILES "${DATA}/b.txt" AS second "${DATA}/empty.txt")
add_test(NAME run_options COMMAND app)