#!/usr/bin/env bash
# The memory check before a session is made: the limits of the sessions that
# are running, plus the new one's, against the host's memory times
# MEM_OVERCOMMIT. The answer must not depend on how much happens to be free at
# that instant, which is what it used to be measured against.  [physical B10]
#
# This is the admission check only. The limits themselves are cgroup limits
# set by Podman; start.sh checks what is asked for and `./sandbox verify`
# checks that it holds.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
setup
make_root
make_repo "$T/src"
export SANDBOX_TEST_ANTHROPIC_KEY="sk-ant-test-0123456789"
doctor() { "$ROOT/scripts/doctor.sh" "$@"; }
run() { "$ROOT/sandbox" run "$T/src" "$@" </dev/null; }
sessions() { find "$SANDBOX_STATE_DIR" -maxdepth 1 -name 'asb-*' | wc -l | tr -d ' '; }

# A host of <total> MB with <available> MB free, as /proc/meminfo would say.
host() {
  printf 'MemTotal: %s kB\nMemFree: 1 kB\nMemAvailable: %s kB\n' "$(( $1 * 1024 ))" "$(( $2 * 1024 ))" > "$T/meminfo"
}
export SANDBOX_MEMINFO="$T/meminfo"
mb=$(( 1024 * 1024 ))

# --- doctor.sh alone ----------------------------------------------------------------
host 1024 1024
says   "what fits is passed, with the host's size" "running sessions hold 0.0 GB of this host's 1.0 GB" doctor --memory $(( 512 * mb ))
check  "exactly the host's memory still fits" doctor --memory $(( 1024 * mb ))
refuse "one byte more does not" doctor --memory $(( 1024 * mb + 1 ))
says   "the refusal says by how much" "1 MB more than this host has (1.0 GB)" doctor --memory $(( 1024 * mb + 1 ))
says   "the refusal names the setting" "raise MEM_OVERCOMMIT" doctor --memory $(( 2048 * mb ))

# Little free right now is a warning, not a refusal: the old check refused here.
host 1024 100
check  "memory that is short right now does not refuse" doctor --memory $(( 512 * mb ))
says   "... it is a warning in the report" "warn  only 0.0 GB of memory is free right now" doctor --memory $(( 512 * mb ))
says   "... and run is told too" "warning: only 0.0 GB of memory is free right now" doctor --preflight --memory $(( 512 * mb ))
host 1024 1024
out="$(doctor --preflight --memory $(( 512 * mb )) 2>&1)" || fail "preflight refused what fits"
case "$out" in *warning*) fail "a warning with enough free memory: $out" ;; *) pass "no warning when enough is free" ;; esac

# MEM_OVERCOMMIT, in tenths.
refuse "1.5 GB is refused on a 1 GB host" doctor --memory $(( 1536 * mb ))
check  "... and fits when memory may be promised twice" doctor --overcommit 20 --memory $(( 1536 * mb ))
says   "... which the line says" "of this host's 1.0 GB, counted 2.0 times (MEM_OVERCOMMIT)" doctor --overcommit 20 --memory $(( 1536 * mb ))
refuse "... but not past twice" doctor --overcommit 20 --memory $(( 2048 * mb + 1 ))
for value in 9 0 05 1.5 x ''; do
  status=0
  doctor --overcommit "$value" --memory 1 >/dev/null 2>&1 || status=$?
  if [ "$status" -eq 2 ]; then pass "--overcommit '$value' is a usage error"; else fail "--overcommit '$value': exit status $status, expected 2"; fi
done

# Podman cannot say what is running: that is not "nothing is running".
FAKE_PODMAN_FAIL=ps says "a listing that fails is a refusal" "could not list the running sessions" doctor --memory 1

# No /proc/meminfo (macOS): Podman's machine is asked.
export SANDBOX_MEMINFO="$T/absent"
FAKE_PODMAN_MEMTOTAL=$(( 1024 * mb )) refuse "without /proc/meminfo, Podman's total is used" doctor --memory $(( 1024 * mb + 1 ))
FAKE_PODMAN_MEMTOTAL=$(( 1024 * mb )) check  "... both ways" doctor --memory $(( 1024 * mb ))
export SANDBOX_MEMINFO="$T/meminfo"

# --- through ./sandbox: sessions that are running count -------------------------------
# A session here may use 0.7 GB (the sizes in lib.sh), so a 1 GB host holds one.
host 1024 1024
run >/dev/null 2>&1 || fail "the first session did not start"
first="$(only_session)"
check  "one session is running" test "$(sessions)" -eq 1
# doctor asks whether one more default session fits: here it does not.
says   "doctor counts what it holds" "running sessions already hold 0.7 GB" "$ROOT/sandbox" doctor

: > "$FAKE_PODMAN_LOG"
out="$(run 2>&1)" && fail "a second session was let in on a host that holds one"
case "$out" in
  *"refused: the session may use up to 0.7 GB of memory and running sessions already hold 0.7 GB"*"more than this host has (1.0 GB)"*) pass "the second session is refused, and told why" ;;
  *) fail "the second refusal does not say what is held: $out" ;;
esac
if grep -qE '^(create|network	create|volume	create|start)' "$FAKE_PODMAN_LOG"; then fail "refused, but only after creating something"; else pass "... before anything is created"; fi
check  "... and leaves no session behind" test "$(sessions)" -eq 1

# The same refusal with plenty free and with none: the instant does not matter.
host 1024 10
refuse "it is refused with little free" run
host 1024 1024
refuse "... and with everything free" run

# MEM_OVERCOMMIT in the settings file lets the second one in, and not a third.
printf 'MEM_OVERCOMMIT=1.5\n' >> "$T/config/settings"
out="$(run 2>&1)" || fail "MEM_OVERCOMMIT=1.5 did not let a second session in: $out"
check  "MEM_OVERCOMMIT=1.5 lets a second session in" test "$(sessions)" -eq 2
says   "... a third is refused, with the factor named" "counted 1.5 times (MEM_OVERCOMMIT)" run
check  "... and not made" test "$(sessions)" -eq 2

# destroy gives the memory back.
SANDBOX_SESSION="$first" "$ROOT/sandbox" destroy >/dev/null 2>&1 || fail "destroy failed"
out="$(run 2>&1)" || fail "after destroy the freed memory was not counted as free: $out"
check  "after destroy there is room again" test "$(sessions)" -eq 2

# A value that is not a factor is refused before anything is made.
for value in 0 0.5 1.25 two 10; do
  printf 'MEM_OVERCOMMIT=%s\n' "$value" >> "$T/config/settings"
  says "MEM_OVERCOMMIT=$value is refused by run" "MEM_OVERCOMMIT: '$value' is not a factor" run
  says "... and by doctor" "MEM_OVERCOMMIT: '$value' is not a factor" "$ROOT/sandbox" doctor
done
check  "... with no session made" test "$(sessions)" -eq 2

finish
