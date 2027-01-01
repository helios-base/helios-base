#!/bin/sh
#
# check_script_options.sh: check the options that start.sh, keepaway.sh, and
# train.sh pass to the agents (the connection to rcssserver, and the
# categories of the debug log).
#
# Usage: test/check_script_options.sh <RunDir>
#
# <RunDir> is the directory with the scripts (build/bin). They are copied to a
# temporary directory with fake programs, which only print their arguments, so
# neither the agents nor rcssserver are needed.
#
# The test passes when (https://github.com/helios-base/helios-base/issues/58):
#   - --transport is passed to all the agents, and only if it is given,
#   - the ports are passed to the players, the coach, and the trainer, and
#     the trainer gets the port only if --trainer-port is given,
#   - start.sh and keepaway.sh pass --debug_DEBUG_CATEGORY to the players, and
#   - the scripts stop without starting the agents if an option has no value.
#
# Exit status: 0 = pass, 1 = fail, 99 = error (Automake convention).

set -u

if [ $# -ne 1 ]; then
    echo "Usage: $0 <RunDir>" >&2
    exit 99
fi

run_dir="$1"

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/helios-base-options.XXXXXX") || exit 99
trap 'rm -rf "$tmpdir"' EXIT
trap 'exit 99' HUP INT TERM

for name in start.sh keepaway.sh train.sh; do
    cp "$run_dir/$name" "$tmpdir/$name" || exit 99
done

# the fake agents: print "AGENT <kind> <arguments> " in one line
# (train.sh starts helios_trainer, which does not exist: docs/todo.md)
for name in sample_player sample_coach sample_trainer helios_trainer; do
    printf '#!/bin/sh\necho "AGENT %s $* "\n' "${name#*_}" > "$tmpdir/$name" || exit 99
done
# ping and sleep, which the scripts run, do nothing
mkdir "$tmpdir/bin" || exit 99
for name in ping sleep; do
    printf '#!/bin/sh\nexit 0\n' > "$tmpdir/bin/$name" || exit 99
done
chmod +x "$tmpdir"/*_* "$tmpdir"/bin/* || exit 99

result=0
fail()
{
    echo "FAIL: $*" >&2
    sed 's/^/    /' "$tmpdir/output" >&2
    result=1
}

# run a script with the options. The agents run in the background, and the
# pipe is closed when all of them have ended.
run()
{
    command="$*"
    script="$1"
    shift
    { PATH="$tmpdir/bin:$PATH" sh "$tmpdir/$script" "$@" 2>&1; echo "STATUS $?"; } \
        | cat > "$tmpdir/output"
}

# check that $2 agents of the kind $1 were started, and that all of them have
# the options $3 ("" = not checked), and none of them has the option $4
expect()
{
    n=$(grep -c -e "^AGENT $1 " "$tmpdir/output")
    [ "$n" -eq "$2" ] || fail "'$command' started $n ${1}s (expected $2)"
    if [ -n "$3" ]; then
        n=$(grep -e "^AGENT $1 " "$tmpdir/output" | grep -c -F -e " $3 ")
        [ "$n" -eq "$2" ] || fail "'$command' passed '$3' to $n ${1}s (expected $2)"
    fi
    if [ $# -ge 4 ] && grep -e "^AGENT $1 " "$tmpdir/output" | grep -q -F -e " $4 "; then
        fail "'$command' passed $4 to the $1"
    fi
}

# check that the script stopped with the status 1 before starting the agents
expect_usage()
{
    grep -q -x "STATUS 1" "$tmpdir/output" || fail "'$command' did not exit with 1"
    if grep -q "^AGENT " "$tmpdir/output"; then
        fail "'$command' started the agents"
    fi
}

# without the options: --transport is not passed, and the ports are not changed
run start.sh
expect player 11 "-p 6000" "--transport"
expect coach 1 "-p 6002" "--transport"
run keepaway.sh
expect player 5 "-p 6000" "--transport"
expect trainer 1 "" "--transport"
expect trainer 1 "" "-p"
run train.sh
expect player 1 "" "--transport"
expect player 1 "" "-p"
expect trainer 1 "" "--transport"
expect trainer 1 "" "-p"

# --transport and the ports
run start.sh --transport tcp -p 7000
expect player 11 "--transport tcp"
expect player 11 "-p 7000"
expect coach 1 "--transport tcp"
expect coach 1 "-p 7002"
run start.sh --transport tcp -p 7000 -P 7010
expect player 11 "-p 7000"
expect coach 1 "-p 7010"
run keepaway.sh --transport tcp -p 7000 --trainer-port 7001
expect player 5 "--transport tcp"
expect player 5 "-p 7000"
expect trainer 1 "--transport tcp"
expect trainer 1 "-p 7001"
run train.sh --transport tcp -p 7000 --trainer-port 7001
expect player 1 "--transport tcp"
expect player 1 "-p 7000"
expect trainer 1 "--transport tcp"
expect trainer 1 "-p 7001"

# the categories of the debug log
run start.sh --debug --debug_kick --debug_pass
expect player 11 "--debug --debug_kick --debug_pass"
run keepaway.sh --debug --debug_kick --debug_pass
expect player 5 "--debug --debug_kick --debug_pass"

# the options without a value
run start.sh --transport
expect_usage
for script in keepaway.sh train.sh; do
    for option in --transport --trainer-port; do
        run "$script" "$option"
        expect_usage
    done
done

if [ "$result" -eq 0 ]; then
    echo "PASS: start.sh, keepaway.sh, and train.sh pass the options to the agents"
fi
exit "$result"
