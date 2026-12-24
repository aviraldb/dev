#!/usr/bin/env bash
# preset_sessions
# Fuzzy-find a project directory and jump into it: creates a tmux session
# for it if needed, otherwise switches to the one already running.
# Meant to be launched from sessioner.sh (PRESET entry) inside a tmux popup.
#
# Each new session gets 4 windows:
#   1 vim   - neovim in the project root
#   2 shell - plain shell
#   3 shell - plain shell
#   4 run   - 2x2 grid of panes (see RUNNER_CMDS)
set -euo pipefail

# ── CONFIG ──────────────────────────────────────────────────────────────
# Directories whose immediate subdirectories (SEARCH_DEPTH levels deep)
# are each treated as a project.
SEARCH_DIRS=(
    "$HOME/Development/Projects"
    "$HOME/Development/Playground"
    "$HOME/Development/Builds"
    # "$HOME/.config"
)
SEARCH_DEPTH=1

# One-off directories to include as-is, wherever they live.
PROJECT_DIRS=(
    # "$HOME/dotfiles"
    # "$HOME/notes"
)

# Command to auto-run in each pane of the "run" window, in pane order
# (top-left, top-right, bottom-left, bottom-right). An empty entry leaves
# that pane at the shell prompt.
RUNNER_CMDS=(
    ""
    ""
    ""
    ""
)
# ────────────────────────────────────────────────────────────────────────

# ── PICK A PROJECT ──────────────────────────────────────────────────────
declare -A path_map
display_list=()

for dir in "${SEARCH_DIRS[@]}"; do
    [[ -d "$dir" ]] || continue
    while IFS= read -r found; do
        name=$(basename "$found")
        path_map["$name"]="$found"
        display_list+=("$name")
    done < <(find "$dir" -mindepth 1 -maxdepth "$SEARCH_DEPTH" -type d 2>/dev/null)
done

for dir in "${PROJECT_DIRS[@]}"; do
    [[ -d "$dir" ]] || continue
    name=$(basename "$dir")
    path_map["$name"]="$dir"
    display_list+=("$name")
done

# Exit quietly if fzf is cancelled (Esc/Ctrl-C) or nothing is selected.
selection=$(
    printf '%s\n' "${display_list[@]}" \
        | awk '!seen[$0]++' \
        | fzf --prompt="project> " --height=100% --border
) || exit 0
[[ -z "$selection" ]] && exit 0

target_dir="${path_map[$selection]}"
# tmux session names can't contain dots.
session_name=$(echo "$selection" | tr . _)

# ── CREATE SESSION IF IT DOESN'T EXIST ──────────────────────────────────
if ! tmux has-session -t "$session_name" 2>/dev/null; then
    # Window 1: neovim
    tmux new-session -d -s "$session_name" -n "vim" -c "$target_dir"
    tmux send-keys -t "$session_name:1" "nvim ." C-m

    # Window 2: shell
    tmux new-window -t "$session_name" -n "shell" -c "$target_dir"
    tmux send-keys -t "$session_name:2" "clear" C-m

    # Window 3: shell
    tmux new-window -t "$session_name" -n "shell" -c "$target_dir"
    tmux send-keys -t "$session_name:3" "clear" C-m

    # Window 4: runner, split into a 2x2 grid of four panes
    tmux new-window -t "$session_name" -n "run" -c "$target_dir"
    tmux split-window -h -t "$session_name:4" -c "$target_dir"
    tmux split-window -v -t "$session_name:4" -c "$target_dir"
    tmux split-window -v -t "$session_name:4" -c "$target_dir"
    tmux select-layout -t "$session_name:4" tiled
    for i in "${!RUNNER_CMDS[@]}"; do
        pane=$((i + 1))
        tmux send-keys -t "$session_name:4.$pane" "clear" C-m
        cmd="${RUNNER_CMDS[$i]}"
        [[ -z "$cmd" ]] && continue
        tmux send-keys -t "$session_name:4.$pane" "$cmd" C-m
    done

    tmux select-window -t "$session_name:1"
fi

# ── SWITCH / ATTACH ─────────────────────────────────────────────────────
if [[ -n "${TMUX:-}" ]]; then
    tmux switch-client -t "$session_name"
else
    tmux attach-session -t "$session_name"
fi
