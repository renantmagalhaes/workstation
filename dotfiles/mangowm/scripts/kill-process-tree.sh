#!/usr/bin/env bash
# Kill one or more processes and every descendant in their process trees.
# Usage: kill-process-tree.sh <pid> [pid...]
set -euo pipefail

if [[ $# -lt 1 ]]; then
    echo "Usage: $0 <pid> [pid...]" >&2
    exit 2
fi

targets=()
for arg in "$@"; do
    if [[ ! "$arg" =~ ^[0-9]+$ ]]; then
        echo "Invalid PID: $arg" >&2
        exit 2
    fi
    if (( arg <= 1 )); then
        echo "Refusing to kill PID $arg" >&2
        exit 1
    fi
    if [[ ! -d "/proc/$arg" ]]; then
        echo "Process $arg no longer exists" >&2
        continue
    fi
    targets+=("$arg")
done

if ((${#targets[@]} == 0)); then
    exit 0
fi

declare -A children=()
while read -r pid ppid; do
    [[ -n "${pid:-}" && -n "${ppid:-}" ]] || continue
    children["$ppid"]+=" $pid"
done < <(ps -eo pid=,ppid= 2>/dev/null || true)

# Collect each whole tree before sending any signal. Killing the parent first
# would reparent children to init and lose the tree structure.
declare -A seen=()
pids=()
for target in "${targets[@]}"; do
    stack=("$target")
    while ((${#stack[@]} > 0)); do
        cur="${stack[-1]}"
        unset 'stack[-1]'
        [[ "$cur" == "$$" ]] && continue
        [[ -n "${seen[$cur]:-}" ]] && continue
        seen["$cur"]=1
        pids+=("$cur")
        for child in ${children["$cur"]:-}; do
            stack+=("$child")
        done
    done
done

if ((${#pids[@]} == 0)); then
    exit 0
fi

# Ask the whole tree to terminate first, parent included.
for pid in "${pids[@]}"; do
    kill -TERM "$pid" 2>/dev/null || true
done

# Give apps a moment to exit cleanly, then force-kill any stragglers.
for _ in {1..10}; do
    alive=0
    for pid in "${pids[@]}"; do
        if kill -0 "$pid" 2>/dev/null; then
            alive=1
            break
        fi
    done
    (( alive == 0 )) && break
    sleep 0.1
done

for pid in "${pids[@]}"; do
    if kill -0 "$pid" 2>/dev/null; then
        kill -KILL "$pid" 2>/dev/null || true
    fi
done
