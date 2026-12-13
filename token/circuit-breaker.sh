#!/usr/bin/env bash
set -euo pipefail

# Lean Agent - Per-Run Token Budget & Loop Circuit Breaker
# Tracks cumulative input, cached_input, output, and reasoning tokens per run,
# plus iterations, recursion depth, and retries with exponential backoff.
# Exits with code 42 and prints an honest STOP report whenever any limit is exceeded.
#
# Usage:
#   ./token/circuit-breaker.sh init <state_file> [max_total_tok] [max_iters] [max_depth] [max_retries] [backoff_base_sec]
#   ./token/circuit-breaker.sh step <state_file> <in_tok> <cached_tok> <out_tok> <reason_tok> [depth]
#   ./token/circuit-breaker.sh retry <state_file> [no_sleep]
#   ./token/circuit-breaker.sh status <state_file>

find_python() {
  if command -v python3 >/dev/null 2>&1; then
    echo "python3"
  elif command -v python >/dev/null 2>&1; then
    echo "python"
  else
    echo ""
  fi
}

PY_BIN="$(find_python)"
if [[ -z "$PY_BIN" ]]; then
  echo "Error: python3/python is required to run circuit-breaker.sh" >&2
  exit 1
fi

CMD="${1:-}"
STATE_FILE="${2:-}"

if [[ -z "$CMD" || -z "$STATE_FILE" ]]; then
  echo "Usage: $0 {init|step|retry|status} <state_file> ..." >&2
  exit 1
fi

shift 2

CB_PY='
import json, sys, time

cmd = sys.argv[1]
state_path = sys.argv[2]
args = sys.argv[3:]

def save(d):
    with open(state_path, "w", encoding="utf-8") as fh:
        json.dump(d, fh, indent=2)

def load():
    with open(state_path, "r", encoding="utf-8") as fh:
        return json.load(fh)

if cmd == "init":
    max_total = int(args[0]) if len(args) > 0 else 100000
    max_iters = int(args[1]) if len(args) > 1 else 12
    max_depth = int(args[2]) if len(args) > 2 else 3
    max_retries = int(args[3]) if len(args) > 3 else 3
    backoff_base = float(args[4]) if len(args) > 4 else 2.0
    limits = {
        "max_total_tokens": max_total,
        "max_iterations": max_iters,
        "max_recursion_depth": max_depth,
        "max_retries": max_retries,
        "backoff_base_sec": backoff_base,
    }
    state = {
        "status": "ACTIVE",
        "stop_reason": None,
        "limits": limits,
        "usage": {
            "input_tokens": 0,
            "cached_input_tokens": 0,
            "output_tokens": 0,
            "reasoning_tokens": 0,
            "cumulative_total_tokens": 0,
            "iterations": 0,
            "max_seen_depth": 0,
            "retries": 0,
        },
    }
    save(state)
    print("[circuit-breaker:init] limits={} state={}".format(limits, state_path))
    sys.exit(0)

state = load()
lim = state["limits"]
u = state["usage"]

if cmd == "status":
    print(json.dumps(state, indent=2))
    sys.exit(42 if state["status"] == "TRIPPED" else 0)

if state["status"] == "TRIPPED":
    print("[CIRCUIT-BREAKER STOP] Already tripped: {}".format(state["stop_reason"]))
    sys.exit(42)

if cmd == "step":
    if len(args) < 4:
        print("Usage: circuit-breaker.sh step <state_file> <in_tok> <cached_tok> <out_tok> <reason_tok> [depth]", file=sys.stderr)
        sys.exit(1)
    in_t = int(args[0])
    ca_t = int(args[1])
    ou_t = int(args[2])
    re_t = int(args[3])
    depth = int(args[4]) if len(args) > 4 else 0

    u["input_tokens"] += in_t
    u["cached_input_tokens"] += ca_t
    u["output_tokens"] += ou_t
    u["reasoning_tokens"] += re_t
    tot = u["input_tokens"] + u["cached_input_tokens"] + u["output_tokens"] + u["reasoning_tokens"]
    u["cumulative_total_tokens"] = tot
    u["iterations"] += 1
    if depth > u["max_seen_depth"]:
        u["max_seen_depth"] = depth

    reasons = []
    if tot > lim["max_total_tokens"]:
        reasons.append("token_budget_exceeded ({} > {})".format(tot, lim["max_total_tokens"]))
    if u["iterations"] > lim["max_iterations"]:
        reasons.append("max_iterations_exceeded ({} > {})".format(u["iterations"], lim["max_iterations"]))
    if depth > lim["max_recursion_depth"]:
        reasons.append("max_recursion_depth_exceeded ({} > {})".format(depth, lim["max_recursion_depth"]))

    if reasons:
        reason_str = "; ".join(reasons)
        state["status"] = "TRIPPED"
        state["stop_reason"] = reason_str
        save(state)
        print(
            "[CIRCUIT-BREAKER STOP] reason={} in={} cached={} out={} reasoning={} iters={} depth={}".format(
                reason_str,
                u["input_tokens"],
                u["cached_input_tokens"],
                u["output_tokens"],
                u["reasoning_tokens"],
                u["iterations"],
                depth,
            )
        )
        sys.exit(42)

    save(state)
    print(
        "[circuit-breaker:ok] iter={}/{} total={}/{} (in={} cached={} out={} reasoning={}) depth={}/{}".format(
            u["iterations"],
            lim["max_iterations"],
            tot,
            lim["max_total_tokens"],
            u["input_tokens"],
            u["cached_input_tokens"],
            u["output_tokens"],
            u["reasoning_tokens"],
            depth,
            lim["max_recursion_depth"],
        )
    )
    sys.exit(0)

if cmd == "retry":
    no_sleep = (len(args) > 0 and args[0] == "no_sleep")
    u["retries"] += 1
    if u["retries"] > lim["max_retries"]:
        reason_str = "max_retries_exceeded ({} > {})".format(u["retries"], lim["max_retries"])
        state["status"] = "TRIPPED"
        state["stop_reason"] = reason_str
        save(state)
        print("[CIRCUIT-BREAKER STOP] reason={}".format(reason_str))
        sys.exit(42)
    wait_sec = lim["backoff_base_sec"] * (2 ** (u["retries"] - 1))
    save(state)
    if not no_sleep:
        time.sleep(wait_sec)
    print("[circuit-breaker:retry] attempt={}/{} backoff_sec={}".format(u["retries"], lim["max_retries"], wait_sec))
    sys.exit(0)

print("Error: Unknown command {}".format(cmd), file=sys.stderr)
sys.exit(1)
'

"$PY_BIN" -c "$CB_PY" "$CMD" "$STATE_FILE" "$@"
