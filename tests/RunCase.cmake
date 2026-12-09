foreach(_var IN ITEMS CASE MODULE PROJECT_DIR WORK_DIR CTEST_COMMAND)
    if(NOT DEFINED ${_var})
        message(FATAL_ERROR "RunCase: ${_var} is required")
    endif()
endforeach()
if(NOT RUN)
    set(RUN CONFIGURE)
endif()
if(NOT EXPECT)
    set(EXPECT PASS)
endif()

string(REPLACE "|" ";" _forward "${FORWARD}")
set(_build_dir "${WORK_DIR}/build")
file(REMOVE_RECURSE "${WORK_DIR}")
file(MAKE_DIRECTORY "${WORK_DIR}")

set(_log "")
set(_rc 0)

function(_step title)
    execute_process(COMMAND ${ARGN}
        RESULT_VARIABLE _step_rc
        OUTPUT_VARIABLE _step_out
        ERROR_VARIABLE _step_out)
    set(_log "${_log}\n=== ${title} (exit ${_step_rc}) ===\n${_step_out}" PARENT_SCOPE)
    set(_rc "${_step_rc}" PARENT_SCOPE)
endfunction()

set(_configure -S "${PROJECT_DIR}" -B "${_build_dir}"
    "-DRCM_MODULE=${MODULE}" "-DRCM_CASE=${CASE}" ${_forward})
if(RUN STREQUAL "CONFIGURE")
    list(APPEND _configure -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY)
endif()
_step(configure "${CMAKE_COMMAND}" ${_configure})

if(_rc EQUAL 0 AND NOT RUN STREQUAL "CONFIGURE")
    _step(build "${CMAKE_COMMAND}" --build "${_build_dir}" --config Debug)
endif()
if(_rc EQUAL 0 AND RUN STREQUAL "CTEST")
    _step(ctest "${CTEST_COMMAND}" --test-dir "${_build_dir}" -C Debug
        --output-on-failure --no-tests=error)
endif()

set(_problems "")
if(EXPECT STREQUAL "PASS" AND NOT _rc EQUAL 0)
    string(APPEND _problems "expected success, last step exited with: ${_rc}\n")
elseif(EXPECT STREQUAL "FAIL" AND _rc EQUAL 0)
    string(APPEND _problems "expected failure, but everything succeeded\n")
endif()

string(REGEX REPLACE "[ \t\r\n]+" " " _flat_log "${_log}")
string(REPLACE "|" ";" _needles "${EXPECT_OUTPUT}")
foreach(_needle IN LISTS _needles)
    string(REGEX REPLACE "[ \t\r\n]+" " " _flat_needle "${_needle}")
    string(FIND "${_flat_log}" "${_flat_needle}" _pos)
    if(_pos EQUAL -1)
        string(APPEND _problems "output does not contain: ${_needle}\n")
    endif()
endforeach()

if(NOT "${_problems}" STREQUAL "")
    message(FATAL_ERROR "Case '${CASE}' failed:\n${_problems}${_log}")
endif()