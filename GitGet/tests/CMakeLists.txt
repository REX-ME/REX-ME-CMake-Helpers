rcmAddCaseTest(GitGet clone_basic)
rcmAddCaseTest(GitGet shallow_and_tag)
rcmAddCaseTest(GitGet already_up_to_date)
rcmAddCaseTest(GitGet remote_updated)
rcmAddCaseTest(GitGet dirty_skip_update)
rcmAddCaseTest(GitGet custom_git_restore)

rcmAddCaseTest(GitGet err_unknown_arg
    FAILS_WITH "rcmGitRepoGet(foo): Unknown argument(s): FOOBAR")
rcmAddCaseTest(GitGet err_missing_value
    FAILS_WITH "rcmGitRepoGet(foo): Missing value(s) for keyword(s): TAG")
rcmAddCaseTest(GitGet err_no_repo
    FAILS_WITH "rcmGitRepoGet(foo): Argument 'REPO' is required!")
rcmAddCaseTest(GitGet err_git_not_found
    FAILS_WITH "rcmGitRepoGet(foo): Git executable not found!")