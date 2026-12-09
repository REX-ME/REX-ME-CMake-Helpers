#[[
===============================================================================
RCM Helpers: CompilerOptions
Part of REX-ME CMake Helpers (RCM)
===============================================================================
Maps abstract option keywords to the flags of the selected compiler. Flags are
wrapped in $<COMPILE_LANGUAGE:...> expressions, so they only reach C/C++ sources
and never assembler, resource or other non-C-family files of the same target.

Public API:
  - rcmGetCompilerOptions
  - rcmSetCompilerOption

Keywords:
  Warnings:      WARN_DEFAULT WARN_STRICT WARN_EXTRA WARN_ALL WARN_ERROR WARN_OFF
  Optimization:  OPT_NONE OPT_DEBUG OPT_BALANCED OPT_SPEED OPT_SIZE NATIVE_ARCH FAST_MATH
  Debugging:     DEBUG_INFO DEBUG_FULL FRAME_POINTER
  Code-gen/ABI:  UTF8 PIC HIDE_SYMBOLS STACK_PROTECT
  C++ only:      NO_EXCEPTIONS NO_RTTI MSVC_RUNTIME_INFO
===============================================================================
]]
include_guard(GLOBAL)
cmake_minimum_required(VERSION 3.20 FATAL_ERROR)

#[[
Registers <keyword> in the option table. GNU_LIKE sets GCC and CLANG at once, an
explicit GCC/CLANG list overrides it. A compiler without flags means "no-op".
LANGUAGES defaults to C;CXX.
]]
function(__rcmCompilerOptionDefine keyword)
    cmake_parse_arguments(PARSE_ARGV 1 ARG "" "" "LANGUAGES;GNU_LIKE;GCC;CLANG;MSVC")
    if(NOT ARG_LANGUAGES)
        set(ARG_LANGUAGES C CXX)
    endif()
    if(NOT ARG_GCC)
        set(ARG_GCC ${ARG_GNU_LIKE})
    endif()
    if(NOT ARG_CLANG)
        set(ARG_CLANG ${ARG_GNU_LIKE})
    endif()

    # Global properties instead of variables: the module may be included from any
    # directory scope, but include_guard(GLOBAL) runs this table setup only once.
    set_property(GLOBAL APPEND PROPERTY __RCM_OPTION_KEYWORDS "${keyword}")
    set_property(GLOBAL PROPERTY __RCM_OPTION_${keyword}_LANGUAGES "${ARG_LANGUAGES}")
    set_property(GLOBAL PROPERTY __RCM_OPTION_${keyword}_GCC "${ARG_GCC}")
    set_property(GLOBAL PROPERTY __RCM_OPTION_${keyword}_CLANG "${ARG_CLANG}")
    set_property(GLOBAL PROPERTY __RCM_OPTION_${keyword}_MSVC "${ARG_MSVC}")
endfunction()

# Warnings
__rcmCompilerOptionDefine(WARN_DEFAULT GNU_LIKE -Wall -Wextra MSVC /W3)
__rcmCompilerOptionDefine(WARN_STRICT  GNU_LIKE -Wall -Wextra -Wpedantic MSVC /W4)
__rcmCompilerOptionDefine(WARN_EXTRA   GNU_LIKE -Wshadow -Wconversion -Wdouble-promotion -Wformat=2
    MSVC /w14242 /w14254 /w14263 /w14287)
__rcmCompilerOptionDefine(WARN_ALL     GCC -Wall -Wextra -Wpedantic -Wshadow -Wconversion
    CLANG -Weverything
    MSVC /Wall)
__rcmCompilerOptionDefine(WARN_ERROR   GNU_LIKE -Werror MSVC /WX)
__rcmCompilerOptionDefine(WARN_OFF     GNU_LIKE -w MSVC /W0)

# Optimization
__rcmCompilerOptionDefine(OPT_NONE     GNU_LIKE -O0 MSVC /Od)
__rcmCompilerOptionDefine(OPT_DEBUG    GNU_LIKE -Og MSVC /Od)
__rcmCompilerOptionDefine(OPT_BALANCED GNU_LIKE -O2 MSVC /O2)
__rcmCompilerOptionDefine(OPT_SPEED    GNU_LIKE -O3 MSVC /O2)
__rcmCompilerOptionDefine(OPT_SIZE     GNU_LIKE -Os MSVC /O1)
__rcmCompilerOptionDefine(NATIVE_ARCH  GNU_LIKE -march=native MSVC /arch:AVX2)
__rcmCompilerOptionDefine(FAST_MATH    GNU_LIKE -ffast-math MSVC /fp:fast)

