include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupEmbedCase()

set(bytes "${CMAKE_CURRENT_BINARY_DIR}/bytes.bin")
add_executable(gen "${SRC}/gen_bytes.c")
add_custom_command(OUTPUT "${bytes}" COMMAND gen "${bytes}" DEPENDS gen VERBATIM)

add_executable(app "${SRC}/binary.c")
rcmEmbedFiles(TARGET app FILES "${bytes}")
add_test(NAME run_binary COMMAND app)