rcmAddCaseTest(CompilerOptions get_explicit)
rcmAddCaseTest(CompilerOptions get_language_scope)
rcmAddCaseTest(CompilerOptions get_multiple)
rcmAddCaseTest(CompilerOptions get_selected)
rcmAddCaseTest(CompilerOptions set_visibility)
rcmAddCaseTest(CompilerOptions set_interface_default)

rcmAddCaseTest(CompilerOptions run_build RUN BUILD)

rcmAddCaseTest(CompilerOptions err_unknown_keyword
    FAILS_WITH "rcmGetCompilerOptions(out): Unknown option keyword 'WARN_TYPO'")
rcmAddCaseTest(CompilerOptions err_missing_options
    FAILS_WITH "rcmGetCompilerOptions(out): OPTIONS must be set.")
rcmAddCaseTest(CompilerOptions err_invalid_for
    FAILS_WITH "rcmGetCompilerOptions(out): Unknown compiler 'ICC'")
rcmAddCaseTest(CompilerOptions err_for_missing_value
    FAILS_WITH "rcmGetCompilerOptions(out): Missing values for keyword(s): FOR")
rcmAddCaseTest(CompilerOptions err_stray_argument
    FAILS_WITH "rcmGetCompilerOptions(out): Unknown arguments: 'stray'")
rcmAddCaseTest(CompilerOptions err_multiple_visibility
    FAILS_WITH "rcmSetCompilerOptions(t): Use only one of PRIVATE, PUBLIC or INTERFACE.")
rcmAddCaseTest(CompilerOptions err_target_missing
    FAILS_WITH "rcmSetCompilerOptions(nope): Target 'nope' does not exist.")