# Debugging
__rcmCompilerOptionDefine(DEBUG_INFO    GNU_LIKE -g MSVC /Z7)
__rcmCompilerOptionDefine(DEBUG_FULL    GNU_LIKE -g3 MSVC /Z7)
__rcmCompilerOptionDefine(FRAME_POINTER GNU_LIKE -fno-omit-frame-pointer MSVC /Oy-)

# Code generation and ABI
__rcmCompilerOptionDefine(UTF8          GCC -finput-charset=UTF-8 -fexec-charset=UTF-8 MSVC /utf-8)
__rcmCompilerOptionDefine(PIC           GNU_LIKE -fPIC)
__rcmCompilerOptionDefine(HIDE_SYMBOLS  GNU_LIKE -fvisibility=hidden)
__rcmCompilerOptionDefine(STACK_PROTECT GNU_LIKE -fstack-protector-strong MSVC /GS)

# C++ only
__rcmCompilerOptionDefine(NO_EXCEPTIONS LANGUAGES CXX GNU_LIKE -fno-exceptions MSVC /EHs-c-)
__rcmCompilerOptionDefine(NO_RTTI LANGUAGES CXX GNU_LIKE -fno-rtti MSVC /GR-)
__rcmCompilerOptionDefine(MSVC_RUNTIME_INFO LANGUAGES CXX MSVC /permissive- /Zc:__cplusplus)

function(__rcmCompilerOptionFamily lang outFamily)
    set(id "${CMAKE_${lang}_COMPILER_ID}")
    if("${id}" STREQUAL "GNU")
        set(family GCC)
    elseif("${id}" STREQUAL "AppleClang")
        set(family APPLECLANG)
    elseif("${id}" STREQUAL "Clang")
        # clang-cl reports ID "Clang" but takes MSVC-style flags
        if("${CMAKE_${lang}_COMPILER_FRONTEND_VARIANT}" STREQUAL "MSVC")
            set(family MSVC)
        else()
            set(family CLANG)
        endif()
    elseif("${id}" STREQUAL "MSVC")
        set(family MSVC)
    else()
        message(FATAL_ERROR "Unsupported ${lang} compiler '${id}'. Select a compiler explicitly via FOR.")
    endif()
    set(${outFamily} "${family}" PARENT_SCOPE)
endfunction()

macro(__rcmCompilerOptionCheckArgs label)
    if(ARG_UNPARSED_ARGUMENTS)
        list(JOIN ARG_UNPARSED_ARGUMENTS ", " _unparsedText)
        message(FATAL_ERROR "${label}: Unknown arguments: '${_unparsedText}'.")
    endif()
    if(ARG_KEYWORDS_MISSING_VALUES)
        list(JOIN ARG_KEYWORDS_MISSING_VALUES ", " _missingText)
        message(FATAL_ERROR "${label}: Missing values for keyword(s): ${_missingText}")
    endif()
endmacro()

function(__rcmCompilerOptionResolve caller outVar compiler options)
    if("${compiler}" STREQUAL "")
        set(compiler SELECTED)
    endif()
    set(validCompilers SELECTED GCC CLANG MSVC APPLECLANG)
    if(NOT "${compiler}" IN_LIST validCompilers)
        list(JOIN validCompilers ", " validText)
        message(FATAL_ERROR "${caller}: Unknown compiler '${compiler}'. Allowed: ${validText}.")
    endif()
    if("${options}" STREQUAL "")
        message(FATAL_ERROR "${caller}: OPTIONS must be set.")
    endif()

    get_property(knownKeywords GLOBAL PROPERTY __RCM_OPTION_KEYWORDS)
    foreach(keyword IN LISTS options)
        if(NOT "${keyword}" IN_LIST knownKeywords)
            list(JOIN knownKeywords ", " knownText)
            message(FATAL_ERROR "${caller}: Unknown option keyword '${keyword}'. Valid keywords: ${knownText}.")
        endif()
    endforeach()

    set(langFamilies "")
    if("${compiler}" STREQUAL "SELECTED")
        get_property(enabledLanguages GLOBAL PROPERTY ENABLED_LANGUAGES)
        foreach(lang IN ITEMS C CXX)
            if("${lang}" IN_LIST enabledLanguages)
                __rcmCompilerOptionFamily(${lang} family)
                list(APPEND langFamilies "${lang}:${family}")
            endif()
        endforeach()
        if(NOT langFamilies)
            message(FATAL_ERROR "${caller}: FOR SELECTED requires C or CXX to be an enabled language.")
        endif()
    else()
        set(langFamilies "C:${compiler}" "CXX:${compiler}")
    endif()

    set(result "")
    foreach(keyword IN LISTS options)
        get_property(keywordLanguages GLOBAL PROPERTY __RCM_OPTION_${keyword}_LANGUAGES)
        foreach(pair IN LISTS langFamilies)
            string(REPLACE ":" ";" parts "${pair}")
            list(GET parts 0 lang)
            list(GET parts 1 family)
            if(NOT "${lang}" IN_LIST keywordLanguages)
                continue()
            endif()
            if("${family}" STREQUAL "APPLECLANG")
                set(family CLANG)
            endif()
            get_property(flags GLOBAL PROPERTY __RCM_OPTION_${keyword}_${family})
            foreach(flag IN LISTS flags)
                # One expression per flag: a ';' inside $<...> would be split when the list is expanded
                list(APPEND result "$<$<COMPILE_LANGUAGE:${lang}>:${flag}>")
            endforeach()
        endforeach()
    endforeach()

    set(${outVar} "${result}" PARENT_SCOPE)
