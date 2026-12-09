# Builds the expected generator expressions for <flags> restricted to <lang>.
function(expectedFlags outVar lang)
    set(result "")
    foreach(flag IN LISTS ARGN)
        list(APPEND result "$<$<COMPILE_LANGUAGE:${lang}>:${flag}>")
    endforeach()
    set(${outVar} "${result}" PARENT_SCOPE)
endfunction()