# cmake -DINSTALLER_DIR=<dir> -DCONSUMER_DIR=<dir> -DWORK_DIR=<dir> -P RunInstallerTest.cmake
cmake_minimum_required(VERSION 3.20)

foreach(_var INSTALLER_DIR CONSUMER_DIR WORK_DIR)
    if(NOT DEFINED ${_var})
        message(FATAL_ERROR "${_var} is required.")
    endif()
    cmake_path(ABSOLUTE_PATH ${_var} NORMALIZE)
endforeach()

set(_home "${WORK_DIR}/home")
file(REMOVE_RECURSE "${WORK_DIR}")
file(MAKE_DIRECTORY "${_home}")

set(_envPrefix)
if(CMAKE_HOST_WIN32)
    # The Windows installer ignores environment variables and writes to the real profile and HKCU.
    if(NOT "$ENV{GITHUB_ACTIONS}" STREQUAL "true")
        message(FATAL_ERROR "The Windows installer test modifies the real user profile and registry; it only runs on GitHub Actions.")
    endif()
    file(TO_CMAKE_PATH "$ENV{LOCALAPPDATA}" _localAppData)
    set(_installDir "${_localAppData}/RCM")
    set(_ext exe)
else()
    set(_envPrefix "${CMAKE_COMMAND}" -E env "HOME=${_home}" --unset=XDG_DATA_HOME)
    if(CMAKE_HOST_APPLE)
        set(_installDir "${_home}/Library/Application Support/RCM")
        set(_ext command)
    else()
        set(_installDir "${_home}/.local/share/RCM")
        set(_ext sh)
    endif()
endif()
set(_cmakeDir "${_installDir}/cmake")

function(runInstaller package outVar)
    if(CMAKE_HOST_WIN32)
        # Multi-config generators put the exe into a per-config subdirectory.
        file(GLOB_RECURSE _found "${INSTALLER_DIR}/RCM_${package}_Setup.exe")
        if(NOT _found)
            message(FATAL_ERROR "Installer RCM_${package}_Setup.exe not found in ${INSTALLER_DIR}")
        endif()
        list(GET _found 0 _exe)
        set(_command "${_exe}")
    else()
        set(_command sh "${INSTALLER_DIR}/RCM_${package}_Setup.${_ext}")
    endif()

    execute_process(COMMAND ${_envPrefix} ${_command} ${ARGN} --silent
        RESULT_VARIABLE _result OUTPUT_VARIABLE _out ERROR_VARIABLE _err)
    message(STATUS "RCM_${package} ${ARGN}:\n${_out}${_err}")
    if(NOT _result EQUAL 0)
        message(FATAL_ERROR "Installer '${package}' ${ARGN} failed (${_result}).")
    endif()
    set(${outVar} "${_out}${_err}" PARENT_SCOPE)
endfunction()

function(assertExists)
    foreach(_path IN LISTS ARGN)
        if(NOT EXISTS "${_path}")
            message(FATAL_ERROR "Expected to exist: ${_path}")
        endif()
    endforeach()
endfunction()

# The Windows uninstaller removes files with a delayed, detached process.
function(assertMissing)
    foreach(_path IN LISTS ARGN)
        foreach(_try RANGE 20)
            if(NOT EXISTS "${_path}")
                break()
            endif()
            execute_process(COMMAND "${CMAKE_COMMAND}" -E sleep 1)
        endforeach()
        if(EXISTS "${_path}")
            message(FATAL_ERROR "Expected to be removed: ${_path}")
        endif()
    endforeach()
endfunction()

function(assertContains text needle)
    string(FIND "${text}" "${needle}" _pos)
    if(_pos EQUAL -1)
        message(FATAL_ERROR "Expected '${needle}' in:\n${text}")
    endif()
endfunction()

