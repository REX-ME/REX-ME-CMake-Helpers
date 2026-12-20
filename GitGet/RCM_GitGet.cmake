#[[
===============================================================================
RCM Helpers: GitGet
Part of REX-ME CMake Helpers (RCM)
===============================================================================
Fetches a Git repository into a local directory via FetchContent and adds it
to the build. If the target directory already exists, it compares the local
HEAD against the remote ref and re-clones on mismatch.

Public API:
  - rcmGitRepoGet
]]

include_guard(GLOBAL)
cmake_minimum_required(VERSION 3.20 FATAL_ERROR)
include(FetchContent)

# Sets <out> to the commit the remote ref <ref> points to (empty if unknown or unreachable).
# Annotated tags are peeled, so the result is comparable with `git rev-parse HEAD`.
function(__rcmGitGetRemoteHash out dir git ref)
    set(${out} "" PARENT_SCOPE)

    # A full commit hash needs no lookup
    string(LENGTH "${ref}" len)
    if((len EQUAL 40 OR len EQUAL 64) AND ref MATCHES "^[0-9a-f]+$")
        set(${out} "${ref}" PARENT_SCOPE)
        return()
    endif()

    execute_process(
        COMMAND "${git}" ls-remote --exit-code origin "refs/tags/${ref}^{}" "refs/tags/${ref}" "refs/heads/${ref}"
        WORKING_DIRECTORY "${dir}"
        TIMEOUT 10
        RESULT_VARIABLE rc
        OUTPUT_VARIABLE info
        ERROR_QUIET
    )
    if(NOT rc EQUAL 0 OR NOT info)
        return()
    endif()

    set(peeled "")
    set(tag "")
    set(head "")
    string(REPLACE "\n" ";" lines "${info}")
    foreach(line IN LISTS lines)
        if(line MATCHES "^([0-9a-f]+)[ \t]+refs/tags/.*\\^\\{\\}$")
            set(peeled "${CMAKE_MATCH_1}")
        elseif(line MATCHES "^([0-9a-f]+)[ \t]+refs/tags/")
            set(tag "${CMAKE_MATCH_1}")
        elseif(line MATCHES "^([0-9a-f]+)[ \t]+refs/heads/")
            set(head "${CMAKE_MATCH_1}")
        endif()
    endforeach()

    # Tags win over branches, like in `git checkout <name>`
    if(peeled)
        set(${out} "${peeled}" PARENT_SCOPE)
    elseif(tag)
        set(${out} "${tag}" PARENT_SCOPE)
    else()
        set(${out} "${head}" PARENT_SCOPE)
    endif()
endfunction()