endfunction()

#[[
Resolves abstract compiler option keywords into concrete compiler-specific flags and
stores them in <outVar> (in the caller's scope). The result is a list of generator
expressions restricted to the languages a keyword applies to, intended for
target_compile_options(). Keywords without an equivalent for the compiler yield nothing.
Defaults to FOR SELECTED: the compiler ID of each enabled language (C, CXX) is used.
rcmGetCompilerOptions(
    <outVar>
    OPTIONS <optionKeyword>...
    [FOR {SELECTED | GCC | CLANG | MSVC | APPLECLANG}]
)
]]
function(rcmGetCompilerOptions outVar)
    if("${outVar}" STREQUAL "")
        message(FATAL_ERROR "rcmGetCompilerOptions(): <outVar> must be set.")
    endif()

    cmake_parse_arguments(PARSE_ARGV 1 ARG "" "FOR" "OPTIONS")
    __rcmCompilerOptionCheckArgs("rcmGetCompilerOptions(${outVar})")

    __rcmCompilerOptionResolve("rcmGetCompilerOptions(${outVar})" result "${ARG_FOR}" "${ARG_OPTIONS}")
    set(${outVar} "${result}" PARENT_SCOPE)
endfunction()

#[[
Applies resolved compiler flags directly to <target> using target_compile_options.
Defaults to FOR SELECTED and to PRIVATE visibility (INTERFACE for INTERFACE libraries,
where PRIVATE is not allowed).
rcmSetCompilerOptions(
    <target>
    [{PRIVATE | PUBLIC | INTERFACE}]
    OPTIONS <optionKeyword>...
    [FOR {SELECTED | GCC | CLANG | MSVC | APPLECLANG}]
)
]]
function(rcmSetCompilerOptions target)
    if("${target}" STREQUAL "")
        message(FATAL_ERROR "rcmSetCompilerOptions(): <target> must be set.")
    endif()

    cmake_parse_arguments(PARSE_ARGV 1 ARG "PRIVATE;PUBLIC;INTERFACE" "FOR" "OPTIONS")
    __rcmCompilerOptionCheckArgs("rcmSetCompilerOptions(${target})")

    if(NOT TARGET "${target}")
        message(FATAL_ERROR "rcmSetCompilerOptions(${target}): Target '${target}' does not exist.")
    endif()

    set(visibilities "")
    foreach(candidate IN ITEMS PRIVATE PUBLIC INTERFACE)
        if(ARG_${candidate})
            list(APPEND visibilities ${candidate})
        endif()
    endforeach()
    list(LENGTH visibilities visibilityCount)
    if(visibilityCount GREATER 1)
        message(FATAL_ERROR "rcmSetCompilerOptions(${target}): Use only one of PRIVATE, PUBLIC or INTERFACE.")
    endif()

    if(visibilityCount EQUAL 1)
        set(visibility ${visibilities})
    else()
        get_target_property(targetType "${target}" TYPE)
        if("${targetType}" STREQUAL "INTERFACE_LIBRARY")
            set(visibility INTERFACE)
        else()
            set(visibility PRIVATE)
        endif()
    endif()

    __rcmCompilerOptionResolve("rcmSetCompilerOptions(${target})" flags "${ARG_FOR}" "${ARG_OPTIONS}")
    if(NOT "${flags}" STREQUAL "")
        target_compile_options(${target} ${visibility} ${flags})
    endif()
endfunction()