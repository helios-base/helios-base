// -*-c++-*-

/*!
  \file fake_librcsc_version.cpp
  \brief a library that makes librcsc look like another version, for the
  test library_version_* (test/check_library_version.sh).
*/

/*
  This library is loaded by LD_PRELOAD, and its rcsc::version() is used
  instead of the one of librcsc. Then rcsc::check_library_version(), which
  compares rcsc::version() with RCSC_VERSION_STRING, returns false as if
  librcsc of another version were loaded. The other functions are those of
  librcsc. This library is not linked with librcsc.
*/

#include <rcsc/version.h>

namespace rcsc {

const char *
version()
{
    // not a real version of librcsc
    return "19700101.01";
}

}
