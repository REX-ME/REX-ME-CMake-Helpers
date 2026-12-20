# REX-ME CMake Helpers

RCM is a set of small CMake modules for C and C++ projects: target wrappers, compiler options, generated build information and embedded files. They follow one convention, validate their arguments strictly and report mistakes with a clear error message. Every function is covered by tests that run in CI.

Each module is a single file, `<Name>/RCM_<Name>.cmake`, without dependencies on other modules. You can install it per user and load it with `find_package(RCM)`, or just copy the one file into your project (see [Without the installer](docs/installation.html#no-installer)).

Requires CMake 3.20 or newer.

## Modules

| Module            | Provides                                                         |
|-------------------|------------------------------------------------------------------|
| `Target`          | Wrappers for objects, libraries, executables, tests, profiles    |
| `CompilerOptions` | `rcmGetCompilerOptions`, `rcmSetCompilerOptions`                 |
| `BuildConfig`     | `rcmGenerateBuildInfo`: generated header with build information  |
| `Embed`           | `rcmEmbedFiles`: embed files as byte arrays                      |
| `GitGet`          | `rcmGitRepoGet`: fetch, update, and integrate external Git repositories |

## Installation

Every module gets its own installer, plus an `All` installer containing everything. All installers can be built on any host.

```sh
cmake -S . -B build
cmake --build build --target rcm_installers
```

The installers are written to `build/rcm_installers`:

| **Platform** |	**File** |
|-----------|--------------------------|
|Windows|	RCM_<Name>_Setup.exe |
|Linux|	RCM_<Name>_Setup.sh|
|macOS|	RCM_<Name>_Setup.command|

Run an installer to install for the current user. No administrator rights are needed. All installers accept `--silent`, `--uninstall` and `--help`. The installers are tested in CI on Linux, macOS and Windows.

The Windows installers need a C compiler on the build host: the native one, or a MinGW cross compiler. If none is found, they are skipped with a warning. Use `-DRCM_INSTALLER_PLATFORMS="linux;macos"` to build only some platforms.

Prebuilt installers are attached to every [release](https://github.com/REX-ME/REX-ME-CMake-Helpers/releases).

## Usage

```cmake
find_package(RCM COMPONENTS CompilerOptions REQUIRED)

add_executable(app main.c)
rcmSetCompilerOptions(app PRIVATE OPTIONS WARN_STRICT OPT_SPEED)
```

## Tests

```sh
cmake -S . -B build
ctest --test-dir build --output-on-failure -j8
```

Use `-DRCM_BUILD_TESTING=OFF` to skip the tests. They are never part of the installers.

## Documentation

The documentation is in [docs/](./docs). It is a static site and can be opened directly in a browser or served with GitHub Pages.

## Adding a module

1. Create `<Name>/RCM_<Name>.cmake` with `include_guard(GLOBAL)` and uniquely prefixed function names.
2. Optionally add tests in `Name>/tests/`.
3. Add a page in `docs/` and an entry in `docs/assets/nav.js`.

The installer and test targets are picked up automatically.

## License

Licensed under the [Apache License, Version 2.0](./LICENSE).