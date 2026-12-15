# Contributing

1. Create a branch `feature-<name>` from an up-to-date `main`.
2. Write the code and run the tests locally:
   `cmake -S . -B build && ctest --test-dir build --output-on-failure -j8`
3. Merge `main` into your branch, then merge your branch into `feature-test` and push it. All workflows run on that push.
4. If a workflow fails, fix it on `feature-<name>` and merge it into `feature-test` again.
5. When everything is green, open a pull request from `feature-<name>` to `main`. Documentation-only changes (`docs/`, `*.md`) can skip steps 3 and 4 and go straight to a pull request.

New modules follow the conventions in [docs/development.html](docs/development.html#adding-a-module). Every public function needs tests, including its error cases, and a documentation page.

By contributing, you agree that your contribution is licensed under the Apache License, Version 2.0.