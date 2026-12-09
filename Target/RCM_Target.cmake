#[[
===============================================================================
RCM Helpers: Target
Part of REX-ME CMake Helpers (RCM)
===============================================================================
Provides clean, declarative CMake functions for defining reusable build
profiles, object libraries, static/shared libraries, executables, and CTest
targets with strict argument validation.

Public API:
  - rcmConfigureProfile
  - rcmConfigureObject
  - rcmAddLibrary
  - rcmAddExecutable
  - rcmAddTest
===============================================================================
]]
include_guard(GLOBAL)
cmake_minimum_required(VERSION 3.20 FATAL_ERROR)

#[[
Computes the Damerau-Levenshtein edit distance between STR1 and STR2,
aborting early and returning 999 if the distance exceeds 2.
]]
function(__rcmDamerauLevenshteinMax2 STR1 STR2 OUT_DIST)
    string(LENGTH "${STR1}" LEN1)
    string(LENGTH "${STR2}" LEN2)

    # Early exit if length difference alone makes distance <= 2 impossible
    math(EXPR LEN_DIFF "${LEN1} - ${LEN2}")
    if(LEN_DIFF LESS -2 OR LEN_DIFF GREATER 2)
        set(${OUT_DIST} 999 PARENT_SCOPE)
        return()
    endif()

    # Pre-split strings into character lists to avoid repeated string(SUBSTRING) calls
    set(CHARS1 "")
    if(LEN1 GREATER 0)
        math(EXPR LAST1 "${LEN1} - 1")
        foreach(i RANGE 0 ${LAST1})
            string(SUBSTRING "${STR1}" ${i} 1 C)
            list(APPEND CHARS1 "${C}")
        endforeach()
    endif()

    set(CHARS2 "")
    if(LEN2 GREATER 0)
        math(EXPR LAST2 "${LEN2} - 1")
        foreach(i RANGE 0 ${LAST2})
            string(SUBSTRING "${STR2}" ${i} 1 C)
            list(APPEND CHARS2 "${C}")
        endforeach()
    endif()

    foreach(j RANGE 0 ${LEN2})
        set(D_0_${j} ${j})
    endforeach()

    if(LEN1 GREATER 0)
        foreach(i RANGE 1 ${LEN1})
            set(D_${i}_0 ${i})
            set(MIN_IN_ROW 999)
            math(EXPR I_IDX "${i} - 1")
            list(GET CHARS1 ${I_IDX} C1)

            if(LEN2 GREATER 0)
                foreach(j RANGE 1 ${LEN2})
                    math(EXPR J_IDX "${j} - 1")
                    list(GET CHARS2 ${J_IDX} C2)

                    if("${C1}" STREQUAL "${C2}")
                        set(COST 0)
                    else()
                        set(COST 1)
                    endif()

                    math(EXPR PREV_I "${i} - 1")
                    math(EXPR PREV_J "${j} - 1")

                    math(EXPR DEL "${D_${PREV_I}_${j}} + 1")
                    math(EXPR INS "${D_${i}_${PREV_J}} + 1")
                    math(EXPR SUB "${D_${PREV_I}_${PREV_J}} + ${COST}")

                    set(VAL ${DEL})
                    if(INS LESS VAL)
                        set(VAL ${INS})
                    endif()
                    if(SUB LESS VAL)
                        set(VAL ${SUB})
                    endif()
                    # Check adjacent character transposition (Damerau extension)
                    if(i GREATER 1 AND j GREATER 1)
                        math(EXPR PREV2_I "${i} - 2")
                        math(EXPR PREV2_J "${j} - 2")
                        list(GET CHARS1 ${PREV2_I} C1_PREV)
                        list(GET CHARS2 ${PREV2_J} C2_PREV)

                        if("${C1}" STREQUAL "${C2_PREV}" AND "${C1_PREV}" STREQUAL "${C2}")
                            math(EXPR TRANS "${D_${PREV2_I}_${PREV2_J}} + ${COST}")
                            if(TRANS LESS VAL)
                                set(VAL ${TRANS})
                            endif()
                        endif()
                    endif()

                    set(D_${i}_${j} ${VAL})
                    if(VAL LESS MIN_IN_ROW)
                        set(MIN_IN_ROW ${VAL})
                    endif()
                endforeach()
            endif()
            # Abort early if every cell in the current row already exceeds max distance
            if(MIN_IN_ROW GREATER 2)
                set(${OUT_DIST} 999 PARENT_SCOPE)
                return()
            endif()
        endforeach()
    endif()

    set(${OUT_DIST} ${D_${LEN1}_${LEN2}} PARENT_SCOPE)
endfunction()

