#!/bin/sh
#
# run_game.sh: run a game between two teams on rcssserver, and check that the
# game runs to the end.
#
# Usage: test/run_game.sh [OPTIONS] [<TeamDirL> [<TeamDirR>]]
#
# <TeamDirL> and <TeamDirR> are the directories with start.sh (default: the
# run directory build/bin of the CMake build, for both teams).
#
# Options:
#   --server PATH     rcssserver (default: $RCSSSERVER, or rcssserver in PATH)
#   --half-time SEC   the length of a half in seconds (server::half_time).
#                     The game has 2 * SEC * 10 cycles (default: 300, i.e.
#                     6000 cycles; 30 makes a short game of 600 cycles)
#   --port PORT       the port of the players (default: 6000). The trainer and
#                     the online coaches use PORT + 1 and PORT + 2.
#   --log-dir DIR     the directory for the logs, made if it does not exist
#                     (default: a new directory in $TMPDIR or /tmp)
#   --timeout SEC     the time limit of the game (default: 900)
#   --help            show this help
#
# The game runs in the synchronous mode (server::synch_mode), so it ends as
# soon as all the agents have sent their commands in each cycle. HOME is set to
# the log directory, so that rcssserver does not read or write ~/.rcssserver.
# start.sh starts the agents in the background and ends, so each team is run
# in its own session (setsid of util-linux), and the agents are found and
# stopped by it.
#
# The test passes when (docs/plan/2026-12-21-00_cxx20-cmake.md S15):
#   - rcssserver ends normally ("Game Over") within the time limit,
#   - 11 players and an online coach of each team connect,
#   - the game reaches the last cycle (time_over at 2 * SEC * 10),
#   - no agent disconnects before the last cycle ("(bye)" in the rcl log),
#   - all the agents end normally ("finished." in the output of each team), and
#   - the output of the teams has no line with "error", "unsupported",
#     "Segmentation fault", "Aborted", "core dumped", or "terminate called".
#
# This test is not run by CTest or the CI, because it needs rcssserver and
# takes a long time (docs/todo.md).
# This script is taken from helios (test/run_game.sh).
#
# Exit status: 0 = pass, 1 = fail, 99 = error (Automake convention).

set -u

usage()
{
    sed -n '3,/^# Exit status/p' "$0" | sed 's/^# \{0,1\}//'
}

top_dir=$(cd "$(dirname "$0")/.." && pwd)

server="${RCSSSERVER:-}"
half_time=300
port=6000
log_dir=""
time_limit=900
team_l=""
team_r=""

while [ $# -gt 0 ]; do
    case "$1" in
        --server|--half-time|--port|--log-dir|--timeout)
            if [ $# -lt 2 ]; then
                echo "error: $1 needs a value" >&2
                exit 99
            fi
            ;;
    esac
    case "$1" in
        --server) server="$2"; shift 2 ;;
        --half-time) half_time="$2"; shift 2 ;;
        --port) port="$2"; shift 2 ;;
        --log-dir) log_dir="$2"; shift 2 ;;
        --timeout) time_limit="$2"; shift 2 ;;
        --help|-h) usage; exit 0 ;;
        -*) echo "error: unknown option: $1" >&2; exit 99 ;;
        *)
            if [ -z "$team_l" ]; then
                team_l="$1"
            elif [ -z "$team_r" ]; then
                team_r="$1"
            else
                echo "error: too many arguments: $1" >&2
                exit 99
            fi
            shift
            ;;
    esac
done

team_l="${team_l:-$top_dir/build/bin}"
team_r="${team_r:-$team_l}"
if [ -z "$server" ]; then
    server=$(command -v rcssserver) || {
        echo "error: rcssserver is not found. Give it by --server or RCSSSERVER." >&2
        exit 99
    }
fi
if [ ! -x "$server" ]; then
    echo "error: $server is not an executable file" >&2
    exit 99