# At least one installed rcmEmbedTool must run on this host (others may be for another architecture).
function(assertToolsRun)
    file(GLOB _tools "${_cmakeDir}/bin/*/rcmEmbedTool*")
    if(NOT _tools)
        message(FATAL_ERROR "No rcmEmbedTool installed below ${_cmakeDir}/bin")
    endif()
    set(_working 0)
    foreach(_tool IN LISTS _tools)
        execute_process(COMMAND "${_tool}" --version
            RESULT_VARIABLE _rc OUTPUT_VARIABLE _out ERROR_QUIET)
        if(_rc EQUAL 0 AND _out MATCHES "^rcmEmbedTool ")
            math(EXPR _working "${_working} + 1")
        endif()
    endforeach()
    if(_working EQUAL 0)
        message(FATAL_ERROR "None of the installed tools runs on this host: ${_tools}")
    endif()
endfunction()

function(consume label)
    cmake_parse_arguments(PARSE_ARGV 1 ARG "RUN" "FAILS_WITH" "COMPONENTS;ARGS")
    set(_build "${WORK_DIR}/consumer-${label}")
    execute_process(
        COMMAND ${_envPrefix} "${CMAKE_COMMAND}" -S "${CONSUMER_DIR}" -B "${_build}"
        "-DRCM_TEST_COMPONENTS=${ARG_COMPONENTS}" ${ARG_ARGS}
        RESULT_VARIABLE _result OUTPUT_VARIABLE _out ERROR_VARIABLE _err)
    set(_log "${_out}${_err}")

    if(ARG_FAILS_WITH)
        if(_result EQUAL 0)
            message(FATAL_ERROR "consume(${label}): configure should have failed.")
        endif()
        assertContains("${_log}" "${ARG_FAILS_WITH}")
    else()
        if(NOT _result EQUAL 0)
            message(FATAL_ERROR "consume(${label}): configure failed:\n${_log}")
        endif()
        if(ARG_RUN)
            execute_process(COMMAND ${_envPrefix} "${CMAKE_COMMAND}" --build "${_build}" --config Release
                RESULT_VARIABLE _result)
            if(NOT _result EQUAL 0)
                message(FATAL_ERROR "consume(${label}): build failed.")
            endif()
            execute_process(COMMAND ${_envPrefix} "${CMAKE_CTEST_COMMAND}" --test-dir "${_build}"
                -C Release --output-on-failure --no-tests=error
                RESULT_VARIABLE _result)
            if(NOT _result EQUAL 0)
                message(FATAL_ERROR "consume(${label}): tests failed.")
            endif()
        endif()
    endif()
    message(STATUS "consume(${label}): ok")
endfunction()

set(_notInstalled "RCM component 'Embed' is not installed.")

# 1. Single package
runInstaller(Target _log)
assertExists("${_cmakeDir}/RCM_Target.cmake" "${_cmakeDir}/RCMConfig.cmake"
    "${_installDir}/uninstall_Target.${_ext}")
assertMissing("${_cmakeDir}/bin")
consume(target COMPONENTS Target)
consume(embed-missing COMPONENTS Embed FAILS_WITH "${_notInstalled}")

# 2. Second package, built and run
runInstaller(Embed _log)
assertToolsRun()
consume(embed COMPONENTS Embed RUN)
consume(embed-tool COMPONENTS Embed RUN ARGS -DRCM_EMBED_GENERATOR=TOOL)   # src/ is not installed: needs the prebuilt
consume(both COMPONENTS Target Embed RUN)

# 3. Reinstalling does not rewrite anything
runInstaller(Embed _log)
assertContains("${_log}" "already up to date")

# 4. Uninstall one package, the other stays
runInstaller(Embed _log --uninstall)
assertMissing("${_cmakeDir}/RCM_Embed.cmake" "${_cmakeDir}/bin")

# 5. Shared modules are tracked by owner
runInstaller(All _log)
assertToolsRun()
consume(all RUN)
runInstaller(Target _log --uninstall)
assertContains("${_log}" "is kept")
assertExists("${_cmakeDir}/RCM_Target.cmake" "${_cmakeDir}/RCM_Embed.cmake")
assertToolsRun()

# 6. Uninstalling All removes everything
runInstaller(All _log --uninstall)
assertMissing("${_installDir}")
if(NOT CMAKE_HOST_WIN32)
    assertMissing("${_home}/.cmake/packages/RCM/RCM")
endif()
consume(gone FAILS_WITH "provided by \"RCM\"")

message(STATUS "All installer tests passed.")