include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupEmbedCase()
add_executable(app "${SRC}/main.c")
add_subdirectory("${CMAKE_CURRENT_LIST_DIR}/../subdir" subdir)
