cmake_minimum_required(VERSION 3.20)

if(CMAKE_SCRIPT_MODE_FILE AND RCM_EMBED_RUN_GENERATOR)
    string(REPLACE "|" ";" _files "${RCM_EMBED_FILES}")
    string(REPLACE "|" ";" _symbols "${RCM_EMBED_SYMBOLS}")

    set(_row "")
    foreach(_n RANGE 1 16)
        string(APPEND _row "0x[0-9a-f][0-9a-f],")
    endforeach()

    file(WRITE "${RCM_EMBED_OUTPUT}" "#include \"${RCM_EMBED_HEADER}\"\n\n")
    list(LENGTH _files _count)
    math(EXPR _last "${_count} - 1")
    foreach(_i RANGE ${_last})
        list(GET _files ${_i} _file)
        list(GET _symbols ${_i} _symbol)
        file(READ "${_file}" _hex HEX)
        string(LENGTH "${_hex}" _hexLength)
        math(EXPR _size "${_hexLength} / 2")
        if(RCM_EMBED_NULL_TERMINATE OR _size EQUAL 0)
            string(APPEND _hex "00")
        endif()
        string(REGEX REPLACE "([0-9a-f][0-9a-f])" "0x\\1," _array "${_hex}")
        string(REGEX REPLACE "(${_row})" "\\1\n" _array "${_array}")
        file(APPEND "${RCM_EMBED_OUTPUT}"
            "const unsigned char ${_symbol}[] = {\n${_array}\n};\n"
            "const size_t ${_symbol}_size = ${_size};\n\n")
    endforeach()
    return()
endif()

include_guard(GLOBAL)

