#!/usr/bin/env bash
# sessioner
# tmux session selector, meant to run inside a tmux popup.
# Pick an existing session to switch to, or one of the special entries:
#   scratch -> open (or re-enter) a throwaway session named "scratch"
#   PRESET  -> launch the project picker (preset_sessions.sh)
#   NEW     -> create a new named session
#
# Note: no -e on purpose. fzf exits non-zero on Esc/Ctrl-C (130) or
# no-match (1), and -e would kill the script before we can check for it.
set -uo pipefail

PRESET_SCRIPT="$HOME/.config/tmux/scripts/preset_sessions.sh"
SCRATCH_NAME="scratch"

# Switch to a session if we're inside tmux, otherwise attach to it.
go_to_session() {
    if [ -n "${TMUX:-}" ]; then
        tmux switch-client -t "$1"
    else
        tmux attach -t "$1"
    fi
}

# Create a detached session with 3 shell windows (does not switch to it).
create_basic_session() {
    local name="$1"
    tmux new-session -d -s "$name" -n "shell" -c "$PWD"
    tmux new-window -t "$name:" -n "shell" -c "$PWD"
    tmux new-window -t "$name:" -n "shell" -c "$PWD"
    tmux select-window -t "$name:^"
}

mapfile -t sessions < <(tmux list-sessions -F "#S" 2>/dev/null)

# awk drops duplicates, so "scratch" isn't listed twice once it exists.
choice=$(printf '%s\n' "${sessions[@]}" "$SCRATCH_NAME" "PRESET" "NEW" \
    | awk '!seen[$0]++' \
    | fzf --prompt="Tmux Session: ")
fzf_status=$?

if [ "$fzf_status" -ne 0 ] || [ -z "$choice" ]; then
    exit 0
fi

# Check real sessions first so a session literally named "NEW" or
# "PRESET" doesn't get shadowed by the reserved words below.
for s in "${sessions[@]}"; do
    if [ "$s" = "$choice" ]; then
        go_to_session "$choice"
        exit 0
    fi
done

case "$choice" in
    "$SCRATCH_NAME")
        # Doesn't exist yet (existing sessions were handled above).
        create_basic_session "$SCRATCH_NAME"
        go_to_session "$SCRATCH_NAME"
        ;;
    NEW)
        read -r -p "Session Name: " name
        if [ -z "$name" ]; then
            name=$(date +"session-%H%M%S")
        fi
        create_basic_session "$name"
        go_to_session "$name"
        ;;
    PRESET)
        if [ -x "$PRESET_SCRIPT" ]; then
            "$PRESET_SCRIPT"
        else
            notify-send "sessioner: $PRESET_SCRIPT is missing or not executable"
        fi
        ;;
esac