fi
for dir in "$team_l" "$team_r"; do
    if [ ! -x "$dir/start.sh" ]; then
        echo "error: $dir/start.sh is not an executable file" >&2
        exit 99
    fi
done
for command in timeout setsid; do
    command -v "$command" > /dev/null || { echo "error: $command is not found" >&2; exit 99; }
done

if [ -z "$log_dir" ]; then
    log_dir=$(mktemp -d "${TMPDIR:-/tmp}/helios-base-game.XXXXXX") || exit 99
fi
mkdir -p "$log_dir/home" || exit 99
log_dir=$(cd "$log_dir" && pwd)
if ls "$log_dir"/*.rcg > /dev/null 2>&1; then
    echo "error: $log_dir has the logs of another game" >&2
    exit 99
fi

name_l=HELIOS_L
name_r=HELIOS_R
last_cycle=$((half_time * 10 * 2))

echo "rcssserver: $server"
echo "team L ($name_l): $team_l"
echo "team R ($name_r): $team_r"
echo "half time: $half_time s ($last_cycle cycles), port: $port"
echo "logs: $log_dir"

# wait until a fixed string appears in a file (at most $3 seconds)
wait_for()
{
    count=0
    while ! grep -q -F -e "$2" "$1" 2> /dev/null; do
        count=$((count + 1))
        if [ "$count" -gt $(($3 * 5)) ]; then
            return 1
        fi
        sleep 0.2
    done
    return 0
}

server_pid=""
team_l_pid=""
team_r_pid=""

# start a team ($1: directory, $2: team name, $3: log file) in a new session.
# The process group ID of the team is $! (setsid runs start.sh in the same
# process, because a background process of this script is not a group leader).
start_team()
{
    (cd "$1" && exec setsid ./start.sh -t "$2" -p "$port" -P $((port + 2))) > "$3" 2>&1 &
}

# true if a process of the team ($1: process group ID) is running
# (kill of dash takes a process group only in the form of "kill -s SIGNAL -- -ID")
team_running()
{
    [ -n "$1" ] && kill -s 0 -- "-$1" 2> /dev/null
}

stop_team()
{
    if team_running "$1"; then
        kill -s TERM -- "-$1" 2> /dev/null
    fi
}

# stop everything, also when this script is interrupted
cleanup()
{
    stop_team "$team_l_pid"
    stop_team "$team_r_pid"
    if [ -n "$server_pid" ] && kill -0 "$server_pid" 2> /dev/null; then
        kill -TERM "$server_pid" 2> /dev/null
    fi
}
trap cleanup EXIT
trap 'exit 99' HUP INT TERM

begin=$(date +%s)

HOME="$log_dir/home" timeout "$time_limit" "$server" \
    server::port="$port" \
    server::coach_port=$((port + 1)) \
    server::olcoach_port=$((port + 2)) \
    server::synch_mode=true \
    server::auto_mode=true \
    server::half_time="$half_time" \
    server::nr_extra_halfs=0 \
    server::penalty_shoot_outs=false \
    server::game_log_dir="$log_dir" \
    server::text_log_dir="$log_dir" \
    server::game_log_compression=0 \
    server::text_log_compression=0 \
    > "$log_dir/server.log" 2>&1 &
server_pid=$!

# The output of rcssserver is buffered, so it cannot tell when rcssserver is
# ready. Wait a second, and check that it is running.
sleep 1
if ! kill -0 "$server_pid" 2> /dev/null; then
    echo "error: rcssserver did not start (see $log_dir/server.log)" >&2
    exit 99
fi

# Team L connects first. Team R is started after all the agents of team L
# have connected, so that the sides are fixed. The agents write their output
# line by line.
start_team "$team_l" "$name_l" "$log_dir/team-l.log"
team_l_pid=$!
wait_for "$log_dir/team-l.log" "$name_l: init ok.  unum: 11 " 30
wait_for "$log_dir/team-l.log" "$name_l coach: [" 30
start_team "$team_r" "$name_r" "$log_dir/team-r.log"
team_r_pid=$!

wait "$server_pid"
server_status=$?
server_pid=""
end=$(date +%s)

# The agents end a few seconds after rcssserver.
count=0
while team_running "$team_l_pid" || team_running "$team_r_pid"; do
    count=$((count + 1))
    if [ "$count" -gt 150 ]; then
        echo "the agents did not end in 30 seconds after rcssserver. They are stopped." >&2
        stop_team "$team_l_pid"
        stop_team "$team_r_pid"
        break
    fi
    sleep 0.2
done
team_l_pid=""
team_r_pid=""

# ---------------------------------------------------------------------------
# check the results

result=0
fail()
{
    echo "FAIL: $*" >&2
    result=1
}

if [ "$server_status" -eq 124 ]; then
    fail "the game did not end in $time_limit seconds"
elif [ "$server_status" -ne 0 ]; then
    fail "rcssserver exited with status $server_status"
fi
if ! grep -q -F "Game Over" "$log_dir/server.log"; then
    fail "rcssserver did not print 'Game Over'"
fi

for name in "$name_l" "$name_r"; do
    n=$(grep -c -E "^A new \(v[0-9]+\) player \($name [0-9]+\) connected" "$log_dir/server.log")
    [ "$n" -eq 11 ] || fail "$n players of $name connected (expected 11)"
    n=$(grep -c -E "^A new \(v[0-9]+\) online coach \($name\) connected" "$log_dir/server.log")
    [ "$n" -eq 1 ] || fail "$n online coaches of $name connected (expected 1)"
done

rcg=$(ls "$log_dir"/*.rcg 2> /dev/null | head -n 1)
rcl=$(ls "$log_dir"/*.rcl 2> /dev/null | head -n 1)
if [ -z "$rcg" ] || [ -z "$rcl" ]; then
    fail "no rcg or rcl log in $log_dir"
else
    time_over=$(grep -o -E '^\(playmode [0-9]+ time_over\)' "$rcg" | tail -n 1 | sed -E 's/^\(playmode ([0-9]+) .*$/\1/')
    if [ "${time_over:-}" != "$last_cycle" ]; then
        fail "the game did not reach the last cycle $last_cycle (time_over: ${time_over:-none})"
    fi
    # "CYCLE,SUBCYCLE<TAB>Recv TEAM_UNUM: (bye)"
    n_bye=$(grep -c -F ': (bye)' "$rcl")
    early=$(grep -F ': (bye)' "$rcl" | awk -F, -v last="$last_cycle" '$1 + 0 < last + 0' | wc -l)
    [ "$early" -eq 0 ] || fail "$early agents disconnected before the last cycle"
fi

for side in l r; do
    if [ "$side" = l ]; then name=$name_l; else name=$name_r; fi
    log="$log_dir/team-$side.log"
    n=$(grep -c -E "^$name [0-9]+: finished\.$" "$log")
    [ "$n" -eq 11 ] || fail "$n players of $name ended normally (expected 11)"
    n=$(grep -c -E "^$name coach: finished\.$" "$log")
    [ "$n" -eq 1 ] || fail "$n coaches of $name ended normally (expected 1)"
    if grep -i -E 'error|unsupported|segmentation fault|aborted|core dumped|terminate called' "$log" \
            > "$log_dir/team-$side.problems"; then
        fail "$(wc -l < "$log_dir/team-$side.problems") lines with errors in $log (see $log_dir/team-$side.problems)"
        head -n 10 "$log_dir/team-$side.problems" >&2
    else
        rm -f "$log_dir/team-$side.problems"
    fi
done

score=$(grep -E '^[[:space:]]*Score:' "$log_dir/server.log" | sed 's/^[[:space:]]*//')
echo "time: $((end - begin)) s, ${score:-no score}, bye: ${n_bye:-0}, time_over: ${time_over:-none}"
if [ "$result" -eq 0 ]; then
    echo "PASS: the game ran to the end (logs: $log_dir)"
else
    echo "FAIL: see the logs in $log_dir" >&2
fi
exit "$result"
