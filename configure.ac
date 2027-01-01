#                                               -*- Autoconf -*-
# Process this file with autoconf to produce a configure script.

AC_PREREQ(2.61)
AC_INIT([helios-base],[2023.03],[hidehisaakiyama@users.noreply.github.com])
AC_CONFIG_SRCDIR([config.h.in])
AC_CONFIG_HEADERS([config.h])
AC_CONFIG_AUX_DIR([config])
AC_CONFIG_MACRO_DIR([m4])

# --------------------------------------------------------------
AM_INIT_AUTOMAKE([gnu])

AC_LANG([C++])

# Only the checks whose results are used by the build are written here.
# (docs/plan/2026-12-21-00_cxx20-cmake.md 2.3, S4)

# --------------------------------------------------------------
# Checks for programs.
# There is no C source and no static library.
AC_PROG_CXX
# used in src/Makefile.am to make the links to the programs
AC_PROG_LN_S

# ----------------------------------------------------------
# check C++
# C++20 without the GNU extensions (-std=c++20), which librcsc also requires
AX_CXX_COMPILE_STDCXX([20], [noext], [mandatory])

# ----------------------------------------------------------
# check librcsc path
# LIBRCSC_LIBDIR is written in LD_LIBRARY_PATH of the scripts (src/start.sh.in etc.)
AC_SUBST(LIBRCSC_LIBDIR)
LIBRCSC_LIBDIR="/usr/local/lib"
librcsc_prefix=""
AC_ARG_WITH(librcsc,
            [  --with-librcsc=PREFIX prefix where librcsc is installed (optional)],
            librcsc_prefix="$withval",
            librcsc_prefix="")
if test x$librcsc_prefix != x; then
  CPPFLAGS="$CPPFLAGS -I$librcsc_prefix/include"
  LDFLAGS="$LDFLAGS -L$librcsc_prefix/lib"
  LIBRCSC_LIBDIR="$librcsc_prefix/lib"
else
  for librcsc_path_tmp in $HOME/.local $HOME/local $HOME/rcss /opt/robocup /opt /opt/local ; do
    if test -d "$librcsc_path_tmp/include/rcsc" && test -r "$librcsc_path_tmp/include/rcsc/types.h" ; then
      CPPFLAGS="$CPPFLAGS -I$librcsc_path_tmp/include"
      LDFLAGS="$LDFLAGS -L$librcsc_path_tmp/lib"
      LIBRCSC_LIBDIR="$librcsc_path_tmp/lib"
      break;
    fi
  done
fi


# --------------------------------------------------------------
# Checks for libraries.
# the mathematical functions
AC_CHECK_LIB([m], [cos],
             [LIBS="-lm $LIBS"],
             [AC_MSG_ERROR([*** -lm not found! ***])])

# zlib is not checked: helios-base does not use it, and librcsc.so is linked
# with it by itself.
AC_CHECK_LIB([rcsc], [main],
             [LIBS="-lrcsc $LIBS"],
             [AC_MSG_ERROR([*** -lrcsc not found! ***])])

# --------------------------------------------------------------
# Checks for header files.
AC_CHECK_HEADER([rcsc/types.h],
                [],
                [AC_MSG_ERROR([*** rcsc/types.h not found! ***])])

# the version of librcsc
# librcsc older than 20261225.01 does not define RCSC_VERSION_NUMBER, which is
# taken as 0 in #if.
# 20261229.01 adds rcsc::check_library_version(), which the main() files use.
# 20270101.01 adds the option --transport of the agents, which the scripts
# (src/*.sh.in) pass. An older librcsc ignores it and connects by UDP
# (https://github.com/helios-base/helios-base/issues/58).
# 20270101.02 adds the functions that take std::unique_ptr (e.g.
# PlayerAgent::setNeckAction()), and 20270101.03 adds copy() of the actions,
# which the derived classes override instead of clone()
# (https://github.com/helios-base/helios-base/issues/60).
# NOTE: Update the required version in CMakeLists.txt at the same time.
# (docs/plan/2026-12-21-00_cxx20-cmake.md D11)
AC_MSG_CHECKING([for librcsc 20270101.03 or later])
AC_COMPILE_IFELSE(
  [AC_LANG_SOURCE([[#include <rcsc/version.h>
#if RCSC_VERSION_NUMBER < 2027010103
#error "librcsc is too old"
#endif]])],
  [AC_MSG_RESULT([yes])],
  [AC_MSG_RESULT([no])
   AC_MSG_ERROR([*** librcsc 20270101.03 or later is required! Update librcsc, or give the directory of a newer one by --with-librcsc=PREFIX. ***])])

# --------------------------------------------------------------
# Add original options
AC_ARG_ENABLE(debug,
              AS_HELP_STRING([--enable-debug],
                             [turn on debugging (default=no)]))
if test "x$enable_debug" = "xyes"; then
#  AC_DEFINE([DEBUG], [1], [debugging flag])
  CXXFLAGS="-DDEBUG $CXXFLAGS"
  echo "enabled debug"
fi

AC_CONFIG_FILES([Makefile
                 src/Makefile
                 src/player/Makefile
                 src/coach/Makefile
                 src/trainer/Makefile
                 src/start.sh
                 src/keepaway.sh
                 src/train.sh],
                 [test -f src/start.sh && chmod +x src/start.sh]
                 [test -f src/keepaway.sh && chmod +x src/keepaway.sh]
                 [test -f src/train.sh && chmod +x src/train.sh])
AC_OUTPUT
