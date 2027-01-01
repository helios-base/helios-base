# Building helios-base

This document describes how to build, run, and test helios-base in detail.
For a quick start, see [README.md](../README.md).

- [Requirements](#requirements)
- [Installing the dependencies on Ubuntu](#installing-the-dependencies-on-ubuntu)
- [Building with CMake (recommended)](#building-with-cmake-recommended)
- [How librcsc is found](#how-librcsc-is-found)
- [Running the team](#running-the-team)
- [Packaging](#packaging)
- [Running the tests](#running-the-tests)
- [Building with Autotools](#building-with-autotools)
- [Using other libraries in your team](#using-other-libraries-in-your-team)

## Requirements

| Software | Version | Note |
|---|---|---|
| C++ compiler | C++20 | Both CMake and Autotools compile helios-base with `-std=c++20` (without the GNU extensions). The CI uses GCC 13 and 15 |
| librcsc | 20270101.03 or later | https://github.com/helios-base/librcsc (the `develop` branch) |
| CMake | 3.16 or later | for the CMake build (recommended) |
| Autoconf / Automake | | for the Autotools build |
| rcssserver | | to run games |

Rebuild helios-base whenever librcsc is updated.

## Installing the dependencies on Ubuntu

The following commands are for Ubuntu 24.04 and 26.04.

```
sudo apt update
sudo apt install build-essential cmake
sudo apt install autoconf automake     # only for the Autotools build
```

Build and install librcsc by following its README, for example:

```
sudo apt install libboost-dev zlib1g-dev
git clone -b develop https://github.com/helios-base/librcsc.git
cd librcsc
./cmake-helper.sh build
./cmake-helper.sh install
```

It installs librcsc into `~/.local`, where helios-base finds it without any setting.
Boost is needed only to build librcsc.

## Building with CMake (recommended)

### cmake-helper.sh

`cmake-helper.sh` in the top directory runs the frequently used CMake commands.
It prints each command before running it, so you can also learn the actual cmake commands.

| Command | What it does | The main command |
|---|---|---|
| `./cmake-helper.sh configure` | (re)configure the build directory | `cmake -S . -B build` |
| `./cmake-helper.sh build` | configure (if needed) and build | `cmake --build build --parallel JOBS` |
| `./cmake-helper.sh test` | build and run the tests | `cd build && ctest --output-on-failure` |
| `./cmake-helper.sh run -- ARGS` | build and run the team | `cd build/bin && ./start.sh ARGS` |
| `./cmake-helper.sh package DIR` | build and make a package directory (see [Packaging](#packaging)) | `BUILD_DIR=build ./make-package.sh DIR` |
| `./cmake-helper.sh clean` | remove the build directory | `rm -rf build` |
| `./cmake-helper.sh help` | show the usage | |

Environment variables:

- `BUILD_DIR`: the build directory (default: `build`).
- `CMAKE_ARGS`: additional options for configure. Configure is run again when it is set.
- `JOBS`: the number of parallel build jobs (default: the number of CPUs).

For example, to make a debug build in another directory:

```
CMAKE_ARGS="-DCMAKE_BUILD_TYPE=Debug" BUILD_DIR=build-debug ./cmake-helper.sh build
```

### Using cmake directly

```
cmake -S . -B build
cmake --build build --parallel 8
```

Give the number of the jobs to `--parallel`.
Without the number, all the files may be compiled at the same time, which needs a large amount of memory (about 25 GB).

Configure options (`cmake -S . -B build -D<option>=<value>`):

| Option | Default | Description |
|---|---|---|
| `LIBRCSC_INSTALL_DIR` | `~/.local;~/local` | where librcsc is installed (see [How librcsc is found](#how-librcsc-is-found)) |
| `CMAKE_BUILD_TYPE` | `Release` | the build type |
| `BUILD_TESTING` | `ON` | add the tests |
| `CMAKE_EXPORT_COMPILE_COMMANDS` | `ON` | write `compile_commands.json` in the build directory, which editors use e.g. for completion |

### Build types and compiler options

- The default build type is `Release` (`-O3 -DNDEBUG`).
  Use `RelWithDebInfo` (`-O2 -g -DNDEBUG`) or `Debug` (`-g`, without optimization) to debug the team. `assert` works only in `Debug`.
- The options given by `CXXFLAGS` or `CMAKE_CXX_FLAGS` are kept.
  The warning options (`-W -Wall`) and `-std=c++20` are added after them.
- `config.h` is made in the build directory.
  `config.h` made in the source tree by the Autotools build is not used.
- `__FILE__`, which is written in the debug logs, is the path from the directory of each program
  (e.g. `basic_actions/basic_actions.cpp`), as in the Autotools build (`-fmacro-prefix-map`).
  The executables do not have the path of your source tree, except in the debug information (`-g`).

## How librcsc is found

The CMake build looks for librcsc in the following order:

1. `librcscConfig.cmake`, which is installed by the CMake build of librcsc.
2. The header files and the library, by `cmake/FindLibrcsc.cmake`.
   This is for librcsc installed by Autotools, which does not install `librcscConfig.cmake`.

In both cases, the directories in `LIBRCSC_INSTALL_DIR` (default: `~/.local;~/local`) and the environment variable `LIBRCSC_PREFIX` are searched first.
`librcscConfig.cmake` is also searched in the places given explicitly (e.g. `CMAKE_PREFIX_PATH`), but not in the system directories.
If librcsc is installed in another directory, give it as follows:

```
CMAKE_ARGS="-DLIBRCSC_INSTALL_DIR=/path/to/librcsc" ./cmake-helper.sh build
```

The configuration shows which one is used, for example:

```
-- Found librcsc 20261226.01 by librcscConfig.cmake:
--   library: /home/user/.local/lib/librcsc.so.20.0.0
--   include directory: /home/user/.local/include
```

### The version of librcsc

helios-base requires librcsc 20270101.03 or later. Both CMake and `configure` check it,
and stop with a message if librcsc is older:

```
librcsc 20270101.03 or later is required, but librcsc 20270101.01 was
found:
```

Update librcsc and configure again.
CMake skips an older `librcscConfig.cmake` if there is a newer one in another directory above.

The programs (`sample_player`, `sample_coach`, and `sample_trainer`) also check, when they start,
that librcsc loaded at run time is the same version as the one used to build them, and stop with a message if not:

```
librcsc 20270101.01 is loaded, but this program is compiled with librcsc 20270101.03.
Rebuild this program if librcsc has been updated, or remove the directory of another librcsc from LD_LIBRARY_PATH.
```

The file name of librcsc (`librcsc.so.20`) does not change with its version, so the dynamic linker may load another librcsc.
`start.sh` adds the directory of librcsc used to build helios-base to the beginning of `LD_LIBRARY_PATH`,
but a program run directly may load another librcsc in a directory of `LD_LIBRARY_PATH`.
Also, if librcsc is updated in the same directory, rebuild helios-base.

The check is in `src/*/main_*.cpp`, and runs before the global variable `agent` is constructed, because its constructor calls librcsc.
If you add a global variable whose constructor calls librcsc to these files, define it after `librcsc_version_checked`.

If your team needs a newer librcsc, change the version in both `CMakeLists.txt` (`HELIOS_BASE_LIBRCSC_REQUIRED_VERSION`) and `configure.ac`.

## Running the team

### The run directory build/bin

The CMake build makes the run directory `build/bin`, which has:

- the executables: `sample_player`, `sample_coach`, and `sample_trainer`
- `start.sh`, `keepaway.sh`, and `train.sh`: generated from `src/*.sh.in`.
  They add the directory of librcsc found by CMake to `LD_LIBRARY_PATH`.
  (`train.sh` does not work now, because it refers to files that do not exist. See [todo.md](todo.md).)
- the symbolic links to the files in `src/`:
  `formations-dt`, `formations-keeper`, `formations-taker`, `player.conf`, `coach.conf`, `start-debug.sh`, and `start-offline.sh`

Start rcssserver, and run the team as follows:

```
./cmake-helper.sh run                   # run ./start.sh in build/bin
./cmake-helper.sh run -- -t MyTeam      # give options to start.sh
cd build/bin && ./start-debug.sh        # run the other scripts in build/bin
```

`start.sh` starts the players and the coach in the background, and ends. They end when rcssserver ends.
Run `./start.sh --help` for the options.

Because the formations and the configuration files are symbolic links:

- The changes in `src/` (e.g. `src/player.conf`) are used from the next run, without configuring or building again.
- If you edit a file through `build/bin` (e.g. `build/bin/formations-dt/normal-formation.conf`), the file in `src/` is changed.
- The links have the absolute paths. If you move the source tree, remove the build directory and build again.

### Connecting to rcssserver by TCP

The agents connect to rcssserver by UDP by default.
Give `--transport tcp` to `start.sh` to connect the players and the coach by TCP.
This needs rcssserver 20 (not released yet), whose TCP ports are disabled by default.
For example, enable them with other numbers than the UDP ports, and give the numbers to the script:

```
rcssserver server::tcp_port=7000 server::tcp_coach_port=7001 server::tcp_olcoach_port=7002
./start.sh --transport tcp -p 7000 -P 7002
```

| Agent | Parameter of rcssserver | Option of the scripts |
|---|---|---|
| Players | `server::tcp_port` | `-p`, `--port` |
| Online coach | `server::tcp_olcoach_port` | `-P`, `--coach-port` of `start.sh` (default: the port of the players + 2) |
| Trainer | `server::tcp_coach_port` | `--trainer-port` of `keepaway.sh` and `train.sh` (default: 6001) |

- If the parameters are -1, rcssserver uses the same numbers as the UDP ports, so only `--transport tcp` is needed.
- `keepaway.sh` and `train.sh` also have `--transport`, for the players and the trainer.
  The trainer needs `server::coach=true` of rcssserver.
- The default port of the debug server is the port of the players + 32.
  If you use the debug server with another port of the players, give its port by `--debug-server-port` (usually 6032).
- `start` in the archives for the evaluation and tournaments does not have these options.
  Write `transport : tcp` in `player.conf` and `coach.conf` instead, and change the ports in `start` if needed.

See [docs/network.md of librcsc](https://github.com/helios-base/librcsc/blob/develop/docs/network.md) for the details of the connection.

### Moving from the previous build directory

The CMake build before 2026-12-26 copied the formations and the configuration files to `build/bin`.
If your build directory has such copies, configure stops and shows the commands for the following steps.
The copies are not removed automatically, because you may have edited them.

1. Compare the copies with the files in `src/`, and move your changes to `src/` if any, for example:

   ```
   diff -r src/formations-dt build/bin/formations-dt
   diff src/player.conf build/bin/player.conf
   ```

2. Remove the copies by the `rm -rf` command shown in the message.
3. Configure again (`./cmake-helper.sh build`).

If you have not edited the files in `build/bin`, you can simply remove the build directory (`./cmake-helper.sh clean`) and build again.

## Packaging

The run directory `build/bin` works only in your computer, because it has symbolic links and uses librcsc installed there.
The scripts in this section make the packages to run the team in other computers.

### The package directory (make-package.sh)

```
./cmake-helper.sh package ~/my-team        # build, and make the package directory
./make-package.sh ~/my-team                # make it from the existing build
./make-package.sh --autotools ~/my-team    # make it from the Autotools build
cd ~/my-team && ./start.sh
```

It makes a directory without symbolic links, which works also after it is moved to another place or another computer
(with the same architecture, and the system libraries that are not older).
It stops without any change if the directory already exists.

| Files in the package | Source |
|---|---|
| `sample_player`, `sample_coach` | the executables of the build, stripped |
| `lib/librcsc.so.N` | librcsc that the executables use, stripped |
| `start.sh` | `src/start.sh.in`, changed to use `lib/` in the package |
| `player.conf`, `coach.conf` | `src/` |
| `formations-dt` | `src/formations-dt`, without the backups (`*.conf.*`, `*.conf_*`, `*.conf-*`, `*~`) and the histories of the formation editor (`.formation-history/`) |

- The files in `formations-dt` that are not tracked by git are also copied, and listed at the end. Check that they should be in the package.
- `sample_trainer`, `keepaway.sh`, `train.sh`, the formations for the keepaway, and `start-*.sh` are not copied.
  If your team needs other files (e.g. your own data), add them to `make-package.sh`.
- The executables built by CMake keep the directory of librcsc used to build them (RUNPATH).
  `start.sh` gives priority to `lib/` in the package by `LD_LIBRARY_PATH`.

### Archives for the evaluation and tournaments

These scripts make a tar.gz archive from the package directory, with the scripts in `template/` to start the team.
They use the CMake build by default, and the Autotools build with `--autotools`. Build the team before running them.

| | Evaluation | Tournament |
|---|---|---|
| Command | `eval/archive.sh [--autotools]` | `tournament/archive.sh [--autotools] TEAM_NAME` |
| Template | `eval/template` | `tournament/template` |
| Team name | `TEAM_NAME` in `eval/config` | the argument (at most 15 letters, digits, `-`, and `_`) |
| Archive | `eval/helios-base-DATETIME.tar.gz` | `tournament/TEAM_NAME.tar.gz` |

For example:

```
./cmake-helper.sh build
tournament/archive.sh MyTeam2027      # makes tournament/MyTeam2027.tar.gz
```

The archive has the following scripts instead of `start.sh` of the package:

- `start HOST DIR NUM`: starts one agent, which connects to `HOST`.
  `DIR` is the directory of the team. `NUM` is 1 for the goalie, 2 to 11 for the other players, and 12 for the coach.
- `start.sh`: starts all the agents by `start`, which connect to rcssserver in the same computer.
- `kill`: stops all the agents.

The two templates are the same now. They are separate so that you can change only one of them, e.g. to write logs only in the evaluation.
Check the rules of the tournament, and change `tournament/template` if they need other scripts.
`@TEAM_NAME@` and `@DIST_DATETIME@` in `start` are replaced by the team name and the date and time when the archive is made.

The scripts in `eval/` and `tournament/` are in the git repository, but not in the source tarball made by `make dist`.

## Running the tests

```
./cmake-helper.sh test
```

It runs the following tests by CTest. The CI (GitHub Actions) also runs them.

| Test | What it checks |
|---|---|
| `smoke_help_player`, `smoke_help_coach`, `smoke_help_trainer` | the programs start and print the usage (`test/smoke_help.sh`) |
| `library_version_player`, `library_version_coach`, `library_version_trainer` | the programs stop with a message if librcsc loaded at run time is another version (`test/check_library_version.sh`). A small library loaded by `LD_PRELOAD` (`test/fake_librcsc_version.cpp`) makes librcsc look like another version |
| `run_directory` | `build/bin` has the links to `src/` and all the files that `start.sh` uses (`test/check_run_dir.sh`) |
| `script_options` | `start.sh`, `keepaway.sh`, and `train.sh` pass `--transport`, the ports, and the categories of the debug log to the agents (`test/check_script_options.sh`). Fake programs are started instead of the agents |
| `package` | `make-package.sh` makes a package with the files needed, and the executables in it start after it is moved (`test/check_package.sh`) |
| `source_lists` | `CMakeLists.txt` and `Makefile.am` have the same source files (`test/check_source_lists.sh`) |
| `cxx_standard` | all the programs are compiled with `-std=c++20` (`test/check_cxx_standard.sh`) |

When you add or remove a source file, change both `CMakeLists.txt` and `Makefile.am` in its directory.
If your team uses only CMake, you can remove the test `source_lists` from `test/CMakeLists.txt`.

### Game test

`test/run_game.sh` runs a game between two teams on rcssserver, and checks that the game runs to the end without errors.
It is not run by CTest and the CI, because it needs rcssserver.

```
test/run_game.sh                                  # a game of build/bin against itself (6000 cycles)
test/run_game.sh --half-time 30                   # a short game (600 cycles)
test/run_game.sh --server /path/to/rcssserver build/bin /path/to/other/team
```

The other team is given by the directory that has `start.sh`, which must accept the options `-t`, `-p`, and `-P` of `start.sh` of helios-base.
The game runs in the synchronous mode, so it ends sooner than a usual game.
Run `test/run_game.sh --help` for the options and what it checks.

## Building with Autotools

```
./bootstrap
./configure
make
```

- librcsc is searched in `~/.local`, `~/local`, and some other directories.
  If it is installed in another directory, give it by `./configure --with-librcsc=/path/to/librcsc`.
  This is usually the same as `--prefix` given to `configure` of librcsc.
- The programs are built in the source tree. Run the team by `./start.sh` in `src/`.
- `./configure --enable-debug` defines the macro `DEBUG`, which enables some debug messages.
- Run `./bootstrap` again after `configure.ac` or `Makefile.am` is changed.
- See `./configure --help` for the other options.

`make dist` makes a source tarball, which can be built by both Autotools and CMake.

## Using other libraries in your team

helios-base needs only librcsc.
If your team uses another library (e.g. Boost), add it to both build systems, or only to the one you use:

- CMake: add `find_package()` to `CMakeLists.txt`, and add the target of the library to `target_link_libraries()` in `src/player/CMakeLists.txt`.
- Autotools: add the check to `configure.ac`, and the options to `src/player/Makefile.am`.
