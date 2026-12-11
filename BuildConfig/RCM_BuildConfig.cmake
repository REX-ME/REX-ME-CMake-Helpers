cmake_minimum_required(VERSION 3.20)
include_guard(GLOBAL)

function(__rcmBuildConfigCString outVar text)
    string(REPLACE "\\" "\\\\" text "${text}")
    string(REPLACE "\"" "\\\"" text "${text}")
    string(REPLACE "\n" "\\n" text "${text}")
    set(${outVar} "${text}" PARENT_SCOPE)
endfunction()

# rcmGenerateBuildInfo(TARGETS <target>...
#                      [PREFIX <prefix>]
#                      [DISABLE_RCM_PREFIX]
#                      [INCLUDE_TIMESTAMP]
#                      [INCLUDE <header>...]
#                      [CUSTOM_PREFIX <prefix>]
#                      [CUSTOM [PREFIX <prefix>] <key> <value> ...])
#
# Generates a C/C++ header with build information and adds its directory to the
# include path of every target (PRIVATE, INTERFACE for interface libraries).
# Call it after project(), because the PROJECT_* variables of the calling scope
# are used.
#
#   #include <rcm/buildInfo.h>      (default)
#   #include <buildInfo.h>          (with DISABLE_RCM_PREFIX)
#
# TARGETS             Targets that receive the header. Aliases and imported
#                     targets are rejected.
# PREFIX              Prefix of the generated macros. Default: RCM_
# DISABLE_RCM_PREFIX  Place the header at <buildInfo.h> instead of <rcm/buildInfo.h>.
# INCLUDE_TIMESTAMP   Also define <P>BUILD_TIMESTAMP, <P>BUILD_DATE and <P>BUILD_TIME
#                     (UTC). The time is taken at configure time, not at build time.
# INCLUDE             Headers included by the generated header. "<x.h>" and
#                     "\"x.h\"" are used as given, a bare name becomes "x.h".
# CUSTOM_PREFIX       Default prefix of CUSTOM macros. Default: RCM_
# CUSTOM              Must be the last keyword. Each entry is "<key> <value>" and
#                     becomes "#define <prefix><key> <value>". The value is
#                     emitted verbatim (quote strings yourself: "\"text\"").
#                     "PREFIX <prefix>" in front of an entry overrides the prefix
#                     for that entry only.
#
# Generated macros (P = PREFIX):
#   P PROJECT_NAME, PROJECT_DESCRIPTION, PROJECT_VERSION          strings
#   P VERSION_MAJOR, VERSION_MINOR, VERSION_PATCH, VERSION_TWEAK  numbers (0 if unset)
#   P BUILD_TYPE                                                  string, "" without a build type
#   P IS_DEBUG, IS_RELEASE                                        1 or 0 (Release, RelWithDebInfo, MinSizeRel)
#   P COMPILER_ID, COMPILER_VERSION                               string, of the C or C++ compiler
#   P C_STANDARD (C only), CXX_STANDARD (C++ only)                CMAKE_<LANG>_STANDARD or 0
#   P SYSTEM_NAME, SYSTEM_PROCESSOR, POINTER_SIZE
#
# Limitations: empty arguments and values containing ';' are not supported.
function(rcmGenerateBuildInfo)
    # Split CUSTOM first so that an inline PREFIX does not collide with the top-level PREFIX
    set(MAIN_ARGS "")
    set(RAW_CUSTOM "")
    set(IN_CUSTOM FALSE)

    foreach(arg IN LISTS ARGN)
        if(NOT IN_CUSTOM AND "${arg}" STREQUAL "CUSTOM")
            set(IN_CUSTOM TRUE)
        elseif(IN_CUSTOM)
            list(APPEND RAW_CUSTOM "${arg}")
        else()
            list(APPEND MAIN_ARGS "${arg}")
        endif()
    endforeach()

    cmake_parse_arguments(ARG "DISABLE_RCM_PREFIX;INCLUDE_TIMESTAMP" "PREFIX;CUSTOM_PREFIX" "TARGETS;INCLUDE" ${MAIN_ARGS})

    if(ARG_UNPARSED_ARGUMENTS)
        message(FATAL_ERROR "rcmGenerateBuildInfo(): Unknown argument(s): ${ARG_UNPARSED_ARGUMENTS}")
    endif()

    foreach(kw IN ITEMS PREFIX CUSTOM_PREFIX INCLUDE)
        if("${kw}" IN_LIST ARG_KEYWORDS_MISSING_VALUES)
            message(FATAL_ERROR "rcmGenerateBuildInfo(): '${kw}' requires a value.")
        endif()
    endforeach()

    if("${ARG_TARGETS}" STREQUAL "")
        message(FATAL_ERROR "rcmGenerateBuildInfo(): Missing required argument 'TARGETS'.")
    endif()

    foreach(tgt IN LISTS ARG_TARGETS)
        if(NOT TARGET "${tgt}")
            message(FATAL_ERROR "rcmGenerateBuildInfo(): Target '${tgt}' does not exist.")
        endif()
        get_target_property(isImported "${tgt}" IMPORTED)
        get_target_property(aliasOf "${tgt}" ALIASED_TARGET)
        if(isImported OR aliasOf)
            message(FATAL_ERROR "rcmGenerateBuildInfo(): Target '${tgt}' is an alias or imported target.")
        endif()
    endforeach()

    list(LENGTH RAW_CUSTOM customLen)
    if(IN_CUSTOM AND customLen EQUAL 0)
        message(FATAL_ERROR "rcmGenerateBuildInfo(): 'CUSTOM' keyword specified without any entries.")
    endif()

    if(NOT DEFINED ARG_PREFIX)
        set(ARG_PREFIX "RCM_")
    endif()
    if(NOT DEFINED ARG_CUSTOM_PREFIX)
        set(ARG_CUSTOM_PREFIX "RCM_")
    endif()

    foreach(p IN ITEMS ARG_PREFIX ARG_CUSTOM_PREFIX)
        if(NOT "${${p}}" MATCHES "^[A-Za-z_][A-Za-z0-9_]*$")
            message(FATAL_ERROR "rcmGenerateBuildInfo(): Invalid C macro prefix '${${p}}'.")
        endif()
    endforeach()

    set(INCLUDE_LINES "")
    if(ARG_INCLUDE)
        string(APPEND INCLUDE_LINES "\n")
        foreach(inc IN LISTS ARG_INCLUDE)
            if("${inc}" MATCHES "^[\"<].*[\">]$")
                string(APPEND INCLUDE_LINES "#include ${inc}\n")
            else()
                string(APPEND INCLUDE_LINES "#include \"${inc}\"\n")
            endif()
        endforeach()
    endif()

    set(CUSTOM_LINES "")
    if(customLen GREATER 0)
        string(APPEND CUSTOM_LINES "\n")
    endif()

    set(idx 0)
    while(idx LESS customLen)
        list(GET RAW_CUSTOM ${idx} token)
        set(effectivePrefix "${ARG_CUSTOM_PREFIX}")

        if("${token}" STREQUAL "PREFIX")
            math(EXPR idx "${idx} + 1")
            if(NOT idx LESS customLen)
                message(FATAL_ERROR "rcmGenerateBuildInfo(): 'PREFIX' inside CUSTOM requires a prefix, key and value.")
            endif()
            list(GET RAW_CUSTOM ${idx} effectivePrefix)
            math(EXPR idx "${idx} + 1")
        endif()

        math(EXPR valIdx "${idx} + 1")
        if(NOT valIdx LESS customLen)
            message(FATAL_ERROR "rcmGenerateBuildInfo(): Incomplete CUSTOM entry (expected '<key> <value>').")
        endif()

        list(GET RAW_CUSTOM ${idx} customKey)
        list(GET RAW_CUSTOM ${valIdx} customVal)

        if(NOT "${effectivePrefix}${customKey}" MATCHES "^[A-Za-z_][A-Za-z0-9_]*$")
            message(FATAL_ERROR "rcmGenerateBuildInfo(): Invalid C macro identifier '${effectivePrefix}${customKey}'.")
        endif()

        string(APPEND CUSTOM_LINES "#define ${effectivePrefix}${customKey} ${customVal}\n")
        math(EXPR idx "${idx} + 2")
    endwhile()

    foreach(part IN ITEMS MAJOR MINOR PATCH TWEAK)
        set(VER_${part} "${PROJECT_VERSION_${part}}")
        if("${VER_${part}}" STREQUAL "")
            set(VER_${part} 0)
        endif()
    endforeach()

    set(C_STD "${CMAKE_C_STANDARD}")
    set(CXX_STD "${CMAKE_CXX_STANDARD}")
    set(PTR_SIZE "${CMAKE_SIZEOF_VOID_P}")
    foreach(v IN ITEMS C_STD CXX_STD PTR_SIZE)
        if("${${v}}" STREQUAL "")
            set(${v} 0)
        endif()
    endforeach()

    __rcmBuildConfigCString(NAME_C "${PROJECT_NAME}")
    __rcmBuildConfigCString(DESCRIPTION_C "${PROJECT_DESCRIPTION}")

    set(TIMESTAMP_LINES "")
    if(ARG_INCLUDE_TIMESTAMP)
        string(TIMESTAMP TS_ISO "%Y-%m-%dT%H:%M:%SZ" UTC)
        string(TIMESTAMP TS_DATE "%Y-%m-%d" UTC)
        string(TIMESTAMP TS_TIME "%H:%M:%S" UTC)
        string(APPEND TIMESTAMP_LINES
            "\n#define ${ARG_PREFIX}BUILD_TIMESTAMP \"${TS_ISO}\"\n"
            "#define ${ARG_PREFIX}BUILD_DATE \"${TS_DATE}\"\n"
            "#define ${ARG_PREFIX}BUILD_TIME \"${TS_TIME}\"\n"
        )
    endif()

    set(HEADER_BODY
        "${INCLUDE_LINES}
#define ${ARG_PREFIX}PROJECT_NAME \"${NAME_C}\"
#define ${ARG_PREFIX}PROJECT_DESCRIPTION \"${DESCRIPTION_C}\"
#define ${ARG_PREFIX}PROJECT_VERSION \"${PROJECT_VERSION}\"
#define ${ARG_PREFIX}VERSION_MAJOR ${VER_MAJOR}
#define ${ARG_PREFIX}VERSION_MINOR ${VER_MINOR}
#define ${ARG_PREFIX}VERSION_PATCH ${VER_PATCH}
#define ${ARG_PREFIX}VERSION_TWEAK ${VER_TWEAK}

#define ${ARG_PREFIX}BUILD_TYPE \"$<CONFIG>\"
#define ${ARG_PREFIX}IS_DEBUG $<CONFIG:Debug>
#define ${ARG_PREFIX}IS_RELEASE $<CONFIG:Release,RelWithDebInfo,MinSizeRel>

#ifdef __cplusplus
    #define ${ARG_PREFIX}COMPILER_ID \"${CMAKE_CXX_COMPILER_ID}\"
    #define ${ARG_PREFIX}COMPILER_VERSION \"${CMAKE_CXX_COMPILER_VERSION}\"
    #define ${ARG_PREFIX}CXX_STANDARD ${CXX_STD}
#else /* __cplusplus */
    #define ${ARG_PREFIX}COMPILER_ID \"${CMAKE_C_COMPILER_ID}\"
    #define ${ARG_PREFIX}COMPILER_VERSION \"${CMAKE_C_COMPILER_VERSION}\"
    #define ${ARG_PREFIX}C_STANDARD ${C_STD}
#endif /* __cplusplus */

#define ${ARG_PREFIX}SYSTEM_NAME \"${CMAKE_SYSTEM_NAME}\"
#define ${ARG_PREFIX}SYSTEM_PROCESSOR \"${CMAKE_SYSTEM_PROCESSOR}\"
#define ${ARG_PREFIX}POINTER_SIZE ${PTR_SIZE}
        ${TIMESTAMP_LINES}${CUSTOM_LINES}"
    )

    string(MD5 CONTENT_HASH "${HEADER_BODY}")
    string(SUBSTRING "${CONTENT_HASH}" 0 12 SHORT_HASH)

    set(HEADER_CONTENT
        "/* Generated by RCM (REX-ME CMake Helpers) - DO NOT EDIT! */
#pragma once

#if defined(_MSC_VER) && !defined(__clang__)
    #if _MSC_VER >= 1929
        #pragma system_header
    #else
        #pragma warning(push, 0)
    #endif
#elif defined(__GNUC__) || defined(__clang__)
    #pragma GCC system_header
#endif

#ifndef RCM_BUILD_INFO_${SHORT_HASH}_H
#define RCM_BUILD_INFO_${SHORT_HASH}_H
${HEADER_BODY}
#endif

#if defined(_MSC_VER) && !defined(__clang__) && _MSC_VER < 1929
    #pragma warning(pop)
#endif
"
    )

    # $<CONFIG> is empty for single-config generators without CMAKE_BUILD_TYPE
    set(CONFIG_DIR "$<IF:$<BOOL:$<CONFIG>>,$<CONFIG>,default>")
    set(GEN_INCLUDE_DIR "${CMAKE_CURRENT_BINARY_DIR}/_rcm_gen/${SHORT_HASH}/${CONFIG_DIR}")

    if(ARG_DISABLE_RCM_PREFIX)
        set(GEN_HEADER_PATH "${GEN_INCLUDE_DIR}/buildInfo.h")
    else()
        set(GEN_HEADER_PATH "${GEN_INCLUDE_DIR}/rcm/buildInfo.h")
    endif()

    # Several calls with identical content resolve to the same output; generate it only once
    get_property(generated GLOBAL PROPERTY __RCM_BUILDCONFIG_GENERATED)
    if(NOT "${GEN_HEADER_PATH}" IN_LIST generated)
        file(GENERATE OUTPUT "${GEN_HEADER_PATH}" CONTENT "${HEADER_CONTENT}")
        set_property(GLOBAL APPEND PROPERTY __RCM_BUILDCONFIG_GENERATED "${GEN_HEADER_PATH}")
    endif()

    foreach(tgt IN LISTS ARG_TARGETS)
        get_target_property(tgtType "${tgt}" TYPE)
        if(tgtType STREQUAL "INTERFACE_LIBRARY")
            target_include_directories("${tgt}" INTERFACE "${GEN_INCLUDE_DIR}")
        else()
            target_include_directories("${tgt}" PRIVATE "${GEN_INCLUDE_DIR}")
        endif()
    endforeach()
endfunction()