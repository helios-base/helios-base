# TODO

This file records the work that a plan in `docs/plan/` left out of its scope or postponed, and the work to be done later.
Each item has the date when it was added. When an item is done, check its box and add the date when it was done and where it was done (a plan or a pull request).

## C++20 migration and CMake as the main build system (`docs/plan/2026-12-21-00_cxx20-cmake.md` §8)

- [ ] (2026-12-21) Replace the legacy code with the standard features up to C++20 (`NULL`, `typedef`, `shared_ptr` made with `new`, `for` loops with iterators, etc.).
  The plan changed the sources only as much as needed to build them with C++20 without errors and warnings (D1).
- [ ] (2026-12-21) Decide what to do with `src/player/basic_actions/intercept_evaluator_factory.cpp` and `src/player/planner/positioning.cpp`, which are built by neither CMake nor Autotools: add them to the builds, remove them, or move them to `obsolete/`.
  Their header files are not listed in `noinst_HEADERS` of `src/player/Makefile.am` either.
- [ ] (2026-12-21) Fix `src/train.sh.in`, which refers to `helios_trainer` and `formations-train`, neither of which exists.
- [ ] (2026-12-21) Run the game test (`test/run_game.sh`) in the CI. It needs a build of rcssserver.
- [ ] (2026-12-21) Update the outdated descriptions in `README.md` (rcssserver-16, the name agent2d, and the misspelled `LISENCE` in the link of the license badge),
  and clean up the old documents `README`, `README.en`, `NEWS`, `NEWS.en`, and `ChangeLog`.
- [ ] (2026-12-21) Check the build with clang.
