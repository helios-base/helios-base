# Release Notes

helios-base has no official releases with version numbers.
This file summarizes the new features and the major changes.
Each item has the date when the change was made.

## Unreleased

- (2026-12-26) Added this release notes file to track new features and major changes.
- (2026-12-26) helios-base is now written in C++20.
  - Both the CMake build and the Autotools build compile helios-base with C++20 without the GNU extensions (`-std=c++20`).
    A C++20 compiler is required (the CI uses GCC 13 and 15).
  - librcsc 20261225.01 or later (the `develop` branch) is required.
    Its header files require C++20, and helios-base uses the functions added to it recently.
    helios-base cannot be compiled with an older librcsc.
  - Rebuild helios-base whenever librcsc is updated.
- (2026-12-26) Boost and zlib are no longer required to build helios-base.
  - helios-base included some Boost headers but did not use them. Now they are not included, and Boost is not checked.
    helios-base can be built also with Boost 1.89 or later, in which the Boost.System library was removed.
  - A team derived from helios-base that uses Boost in its own code must include the Boost headers directly,
    and add the check of Boost to its `CMakeLists.txt` or `configure.ac`.
  - librcsc still requires Boost (only the headers) when librcsc itself is built.
- (2026-12-26) Cleaned up the build settings.
  - The minimum required CMake version is now 3.16.
  - The checks whose results were not used are removed from `configure.ac` (the C compiler, Boost, zlib, and some C headers, types, and functions).
    `config.h` made by `configure` no longer has the macros defined by them (e.g. `HAVE_LIBZ`).
  - `configure` now stops if the header files of librcsc are not found.
  - Fixed the compile error of `./configure --enable-debug`.
  - `make dist` and `make distcheck` work again. They stopped because `NEWS` does not have the current version.
  - If you have built helios-base by Autotools in the source tree, start again from `./bootstrap`.
- (2026-12-26) Added the CI (GitHub Actions), which builds helios-base on Ubuntu 24.04 and 26.04 by CMake and Autotools.
  `test/check_cxx_standard.sh` checks that helios-base is compiled with `-std=c++20`.