#[[
Finds the closest matching keyword from VALID_WORD_LIST within an edit distance of 2.
Sets OUT_MATCH to the best candidate, or empty string if none is close enough.
]]
function(__rcmSolve INCORRECT_WORD VALID_WORD_LIST OUT_MATCH)
    set(BEST_MATCH "")
    set(BEST_DIST 3)

    foreach(WORD IN LISTS VALID_WORD_LIST)
        if("${INCORRECT_WORD}" STREQUAL "${WORD}")
            set(${OUT_MATCH} "${WORD}" PARENT_SCOPE)
            return()
        endif()

        __rcmDamerauLevenshteinMax2("${INCORRECT_WORD}" "${WORD}" DIST)
        if(DIST LESS BEST_DIST)
            set(BEST_DIST ${DIST})
            set(BEST_MATCH "${WORD}")
        endif()
    endforeach()
    set(${OUT_MATCH} "${BEST_MATCH}" PARENT_SCOPE)
endfunction()

#[[
Parses caller arguments (skipping ARGV0 as the target name) into ARG_* variables
and fails with typo suggestions on unknown keywords or missing keyword values.
]]
macro(__rcmParseArgAndCheck OPTIONS ONE_VALUE_ARGUMENTS MULTI_VALUE_ARGUMENTS)
    cmake_parse_arguments(PARSE_ARGV 1 ARG "${OPTIONS}" "${ONE_VALUE_ARGUMENTS}" "${MULTI_VALUE_ARGUMENTS}")

    if(ARG_UNPARSED_ARGUMENTS)
        set(ALL_VALID_KEYWORDS ${OPTIONS} ${ONE_VALUE_ARGUMENTS} ${MULTI_VALUE_ARGUMENTS})

        set(ERROR_DETAILS "")
        foreach(UNKNOWN_ARG IN LISTS ARG_UNPARSED_ARGUMENTS)
            __rcmSolve("${UNKNOWN_ARG}" "${ALL_VALID_KEYWORDS}" SUGGESTION)

            if(SUGGESTION)
                list(APPEND ERROR_DETAILS "  - '${UNKNOWN_ARG}' (did you mean '${SUGGESTION}'?)")
            else()
                list(APPEND ERROR_DETAILS "  - '${UNKNOWN_ARG}'")
            endif()
        endforeach()

        string(JOIN "\n" ERROR_TEXT ${ERROR_DETAILS})
        message(FATAL_ERROR "${CMAKE_CURRENT_FUNCTION}(${name}): Unknown arguments:\n${ERROR_TEXT}")
    endif()

    if(ARG_KEYWORDS_MISSING_VALUES)
        string(JOIN ", " MISSING_TEXT ${ARG_KEYWORDS_MISSING_VALUES})
        message(FATAL_ERROR "${CMAKE_CURRENT_FUNCTION}(${name}): Missing values for keyword(s): ${MISSING_TEXT}")
    endif()
endmacro()

# Fails if any given target already exists.
macro(__rcmCheckTargetExists)
    foreach(_target IN ITEMS ${ARGV})
        if(TARGET "${_target}")
            message(FATAL_ERROR "${CMAKE_CURRENT_FUNCTION}(${name}): Target '${_target}' already exists.")
        endif()
    endforeach()
endmacro()

# Fails if any given target does not exist (pass unquoted lists so empty lists are skipped).
macro(__rcmCheckTargetNotExists)
    foreach(_target IN ITEMS ${ARGV})
        if(NOT TARGET "${_target}")
            message(FATAL_ERROR "${CMAKE_CURRENT_FUNCTION}(${name}): Target '${_target}' does not exist.")
        endif()
    endforeach()
endmacro()

# Validates and creates a namespaced ALIAS target for an existing library or executable.
macro(__rcmAddAlias target alias)
    if(NOT "${alias}" STREQUAL "")
        __rcmCheckTargetExists("${alias}")
        if(NOT "${alias}" MATCHES "::")
            message(FATAL_ERROR "${CMAKE_CURRENT_FUNCTION}(${name}): Alias '${alias}' does not match a namespace.")
        endif()

        get_target_property(_targetType "${target}" TYPE)
        if(_targetType STREQUAL "EXECUTABLE")
            add_executable("${alias}" ALIAS "${target}")
        else()
            add_library("${alias}" ALIAS "${target}")
        endif()
    endif()
endmacro()

