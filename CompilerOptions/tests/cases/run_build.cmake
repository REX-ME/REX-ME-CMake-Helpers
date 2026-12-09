add_executable(app "${SRC}/main.c")
rcmSetCompilerOptions(app OPTIONS WARN_STRICT WARN_ERROR OPT_BALANCED DEBUG_INFO UTF8)