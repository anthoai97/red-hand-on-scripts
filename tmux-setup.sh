#!/usr/bin/env bash
# Quick tmux setup for HTB Pwnbox: mouse scroll, select -> clipboard (herdr-style).
# Usage: curl -sL https://raw.githubusercontent.com/anthoai97/red-hand-on-scripts/main/tmux-setup.sh | bash

echo "[*] tmux-setup v7"

# </dev/null so apt can't eat the rest of the script when run via curl | bash
command -v xclip >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq xclip; } </dev/null >/dev/null 2>&1

cat > ~/.tmux.conf <<'EOF'
set -g mouse on
setw -g mode-keys vi
# Every tmux copy (drag, double/triple-click, Enter) goes to the system clipboard
set -s copy-command 'xclip -in -selection clipboard'

# Mouse select = copy.
# At the bottom: flash the highlight, then straight back to the prompt.
# Scrolled up: the highlight stays and the view doesn't move.
bind -T copy-mode-vi MouseDragEnd1Pane if -F '#{scroll_position}' \
  { send -X copy-pipe-no-clear } \
  { send -X copy-pipe-no-clear ; run -d 0.3 ; send -X cancel }
bind -T copy-mode-vi DoubleClick1Pane  select-pane \; send -X select-word \; send -X copy-pipe-no-clear
bind -T copy-mode-vi TripleClick1Pane  select-pane \; send -X select-line \; send -X copy-pipe-no-clear
bind -T copy-mode-vi MouseDown1Pane    select-pane \; send -X clear-selection

bind v split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
bind x kill-pane
EOF

# Scrolled up: typing jumps back to the prompt and types there.
# (Ctrl+C exits without typing; arrows/PgUp/PgDn still scroll)
for i in $(seq 33 126); do
  c=$(printf '%b' "\\0$(printf %o "$i")")
  if [ "$c" = "'" ]; then k="\"'\""; else k="'$c'"; fi
  echo "bind -T copy-mode-vi $k { send -X cancel ; send-keys -l $k }"
done >> ~/.tmux.conf

if tmux list-sessions >/dev/null 2>&1; then
  tmux source-file ~/.tmux.conf || echo "[!] tmux rejected ~/.tmux.conf"
fi
echo "[+] Done ($(tmux -V)). Select with the mouse to copy, Ctrl+Shift+V to paste. DISPLAY=${DISPLAY:-<unset>}"