#[[
Fetches a Git repository into a local directory, updates it if the remote ref changed, and adds it to the build.
rcmGitRepoGet(
    <name>
    REPO <url>
    [TAG <branchOrTag>]
    [SHALLOW]
    [TO <dir>]
    [GIT <gitPath>]
)
]]
macro(rcmGitRepoGet name)
    cmake_parse_arguments(_ARG "SHALLOW" "REPO;TAG;TO;GIT" "" ${ARGN})
    get_property(_ALREADY_FETCHED GLOBAL PROPERTY "_RCM_GITGET_ADDED_${name}")
    if(_ALREADY_FETCHED)
        message(WARNING "rcmGitRepoGet(${name}): Repository '${name}' was already added in this configure run. Skipping duplicate call!")
    else()
        set_property(GLOBAL PROPERTY "_RCM_GITGET_ADDED_${name}" TRUE)
        if(_ARG_UNPARSED_ARGUMENTS)
            message(FATAL_ERROR "rcmGitRepoGet(${name}): Unknown argument(s): ${_ARG_UNPARSED_ARGUMENTS}")
        endif()

        if(_ARG_KEYWORDS_MISSING_VALUES)
            message(FATAL_ERROR "rcmGitRepoGet(${name}): Missing value(s) for keyword(s): ${_ARG_KEYWORDS_MISSING_VALUES}")
        endif()

        if(NOT _ARG_REPO)
            message(FATAL_ERROR "rcmGitRepoGet(${name}): Argument 'REPO' is required!")
        endif()

        if(_ARG_TO)
            set(_TARGET_DIR "${_ARG_TO}")
        else()
            set(_TARGET_DIR "${PROJECT_SOURCE_DIR}/third-party/${name}")
        endif()

        if(_ARG_TAG)
            set(_TAG "${_ARG_TAG}")
        else()
            set(_TAG "master")
        endif()

        if(_ARG_SHALLOW)
            set(_SHALLOW TRUE)
        else()
            set(_SHALLOW FALSE)
        endif()

        set(_GIT_CACHED FALSE)
        if(DEFINED CACHE{GIT_EXECUTABLE})
            set(_GIT_CACHED TRUE)
            set(_OLD_GIT "$CACHE{GIT_EXECUTABLE}")
        endif()

        if(_ARG_GIT)
            set(GIT_EXECUTABLE "${_ARG_GIT}" CACHE FILEPATH "Git executable" FORCE)
        else()
            find_package(Git QUIET)
        endif()

        if(NOT GIT_EXECUTABLE OR NOT EXISTS "${GIT_EXECUTABLE}")
            message(FATAL_ERROR "rcmGitRepoGet(${name}): Git executable not found!")
        endif()

        if(EXISTS "${_TARGET_DIR}/.git")
            execute_process(
                COMMAND "${GIT_EXECUTABLE}" rev-parse HEAD
                WORKING_DIRECTORY "${_TARGET_DIR}"
                OUTPUT_VARIABLE _LOCAL_HASH
                OUTPUT_STRIP_TRAILING_WHITESPACE
                ERROR_QUIET
            )
            __rcmGitGetRemoteHash(_REMOTE_HASH "${_TARGET_DIR}" "${GIT_EXECUTABLE}" "${_TAG}")

            if(_REMOTE_HASH)
                if(NOT "${_LOCAL_HASH}" STREQUAL "${_REMOTE_HASH}")
                    execute_process(
                        COMMAND "${GIT_EXECUTABLE}" status --porcelain
                        WORKING_DIRECTORY "${_TARGET_DIR}"
                        OUTPUT_VARIABLE _DIRTY_STATUS
                        OUTPUT_STRIP_TRAILING_WHITESPACE
                        ERROR_QUIET
                    )
                    if(_DIRTY_STATUS)
                        message(WARNING "rcmGitRepoGet(${name}): Remote ref '${_TAG}' updated, but '${_TARGET_DIR}' has uncommitted changes. Skipping re-fetch!")
                    else()
                        message(STATUS "rcmGitRepoGet(${name}): Remote ref '${_TAG}' updated, re-fetching...")
                        file(REMOVE_RECURSE "${_TARGET_DIR}")
                        file(REMOVE_RECURSE "${CMAKE_BINARY_DIR}/_deps/${name}-subbuild")
                    endif()
                endif()
            endif()

        endif()

        if(NOT EXISTS "${_TARGET_DIR}/CMakeLists.txt")
            FetchContent_Declare(${name}
                GIT_REPOSITORY "${_ARG_REPO}"
                GIT_TAG        "${_TAG}"
                GIT_SHALLOW    ${_SHALLOW}
                SOURCE_DIR     "${_TARGET_DIR}"
            )
            FetchContent_MakeAvailable(${name})
        else()
            add_subdirectory("${_TARGET_DIR}" "${CMAKE_BINARY_DIR}/_deps/${name}-build")
        endif()

        if(_ARG_GIT)
            if(_GIT_CACHED)
                set(GIT_EXECUTABLE "${_OLD_GIT}" CACHE FILEPATH "Git executable" FORCE)
            else()
                unset(GIT_EXECUTABLE CACHE)
            endif()
        endif()
    endif()

    unset(_ARG_SHALLOW)
    unset(_ARG_REPO)
    unset(_ARG_TAG)
    unset(_ARG_TO)
    unset(_ARG_GIT)
    unset(_ARG_UNPARSED_ARGUMENTS)
    unset(_ARG_KEYWORDS_MISSING_VALUES)
    unset(_TARGET_DIR)
    unset(_TAG)
    unset(_SHALLOW)
    unset(_GIT_CACHED)
    unset(_OLD_GIT)
    unset(_LOCAL_HASH)
    unset(_NET_STATUS)
    unset(_REMOTE_INFO)
    unset(_REMOTE_HASH)
    unset(_DIRTY_STATUS)
    unset(_ALREADY_FETCHED)
endmacro()
