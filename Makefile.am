## Process this file with automake to produce Makefile.in

ACLOCAL_AMFLAGS=-I m4

SUBDIRS = src .

# The tarball made by "make dist" can be built also by CMake.
# (docs/plan/2026-12-21-00_cxx20-cmake.md S16)
EXTRA_DIST = \
	bootstrap \
	m4/ax_cxx_compile_stdcxx.m4 \
	CMakeLists.txt \
	cmake-config.h.in \
	cmake-helper.sh \
	cmake/FindLibrcsc.cmake \
	make-package.sh \
	src/CMakeLists.txt \
	src/player/CMakeLists.txt \
	src/coach/CMakeLists.txt \
	src/trainer/CMakeLists.txt \
	test/CMakeLists.txt \
	test/check_cxx_standard.sh \
	test/check_library_version.sh \
	test/check_package.sh \
	test/check_run_dir.sh \
	test/check_script_options.sh \
	test/check_source_lists.sh \
	test/fake_librcsc_version.cpp \
	test/run_game.sh \
	test/smoke_help.sh \
	docs/build.md \
	NEWS.en \
	README.md \
	RELEASE_NOTES.md

CLEANFILES = \
	*~