#[[
Defines a reusable build configuration containing include paths, preprocessor definitions,
link dependencies, compiler flags, and linker flags
rcmConfigureProfile(
    <name>
    [INHERIT <baseProfile>...]
    [INCLUDE <dir>...]
    [DEFINE <definition>...]
    [LINK <targetOrLibrary>...]
    [OPTIONS <flag>...]
    [LINK_OPTIONS <linkerFlag>...]
)
]]
function(rcmConfigureProfile name)
    __rcmCheckTargetExists(${name})

    __rcmParseArgAndCheck("" "" "INHERIT;INCLUDE;DEFINE;LINK;OPTIONS;LINK_OPTIONS")

    add_library(${name} INTERFACE)
    if(ARG_INHERIT OR ARG_LINK)
        __rcmCheckTargetNotExists(${ARG_INHERIT})
        target_link_libraries(${name} INTERFACE ${ARG_INHERIT} ${ARG_LINK})
    endif()
    if(ARG_INCLUDE)
        target_include_directories(${name} INTERFACE ${ARG_INCLUDE})
    endif()
    if(ARG_DEFINE)
        target_compile_definitions(${name} INTERFACE ${ARG_DEFINE})
    endif()
    if(ARG_OPTIONS)
        target_compile_options(${name} INTERFACE ${ARG_OPTIONS})
    endif()
    if(ARG_LINK_OPTIONS)
        target_link_options(${name} INTERFACE ${ARG_LINK_OPTIONS})
    endif()
endfunction()

#[[
Creates a reusable OBJECT library compiled once and linkable via LINK (and optionally exposed via ALIAS).
rcmConfigureObject(
    <name>
    [ALIAS <namespace::alias>]
    SOURCES <file>...
    [PROFILE <profileName>...]
    [INCLUDE <dir>...]
    [LINK <targetOrLibrary>...]
    [DEFINE <definition>...]
    [OPTIONS <flag>...]
)
]]
function(rcmConfigureObject name)
    __rcmCheckTargetExists(${name})
    __rcmParseArgAndCheck("" "ALIAS" "SOURCES;PROFILE;INCLUDE;LINK;DEFINE;OPTIONS")

    if(NOT ARG_SOURCES)
        message(FATAL_ERROR "rcmConfigureObject(${name}): Argument 'SOURCES' must have at least one value!")
    endif()

    add_library(${name} OBJECT)
    target_sources(${name} PRIVATE ${ARG_SOURCES})

    __rcmAddAlias(${name} "${ARG_ALIAS}")

    if(ARG_PROFILE OR ARG_LINK)
        __rcmCheckTargetNotExists(${ARG_PROFILE})
        target_link_libraries(${name} PUBLIC ${ARG_PROFILE} ${ARG_LINK})
    endif()
    if(ARG_INCLUDE)
        target_include_directories(${name} PUBLIC ${ARG_INCLUDE})
    endif()
    if(ARG_DEFINE)
        target_compile_definitions(${name} PUBLIC ${ARG_DEFINE})
    endif()
    if(ARG_OPTIONS)
        target_compile_options(${name} PRIVATE ${ARG_OPTIONS})
    endif()
endfunction()

#[[
Creates a STATIC or SHARED library target (defaults to STATIC).
Defines _RCM_SHARED_ or _RCM_STATIC_ as PUBLIC when DEFINE_LINKAGE is specified
rcmAddLibrary(
    <name>
    [DEFINE_LINKAGE]
    [{STATIC | SHARED}]
    [ALIAS <namespace::alias>]
    SOURCES <file>...
    [PROFILE <profileName>...]
    [PUBLIC_INCLUDE <dir>...]
    [INCLUDE <dir>...]
    [DEFINE <definition>...]
    [LINK <targetOrLibrary>...]
    [OPTIONS <flag>...]
    [LINK_OPTIONS <linkerFlag>...]
)
]]
function(rcmAddLibrary name)
    __rcmCheckTargetExists(${name})
    __rcmParseArgAndCheck("DEFINE_LINKAGE;STATIC;SHARED" "ALIAS" "SOURCES;PROFILE;PUBLIC_INCLUDE;INCLUDE;DEFINE;LINK;OPTIONS;LINK_OPTIONS")

    if(NOT ARG_SOURCES)
        message(FATAL_ERROR "rcmAddLibrary(${name}): Argument 'SOURCES' must have at least one value!")
    endif()

    if(ARG_SHARED AND ARG_STATIC)
        message(FATAL_ERROR "rcmAddLibrary(${name}): Use 'STATIC' OR 'SHARED'")
    endif()

    if(ARG_SHARED)
        add_library(${name} SHARED)
        if(ARG_DEFINE_LINKAGE)
            target_compile_definitions(${name} PUBLIC _RCM_SHARED_)
        endif()
    else()
        add_library(${name} STATIC)
        if(ARG_DEFINE_LINKAGE)
            target_compile_definitions(${name} PUBLIC _RCM_STATIC_)
        endif()
    endif()

    __rcmAddAlias(${name} "${ARG_ALIAS}")

    target_sources(${name} PRIVATE ${ARG_SOURCES})

    if(ARG_PROFILE OR ARG_LINK)
        __rcmCheckTargetNotExists(${ARG_PROFILE})
        target_link_libraries(${name} PRIVATE ${ARG_PROFILE} ${ARG_LINK})
    endif()
    if(ARG_PUBLIC_INCLUDE)
        target_include_directories(${name} PUBLIC ${ARG_PUBLIC_INCLUDE})
    endif()
    if(ARG_INCLUDE)
        target_include_directories(${name} PRIVATE ${ARG_INCLUDE})
    endif()
    if(ARG_DEFINE)
        target_compile_definitions(${name} PRIVATE ${ARG_DEFINE})
    endif()
    if(ARG_OPTIONS)
        target_compile_options(${name} PRIVATE ${ARG_OPTIONS})
    endif()
    if(ARG_LINK_OPTIONS)
        target_link_options(${name} PRIVATE ${ARG_LINK_OPTIONS})
    endif()
