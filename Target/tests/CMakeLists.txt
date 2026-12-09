rcmAddScriptTest(Target unit)

rcmAddCaseTest(Target profile_basic)
rcmAddCaseTest(Target profile_inherit)
rcmAddCaseTest(Target object_basic)
rcmAddCaseTest(Target library_variants)
rcmAddCaseTest(Target library_includes)
rcmAddCaseTest(Target executable_alias)
rcmAddCaseTest(Target test_registration)

rcmAddCaseTest(Target run_integration RUN CTEST)
rcmAddCaseTest(Target run_object_link RUN CTEST)
rcmAddCaseTest(Target run_failure RUN CTEST FAILS_WITH "always_fails (Failed)")

rcmAddCaseTest(Target err_duplicate_target
    FAILS_WITH "rcmConfigureProfile(dup): Target 'dup' already exists.")
rcmAddCaseTest(Target err_unknown_keyword
    FAILS_WITH "rcmAddLibrary(foo): Unknown arguments" "did you mean 'SOURCES'")
rcmAddCaseTest(Target err_missing_value
    FAILS_WITH "rcmAddLibrary(foo): Missing values for keyword(s): INCLUDE")
rcmAddCaseTest(Target err_no_sources
    FAILS_WITH "rcmAddExecutable(foo): Argument 'SOURCES' must have at least one value!")
rcmAddCaseTest(Target err_static_and_shared
    FAILS_WITH "rcmAddLibrary(foo): Use 'STATIC' OR 'SHARED'")
rcmAddCaseTest(Target err_alias_namespace
    FAILS_WITH "rcmAddLibrary(foo): Alias 'plain' does not match a namespace.")
rcmAddCaseTest(Target err_alias_exists
    FAILS_WITH "rcmAddLibrary(second): Target 'X::dup' already exists.")
rcmAddCaseTest(Target err_profile_missing
    FAILS_WITH "rcmAddLibrary(foo): Target 'nope' does not exist.")
rcmAddCaseTest(Target err_inherit_missing
    FAILS_WITH "rcmConfigureProfile(p): Target 'nope' does not exist.")