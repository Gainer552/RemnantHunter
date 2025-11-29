#!/usr/bin/env bash

set -euo pipefail

DELAY="${1:-2}"
LOGFILE="./remnanthunter.txt"
: > "$LOGFILE"  # Ensure the log file is clean

RED="\033[31m"; YELLOW="\033[33m"; GREEN="\033[32m"; RESET="\033[0m"

hash_file() {
    local f="$1"
    if [[ -e "$f" ]]; then sha256sum "$f" 2>/dev/null | awk '{print $1}'; else echo "missing"; fi
}

snapshot_pid() {
    local pid="$1" out="$2/$pid"
    mkdir -p "$out/fd"

    hash_file /proc/$pid/environ > "$out/environ"
    readlink /proc/$pid/cwd 2>/dev/null | sha256sum | awk '{print $1}' > "$out/cwd"
    readlink /proc/$pid/exe 2>/dev/null | sha256sum | awk '{print $1}' > "$out/exe"

    for fd in /proc/$pid/fd/*; do
        [[ -L "$fd" ]] || continue
        local name="$(basename "$fd")"
        readlink "$fd" | sha256sum | awk '{print $1}' > "$out/fd/$name"
    done

    awk '/PPid/ {print $2}' /proc/$pid/status 2>/dev/null > "$out/ppid"
}

compare_ppid_drift() {
    local pid="$1" before="$2/$1" after="$3/$1"
    local ppid="$(cat "$before/ppid" 2>/dev/null || echo 0)"

    [[ "$ppid" -eq 0 ]] && return
    [[ ! -d "$after/$ppid" ]] && return

    for f in environ cwd exe; do
        if [[ -f "$after/$pid/$f" && -f "$after/$ppid/$f" ]]; then
            if ! diff -q "$after/$pid/$f" "$after/$ppid/$f" >/dev/null; then
                printf "%b%-10s%-15s%-60s%b\n" "$YELLOW" "$pid" "Fork Drift:$f" "Parent $ppid mismatch" "$RESET" | tee -a "$LOGFILE"
            fi
        fi
    done
}

compare_snapshots() {
    local before="$1" after="$2"

    printf "%-10s %-15s %-60s\n" "PID" "Issue" "Detail" | tee -a "$LOGFILE"
    printf '%*s\n' "120" | tr ' ' '-' | tee -a "$LOGFILE"

    for dir in "$before"/*; do
        local pid="$(basename "$dir")"
        local bdir="$before/$pid" adir="$after/$pid"

        if [[ ! -d "$adir" ]]; then
            printf "%b%-10s %-15s %-60s%b\n" "$RED" "$pid" "DeadArtifacts" \
                "PID died; checking leftover artifacts" "$RESET" | tee -a "$LOGFILE"
            continue
        fi

        for f in environ cwd exe; do
            if [[ -f "$bdir/$f" && -f "$adir/$f" ]]; then
                if ! diff -q "$bdir/$f" "$adir/$f" >/dev/null; then
                    printf "%b%-10s %-15s %-60s%b\n" "$YELLOW" "$pid" "HashDrift:$f" \
                        "Changed across snapshot" "$RESET" | tee -a "$LOGFILE"
                fi
            fi
        done

        compare_ppid_drift "$pid" "$before" "$after"
    done
}

TMP1="./.snap_before_$$"
TMP2="./.snap_after_$$"
mkdir -p "$TMP1" "$TMP2"

for pid in /proc/[0-9]*; do snapshot_pid "$(basename "$pid")" "$TMP1"; done

echo "[*] Waiting $DELAY seconds..." | tee -a "$LOGFILE"
sleep "$DELAY"

for pid in /proc/[0-9]*; do snapshot_pid "$(basename "$pid")" "$TMP2"; done

echo "[*] Comparing snapshots..." | tee -a "$LOGFILE"
compare_snapshots "$TMP1" "$TMP2"

rm -rf "$TMP1" "$TMP2"
echo "[*] DFIR scan complete — results saved to remnanthunter.txt" | tee -a "$LOGFILE"