endfunction()

#[[
Creates an executable target
rcmAddExecutable(
    <name>
    [ALIAS <namespace::alias>]
    SOURCES <file>...
    [PROFILE <profileName>...]
    [INCLUDE <dir>...]
    [DEFINE <definition>...]
    [LINK <targetOrLibrary>...]
    [OPTIONS <flag>...]
    [LINK_OPTIONS <linkerFlag>...]
)
]]
function(rcmAddExecutable name)
    __rcmCheckTargetExists(${name})
    __rcmParseArgAndCheck("" "ALIAS" "SOURCES;PROFILE;INCLUDE;DEFINE;LINK;OPTIONS;LINK_OPTIONS")

    if(NOT ARG_SOURCES)
        message(FATAL_ERROR "rcmAddExecutable(${name}): Argument 'SOURCES' must have at least one value!")
    endif()

    add_executable(${name})
    __rcmAddAlias(${name} "${ARG_ALIAS}")

    target_sources(${name} PRIVATE ${ARG_SOURCES})

    if(ARG_PROFILE OR ARG_LINK)
        __rcmCheckTargetNotExists(${ARG_PROFILE})
        target_link_libraries(${name} PRIVATE ${ARG_PROFILE} ${ARG_LINK})
    endif()
    if(ARG_INCLUDE)
        target_include_directories(${name} PRIVATE ${ARG_INCLUDE})
    endif()
    if(ARG_DEFINE)
        target_compile_definitions(${name} PRIVATE ${ARG_DEFINE})
    endif()
    if(ARG_OPTIONS)
        target_compile_options(${name} PRIVATE ${ARG_OPTIONS})
    endif()
    if(ARG_LINK_OPTIONS)
        target_link_options(${name} PRIVATE ${ARG_LINK_OPTIONS})
    endif()
endfunction()

#[[
Creates a test executable target and registers it with CTest.
rcmAddTest(
    <name>
    SOURCES <file>...
    [PROFILE <profileName>...]
    [INCLUDE <dir>...]
    [DEFINE <definition>...]
    [LINK <targetOrLibrary>...]
    [OPTIONS <flag>...]
    [LINK_OPTIONS <linkerFlag>...]
    [ARGS <arg>...]
    [LABELS <label>...]
    [WORKING_DIRECTORY <dir>]
)
]]
function(rcmAddTest name)
    __rcmCheckTargetExists(${name})
    __rcmParseArgAndCheck("" "WORKING_DIRECTORY" "SOURCES;PROFILE;INCLUDE;DEFINE;LINK;OPTIONS;LINK_OPTIONS;ARGS;LABELS")

    if(NOT ARG_SOURCES)
        message(FATAL_ERROR "rcmAddTest(${name}): Argument 'SOURCES' must have at least one value!")
    endif()

    # We DON'T use rcmAddExecutable because values could be empty
    add_executable(${name})
    target_sources(${name} PRIVATE ${ARG_SOURCES})
    if(ARG_PROFILE OR ARG_LINK)
        __rcmCheckTargetNotExists(${ARG_PROFILE})
        target_link_libraries(${name} PRIVATE ${ARG_PROFILE} ${ARG_LINK})
    endif()
    if(ARG_INCLUDE)
        target_include_directories(${name} PRIVATE ${ARG_INCLUDE})
    endif()
    if(ARG_DEFINE)
        target_compile_definitions(${name} PRIVATE ${ARG_DEFINE})
    endif()
    if(ARG_OPTIONS)
        target_compile_options(${name} PRIVATE ${ARG_OPTIONS})
    endif()
    if(ARG_LINK_OPTIONS)
        target_link_options(${name} PRIVATE ${ARG_LINK_OPTIONS})
    endif()

    add_test(NAME ${name} COMMAND ${name} ${ARG_ARGS})
    if(ARG_LABELS)
        set_tests_properties(${name} PROPERTIES LABELS "${ARG_LABELS}")
    endif()
    if(ARG_WORKING_DIRECTORY)
        set_tests_properties(${name} PROPERTIES WORKING_DIRECTORY "${ARG_WORKING_DIRECTORY}")
    endif()
endfunction()