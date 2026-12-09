set(_RCM_TESTING_DIR "${CMAKE_CURRENT_LIST_DIR}")

set(_RCM_TEST_FORWARD "-G|${CMAKE_GENERATOR}")
foreach(_var IN ITEMS CMAKE_C_COMPILER CMAKE_MAKE_PROGRAM CMAKE_TOOLCHAIN_FILE)
    if(NOT "${${_var}}" STREQUAL "")
        string(APPEND _RCM_TEST_FORWARD "|-D${_var}=${${_var}}")
    endif()
endforeach()

function(_rcmTestModuleFile module out)
    set(_file "${PROJECT_SOURCE_DIR}/${module}/RCM_${module}.cmake")
    if(NOT EXISTS "${_file}")
        message(FATAL_ERROR "No module file for '${module}': ${_file}")
    endif()
    set(${out} "${_file}" PARENT_SCOPE)
endfunction()

#[[
Registers a script-mode test: runs <dir>/<script>.cmake with RCM_MODULE set to the module file.
rcmAddScriptTest(<module> <script>)
]]
function(rcmAddScriptTest module script)
    _rcmTestModuleFile(${module} _module_file)
    set(_script_file "${CMAKE_CURRENT_SOURCE_DIR}/${script}.cmake")
    if(NOT EXISTS "${_script_file}")
        message(FATAL_ERROR "rcmAddScriptTest: missing ${_script_file}")
    endif()

    add_test(NAME ${module}.${script}
        COMMAND "${CMAKE_COMMAND}" "-DRCM_MODULE=${_module_file}" -P "${_script_file}")
    set_tests_properties(${module}.${script} PROPERTIES LABELS "${module}" TIMEOUT 120)
endfunction()

#[[
Registers a case test: <dir>/cases/<case>.cmake is included by a throwaway project that
has the module loaded. FAILS_WITH turns it into an expected-failure test; every given
text must appear in the output (whitespace-insensitive).
rcmAddCaseTest(<module> <case> [RUN <CONFIGURE|BUILD|CTEST>] [FAILS_WITH <text>...])
]]
function(rcmAddCaseTest module case)
    cmake_parse_arguments(PARSE_ARGV 2 ARG "" "RUN" "FAILS_WITH")
    if(NOT ARG_RUN)
        set(ARG_RUN CONFIGURE)
    endif()
    if(NOT ARG_RUN MATCHES "^(CONFIGURE|BUILD|CTEST)$")
        message(FATAL_ERROR "rcmAddCaseTest(${case}): invalid RUN '${ARG_RUN}'")
    endif()

    _rcmTestModuleFile(${module} _module_file)
    set(_case_file "${CMAKE_CURRENT_SOURCE_DIR}/cases/${case}.cmake")
    if(NOT EXISTS "${_case_file}")
        message(FATAL_ERROR "rcmAddCaseTest: missing ${_case_file}")
    endif()

    set(_expect PASS)
    if(ARG_FAILS_WITH)
        set(_expect FAIL)
    endif()
    list(JOIN ARG_FAILS_WITH "|" _needles)

    add_test(NAME ${module}.${case}
        COMMAND "${CMAKE_COMMAND}"
        "-DCASE=${_case_file}"
        "-DMODULE=${_module_file}"
        "-DPROJECT_DIR=${_RCM_TESTING_DIR}/CaseProject"
        "-DWORK_DIR=${CMAKE_BINARY_DIR}/rcm_tests/${module}/${case}"
        "-DRUN=${ARG_RUN}"
        "-DEXPECT=${_expect}"
        "-DEXPECT_OUTPUT=${_needles}"
        "-DCTEST_COMMAND=${CMAKE_CTEST_COMMAND}"
        "-DFORWARD=${_RCM_TEST_FORWARD}"
        -P "${_RCM_TESTING_DIR}/RunCase.cmake")
    set_tests_properties(${module}.${case} PROPERTIES LABELS "${module}" TIMEOUT 300)
endfunction()