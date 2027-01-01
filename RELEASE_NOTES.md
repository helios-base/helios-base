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
- (2026-12-26) CMake is now the main build system. Autotools is still supported.
  - Added `cmake-helper.sh`, which runs the frequently used CMake commands (`./cmake-helper.sh build`, `test`, `run`, etc.).
  - Added [docs/build.md](docs/build.md), which describes how to build, run, and test helios-base in detail.
  - The CMake build finds librcsc by `librcscConfig.cmake` installed by the CMake build of librcsc, or by `cmake/FindLibrcsc.cmake` if there is no such file.
    `LIBRCSC_INSTALL_DIR` and the environment variable `LIBRCSC_PREFIX` give the location of librcsc.
  - The options given by `CXXFLAGS` or `CMAKE_CXX_FLAGS` are now kept in the CMake build.
  - `compile_commands.json` is written in the build directory for editors.
  - The source tarball made by `make dist` can be built also by CMake.
- (2026-12-26) The formations and the configuration files in `build/bin` are now symbolic links to the files in `src/`, not copies.
  - The changes in `src/` are used without configuring again, and the files edited through `build/bin` are those in `src/`.
  - **If you use a build directory made before, CMake stops at the configuration**, because the copies may have been edited.
    Follow the steps shown in the message (compare the copies with `src/`, and remove them),
    or remove the build directory if you have not edited the files in it.
    See [docs/build.md](docs/build.md#moving-from-the-previous-build-directory).
- (2026-12-26) CMake and `configure` now check the version of librcsc, and stop with a message if it is older than 20261225.01.
- (2026-12-26) Added the tests run by `./cmake-helper.sh test` (CTest) and the CI:
  the programs start, the run directory `build/bin` has the files needed, CMake and Autotools build the same source files, and C++20 is used.
  `test/run_game.sh` runs a game between two teams on rcssserver, and checks that it runs to the end (not run in the CI).
- (2026-12-26) Added `make-package.sh` (also `./cmake-helper.sh package DIR`), which makes a directory of the team without symbolic links.
  It has the executables, librcsc, `start.sh`, the configuration files, and `formations-dt`, and works in another place or another computer.
  See [docs/build.md](docs/build.md#packaging).
- (2026-12-26) Added `tournament/archive.sh TEAM_NAME`, which makes an archive of the team for a tournament.
- (2026-12-26) Changed `eval/archive.sh`, which makes an archive of the team for the evaluation.
  - It uses the CMake build (`build/bin`) by default. Give `--autotools` to use the Autotools build as before.
  - It copies librcsc that the executables really use, instead of the one in `~/local/lib`.
    `LIBDIR` and `TEAMDIR` in `eval/config` are no longer used.
  - Fixed `start` in the archive: the team name in `eval/config` is used, the agents connect to the host given by the argument
    (they always connected to `localhost`), and the coach uses the correct port.
- (2026-12-26) In the CMake build, the file names in the debug logs are the paths from the directory of each program, as in the Autotools build.
  The executables no longer have the absolute path of the source tree.
- (2026-12-29) `PredictState::getPlayers()` (`src/player/planner/predict_state.h`) receives the player predicate by reference
  (`const rcsc::PlayerPredicate &`), as `rcsc::WorldModel::getPlayers()` of librcsc does, and no longer deletes it.
  A team derived from helios-base that calls it with `new` must pass the predicate as an object,
  e.g. `state.getPlayers( OpponentOrUnknownPlayerPredicate( wm ) )`. A call with `new` does not compile.
- (2026-12-29) librcsc 20261229.01 or later is now required. CMake and `configure` stop with a message if librcsc is older.
- (2026-12-29) The programs check, when they start, that librcsc loaded at run time is the same version as the one used to build them,
  and stop with a message if not (by `rcsc::check_library_version()` of librcsc).
  Another librcsc (e.g. an old one in `LD_LIBRARY_PATH`) may be loaded, because the file name of librcsc does not change with its version,
  and then the programs could work wrongly without an error.
  See [docs/build.md](docs/build.md#the-version-of-librcsc).
  The tests `library_version_*` (CTest and the CI) check it.
- (2027-01-01) Added the option `--transport udp|tcp` to `start.sh`, `keepaway.sh`, and `train.sh`.
  It is passed to the players, the coach, and the trainer, which connect to rcssserver by TCP with `--transport tcp`
  (rcssserver 20, not released yet, whose TCP ports are disabled by default). The default is UDP, as before.
  See [docs/build.md](docs/build.md#connecting-to-rcssserver-by-tcp).
  - Added `--trainer-port PORT` to `keepaway.sh` and `train.sh`, and `-p, --port PORT` to `train.sh`.
    Without them, the agents use the same ports as before.
- (2027-01-01) Fixed the options of `keepaway.sh` that were accepted but had no effect.
  - `--debug_DEBUG_CATEGORY` (e.g. `--debug_kick`) is now passed to the players, as in `start.sh`.
  - Removed `-f, --formation DIR`. The script uses two formation directories (`formations-keeper` and `formations-taker`).
    The script now stops with the usage if it is given.
- (2027-01-01) librcsc 20270101.01 or later is now required, because an older librcsc ignores `--transport` and connects by UDP without a message.
  CMake and `configure` stop with a message if librcsc is older.
- (2027-01-01) The actions, the intentions, the say messages, and the message parsers are now given to librcsc by `std::unique_ptr`,
  e.g. `agent->setNeckAction( std::make_unique< Neck_ScanField >() )` instead of `agent->setNeckAction( new Neck_ScanField() )`.
  The behavior of the agents is not changed.
  - A team derived from helios-base can still use `new`, but the compiler warns of it (`-Wdeprecated-declarations`),
    and librcsc will remove the functions that take a raw pointer in a later version.
    See the item of 20270101.02 in the [release notes of librcsc](https://github.com/helios-base/librcsc/blob/develop/RELEASE_NOTES.md) for how to change the code.
- (2027-01-01) The neck, view, focus, and arm actions now override `copy()`, which returns `std::unique_ptr`, instead of `clone()`, which returns a raw pointer.
  - `Neck_DefaultInterceptNeck` receives and keeps its view and neck actions by `std::unique_ptr`. A team derived from helios-base must change its calls,
    e.g. `Neck_DefaultInterceptNeck( std::make_unique< Neck_TurnToBallOrScan >( 0 ) )`. A call with `new` does not compile.
  - The actions of a derived team that override only `clone()` still work, but librcsc will remove `clone()` in a later version.
    Change them to override `copy()`, and call `copy()` instead of `clone()`.
    An action must override one of the two: the compiler does not find an action without both, and a call of its `copy()` never returns.
    See the item of 20270101.03 in the release notes of librcsc.
  - Fixed a memory leak of `Neck_OffensiveInterceptNeck`, which did not delete its view action when it turned the neck to the shoot point.
  - Fixed the copy of `Neck_ScanPlayers`, which did not have the range of the neck angle given to the constructor.
- (2027-01-01) librcsc 20270101.03 or later is now required, because the functions that take `std::unique_ptr` and `copy()` of the actions were added in 20270101.02 and 20270101.03.
  CMake and `configure` stop with a message if librcsc is older.
