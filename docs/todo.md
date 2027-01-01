# TODO

This file records the work that a plan in `docs/plan/` left out of its scope or postponed, and the work to be done later.

## How to write

- Write each item as a checkbox (`- [ ]`), with the date when it was added and the number of the section or the decision in the plan.
- Write one piece of work in one item. Write another piece of work as another item.
- Add what was found later under the item, as an indented list without checkboxes, with the date.
- When a plan is going to handle the item, add the plan and the Phase. Do not check the box yet.
- When the work is done, check the box (`- [x]`), and add the section of the plan where it was done. Check it in the same commit as the work.
- Remove the checked items when this file is cleaned up after the plan Issue is closed. The history remains in the plan and the Issues.
- Remove the items that are out of date (done elsewhere, no longer needed, or only a record of a decision). Write the reason in the record of the plan in that commit (or in the commit message if there is no plan).

## C++20 migration and CMake as the main build system (`docs/plan/2026-12-21-00_cxx20-cmake.md`)

- [ ] (2026-12-21) Replace the legacy code with the standard features up to C++20 (`NULL`, `typedef`, `shared_ptr` made with `new`, `for` loops with iterators, etc.).
  The plan changed the sources only as much as needed to build them with C++20 without errors and warnings. (D1, §8)
- [ ] (2026-12-21) Decide what to do with `src/player/basic_actions/intercept_evaluator_factory.cpp` and `src/player/planner/positioning.cpp`, which are built by neither CMake nor Autotools: add them to the builds, remove them, or move them to `obsolete/`.
  Their header files are not listed in `noinst_HEADERS` of `src/player/Makefile.am` either. (§2.4, §8)
- [ ] (2026-12-21) Fix `src/train.sh.in`, which refers to `helios_trainer` and `formations-train`, neither of which exists. (§2.4, §8)
  - (2027-01-01) `--transport`, `--port`, and `--trainer-port` were added to it (https://github.com/helios-base/helios-base/issues/58), but only the arguments passed to fake programs were checked. Check the connection to rcssserver by TCP when it is fixed.
- [ ] (2026-12-21) Run the game test (`test/run_game.sh`) in the CI. It needs a build of rcssserver. (S15, §8)
- [ ] (2026-12-21) Update the outdated descriptions in `README.md` (rcssserver-16, the name agent2d, and the misspelled `LISENCE` in the link of the license badge). (§8)
  - (2026-12-26) The name agent2d was removed when the Quick Start was rewritten for CMake. The other two remain. (§4.2.2)
- [ ] (2026-12-21) Clean up the old documents `README`, `README.en`, `NEWS`, `NEWS.en`, and `ChangeLog`. (§8)
- [ ] (2026-12-21) Check the build with clang. (§8)
- [x] (2026-12-26) Change `PredictState::getPlayers( const PlayerPredicate * )` (`src/player/planner/predict_state.h`; called in `actgen_shoot.cpp` and `sample_field_evaluator.cpp`) to receive the predicate by reference, as `WorldModel::getPlayers()` of librcsc does.
  This is the optional part of https://github.com/helios-base/helios-base/issues/51 . It does not cause any warning. (S22, §8)
  - (2026-12-29) Done without a plan. `PredictState::getPlayers()` receives `const PlayerPredicate &` and no longer deletes the predicate, and the two calls pass the predicates without `new`.