# Candidate directories below <module dir>/bin for this host, most specific first.
function(__rcm_embed_hostDirs result)
    string(TOLOWER "${CMAKE_HOST_SYSTEM_PROCESSOR}" _cpu)
    if(_cpu MATCHES "^(amd64|x86_64|x64)$")
        set(_arch x64)
    elseif(_cpu MATCHES "^(arm64|aarch64)$")
        set(_arch arm64)
    else()
        set(${result} "" PARENT_SCOPE)
        return()
    endif()

    set(_dirs "")
    if(CMAKE_HOST_WIN32)
        list(APPEND _dirs "windows-${_arch}")
        if(_arch STREQUAL "arm64")
            list(APPEND _dirs windows-x64)   # runs emulated
        endif()
    elseif(CMAKE_HOST_APPLE)
        list(APPEND _dirs macos-universal)
    elseif(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
        list(APPEND _dirs "linux-${_arch}")
    endif()
    set(${result} "${_dirs}" PARENT_SCOPE)
endfunction()

# Returns the path of a working prebuilt rcm_embed_tool, or an empty string.
function(__rcm_embed_findPrebuilt result)
    set(${result} "" PARENT_SCOPE)

    set(_explicit FALSE)
    if(RCM_EMBED_TOOL)
        if(NOT EXISTS "${RCM_EMBED_TOOL}")
            message(FATAL_ERROR "rcmEmbedFiles(): RCM_EMBED_TOOL '${RCM_EMBED_TOOL}' does not exist.")
        endif()
        set(_explicit TRUE)
        set(_candidates "${RCM_EMBED_TOOL}")
    else()
        __rcm_embed_hostDirs(_dirs)
        set(_candidates "")
        foreach(_dir IN LISTS _dirs)
            list(APPEND _candidates
                "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/bin/${_dir}/rcm_embed_tool${CMAKE_HOST_EXECUTABLE_SUFFIX}")
        endforeach()
    endif()

    foreach(_candidate IN LISTS _candidates)
        if(NOT EXISTS "${_candidate}")
            continue()
        endif()
        execute_process(COMMAND "${_candidate}" --version
            RESULT_VARIABLE _rc OUTPUT_VARIABLE _out ERROR_QUIET)
        if(_rc EQUAL 0 AND _out MATCHES "^rcm_embed_tool ")
            set(${result} "${_candidate}" PARENT_SCOPE)
            return()
        endif()
        if(_explicit)
            message(FATAL_ERROR "rcmEmbedFiles(): RCM_EMBED_TOOL '${_candidate}' is not a working rcm_embed_tool.")
        endif()
        message(STATUS "rcmEmbedFiles(): ignoring '${_candidate}' (does not run on this host)")
    endforeach()
endfunction()

# Prepares the target rcm_embed_tool (prebuilt binary or built from src/) and returns whether
# the tool can be used. Lookup order: RCM_EMBED_TOOL, <module dir>/bin/<os>-<arch>,
# <module dir>/src built with the C compiler, otherwise the script generator.
function(__rcm_embed_useTool result)
    set(_mode AUTO)
    if(DEFINED RCM_EMBED_GENERATOR)
        set(_mode "${RCM_EMBED_GENERATOR}")
    endif()
    if(NOT _mode MATCHES "^(AUTO|TOOL|SCRIPT)$")
        message(FATAL_ERROR "rcmEmbedFiles(): Invalid RCM_EMBED_GENERATOR '${_mode}' (expected AUTO, TOOL or SCRIPT).")
    endif()

    set(${result} FALSE PARENT_SCOPE)
    if(_mode STREQUAL "SCRIPT")
        return()
    endif()
    if(TARGET rcm_embed_tool)
        set(${result} TRUE PARENT_SCOPE)
        return()
    endif()

    __rcm_embed_findPrebuilt(_prebuilt)
    if(_prebuilt)
        add_executable(rcm_embed_tool IMPORTED GLOBAL)
        set_target_properties(rcm_embed_tool PROPERTIES IMPORTED_LOCATION "${_prebuilt}")
        set(${result} TRUE PARENT_SCOPE)
        return()
    endif()

    get_property(_languages GLOBAL PROPERTY ENABLED_LANGUAGES)
    set(_source "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/src/rcm_embed_tool.c")
    if(EXISTS "${_source}" AND "C" IN_LIST _languages
        AND (_mode STREQUAL "TOOL" OR NOT CMAKE_CROSSCOMPILING))
        add_executable(rcm_embed_tool EXCLUDE_FROM_ALL "${_source}")
        target_compile_definitions(rcm_embed_tool PRIVATE _CRT_SECURE_NO_WARNINGS)
        set_target_properties(rcm_embed_tool PROPERTIES
            RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/_rcm_gen/embed/bin")
        set(${result} TRUE PARENT_SCOPE)
        return()
    endif()

    if(_mode STREQUAL "TOOL")
        if(EXISTS "${_source}" AND NOT "C" IN_LIST _languages)
            message(FATAL_ERROR "rcmEmbedFiles(): RCM_EMBED_GENERATOR is TOOL, but the C language is not enabled.")
        endif()
        message(FATAL_ERROR "rcmEmbedFiles(): RCM_EMBED_GENERATOR is TOOL, but no rcm_embed_tool is available (no binary in '${CMAKE_CURRENT_FUNCTION_LIST_DIR}/bin', no source, RCM_EMBED_TOOL not set).")
    endif()
endfunction()

#[[
rcmEmbedFiles(TARGET <target>
              FILES <file> [AS <name>] [<file> [AS <name>] ]...
              [PREFIX <prefix>] [HEADER <path>] [NULL_TERMINATE] [PUBLIC])

Embeds files into <target> as byte arrays. The generated header only contains
extern declarations (<prefix><name>[] and <prefix><name>_size); the data lives
in a generated source file that is added to the target.
RCM_EMBED_GENERATOR (AUTO|TOOL|SCRIPT) selects how the source is generated.
]]
function(rcmEmbedFiles)
    cmake_parse_arguments(PARSE_ARGV 0 ARG "NULL_TERMINATE;PUBLIC" "TARGET;PREFIX;HEADER" "FILES")
    set(_module "${CMAKE_CURRENT_FUNCTION_LIST_FILE}")

    if(ARG_UNPARSED_ARGUMENTS)
        string(REPLACE ";" ", " _unknown "${ARG_UNPARSED_ARGUMENTS}")
        message(FATAL_ERROR "rcmEmbedFiles(): Unknown argument(s): ${_unknown}")
    endif()
    foreach(_keyword IN LISTS ARG_KEYWORDS_MISSING_VALUES)
        message(FATAL_ERROR "rcmEmbedFiles(): '${_keyword}' requires a value.")
    endforeach()
    if(NOT ARG_TARGET)
        message(FATAL_ERROR "rcmEmbedFiles(): Missing required argument 'TARGET'.")
    endif()
    if(NOT ARG_FILES)
        message(FATAL_ERROR "rcmEmbedFiles(): Missing required argument 'FILES'.")
    endif()

    if(NOT TARGET "${ARG_TARGET}")
        message(FATAL_ERROR "rcmEmbedFiles(): Target '${ARG_TARGET}' does not exist.")
    endif()
    get_target_property(_aliased "${ARG_TARGET}" ALIASED_TARGET)
    get_target_property(_imported "${ARG_TARGET}" IMPORTED)
    if(_aliased OR _imported)
        message(FATAL_ERROR "rcmEmbedFiles(): Target '${ARG_TARGET}' is an alias or imported target.")
    endif()
    get_target_property(_type "${ARG_TARGET}" TYPE)
    if(NOT _type MATCHES "^(EXECUTABLE|STATIC_LIBRARY|SHARED_LIBRARY|MODULE_LIBRARY|OBJECT_LIBRARY)$")
        message(FATAL_ERROR "rcmEmbedFiles(): Target '${ARG_TARGET}' has unsupported type '${_type}'.")
    endif()
    get_target_property(_targetDir "${ARG_TARGET}" SOURCE_DIR)
    if(NOT _targetDir STREQUAL CMAKE_CURRENT_SOURCE_DIR)
        message(FATAL_ERROR "rcmEmbedFiles(): Target '${ARG_TARGET}' is defined in another directory; call rcmEmbedFiles() from the directory that defines it.")
    endif()

    if(DEFINED ARG_PREFIX)
        set(_prefix "${ARG_PREFIX}")
    else()
        set(_prefix "rcm_embed_")
    endif()
    if(NOT _prefix MATCHES "^[A-Za-z_][A-Za-z0-9_]*$")
        message(FATAL_ERROR "rcmEmbedFiles(): Invalid C identifier prefix '${_prefix}'.")
    endif()

    if(DEFINED ARG_HEADER)
        set(_header "${ARG_HEADER}")
    else()
        set(_header "${ARG_TARGET}_embedded.h")
    endif()
    if(IS_ABSOLUTE "${_header}" OR _header MATCHES "(^|/)\\.\\.(/|$)" OR _header MATCHES "\\\\")
        message(FATAL_ERROR "rcmEmbedFiles(): Invalid header path '${_header}'.")
    endif()

    set(_files)
    set(_symbols)
    set(_awaitingName FALSE)
    foreach(_item IN LISTS ARG_FILES)
        if(_awaitingName)
            if(NOT _item MATCHES "^[A-Za-z0-9_]+$")
                message(FATAL_ERROR "rcmEmbedFiles(): Invalid symbol name '${_item}'.")
            endif()
            list(POP_BACK _symbols)
            list(APPEND _symbols "${_prefix}${_item}")
            set(_awaitingName FALSE)
        elseif(_item STREQUAL "AS")
            if(NOT _files)
                message(FATAL_ERROR "rcmEmbedFiles(): 'AS' must follow a file.")
            endif()
            set(_awaitingName TRUE)
        else()
            cmake_path(ABSOLUTE_PATH _item BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE OUTPUT_VARIABLE _path)
            if(_path MATCHES "[|]")
                message(FATAL_ERROR "rcmEmbedFiles(): Path '${_path}' must not contain '|'.")
            endif()
            get_property(_generated SOURCE "${_path}" PROPERTY GENERATED)
            if(NOT EXISTS "${_path}" AND NOT _generated)
                message(FATAL_ERROR "rcmEmbedFiles(): Input file '${_path}' does not exist.")
            endif()
            get_filename_component(_base "${_item}" NAME)
            string(REGEX REPLACE "[^A-Za-z0-9_]" "_" _base "${_base}")
            list(APPEND _files "${_path}")
            list(APPEND _symbols "${_prefix}${_base}")
        endif()
    endforeach()
    if(_awaitingName)
        message(FATAL_ERROR "rcmEmbedFiles(): 'AS' requires a name.")
    endif()

    set(_seen)
    foreach(_symbol IN LISTS _symbols)
        if(_symbol IN_LIST _seen)
            message(FATAL_ERROR "rcmEmbedFiles(): Duplicate symbol name '${_symbol}'.")
        endif()
        list(APPEND _seen "${_symbol}")
    endforeach()

    get_property(_languages GLOBAL PROPERTY ENABLED_LANGUAGES)
    if("C" IN_LIST _languages)
        set(_extension "c")
    elseif("CXX" IN_LIST _languages)
        set(_extension "cpp")
    else()
        message(FATAL_ERROR "rcmEmbedFiles(): The C or CXX language must be enabled.")
    endif()
    __rcm_embed_useTool(_useTool)

    string(MD5 _hash "${CMAKE_CURRENT_BINARY_DIR}|${ARG_TARGET}|${_header}")
    string(SUBSTRING "${_hash}" 0 12 _id)
    get_property(_generatedHeaders GLOBAL PROPERTY __RCM_EMBED_GENERATED)
    if(_id IN_LIST _generatedHeaders)
        message(FATAL_ERROR "rcmEmbedFiles(): Header '${_header}' is already generated for target '${ARG_TARGET}'.")
    endif()
    set_property(GLOBAL APPEND PROPERTY __RCM_EMBED_GENERATED "${_id}")

    string(TOUPPER "${_id}" _guard)
    set(_guard "RCM_EMBED_${_guard}_H")
    set(_dir "${CMAKE_CURRENT_BINARY_DIR}/_rcm_gen/embed/${_id}")
    set(_source "${_dir}/${_header}.${_extension}")
    get_filename_component(_headerName "${_header}" NAME)

    set(_declarations "")
    foreach(_symbol IN LISTS _symbols)
        string(APPEND _declarations
            "extern const unsigned char ${_symbol}[];\nextern const size_t ${_symbol}_size;\n")
    endforeach()
    set(_prologue [=[
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

]=])
    set(_epilogue [=[
#ifdef __cplusplus
}
#endif
]=])
    file(GENERATE OUTPUT "${_dir}/${_header}"
        CONTENT "#ifndef ${_guard}\n#define ${_guard}\n\n${_prologue}${_declarations}\n${_epilogue}\n#endif\n")

    if(ARG_NULL_TERMINATE)
        set(_terminate 1)
    else()
        set(_terminate 0)
    endif()

    if(_useTool)
        set(_pairs)
        foreach(_file _symbol IN ZIP_LISTS _files _symbols)
            list(APPEND _pairs "${_file}" "${_symbol}")
        endforeach()
        get_target_property(_toolImported rcm_embed_tool IMPORTED)
        if(_toolImported)
            get_target_property(_toolDepends rcm_embed_tool IMPORTED_LOCATION)
        else()
            set(_toolDepends rcm_embed_tool)
        endif()
        add_custom_command(
            OUTPUT "${_source}"
            COMMAND rcm_embed_tool "${_source}" "${_headerName}" "${_terminate}" ${_pairs}
            DEPENDS ${_toolDepends} ${_files} "${_module}"
            COMMENT "Embedding files into ${_header}"
            VERBATIM)
        if(NOT _toolImported)
            add_dependencies("${ARG_TARGET}" rcm_embed_tool)
        endif()
    else()
        string(REPLACE ";" "|" _filesJoined "${_files}")
        string(REPLACE ";" "|" _symbolsJoined "${_symbols}")
        add_custom_command(
            OUTPUT "${_source}"
            COMMAND "${CMAKE_COMMAND}"
            -DRCM_EMBED_RUN_GENERATOR=ON
            "-DRCM_EMBED_OUTPUT=${_source}"
            "-DRCM_EMBED_HEADER=${_headerName}"
            "-DRCM_EMBED_FILES=${_filesJoined}"
            "-DRCM_EMBED_SYMBOLS=${_symbolsJoined}"
            "-DRCM_EMBED_NULL_TERMINATE=${_terminate}"
            -P "${_module}"
            DEPENDS ${_files} "${_module}"
            COMMENT "Embedding files into ${_header}"
            VERBATIM)
    endif()

    target_sources("${ARG_TARGET}" PRIVATE "${_source}")
    if(ARG_PUBLIC)
        set(_scope PUBLIC)
    else()
        set(_scope PRIVATE)
    endif()
    target_include_directories("${ARG_TARGET}" ${_scope} "$<BUILD_INTERFACE:${_dir}>")
endfunction()