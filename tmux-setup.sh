#!/usr/bin/env bash
# Quick tmux setup for HTB Pwnbox: mouse select/copy/paste like a normal terminal.
# Usage: curl -sL https://raw.githubusercontent.com/anthoai97/red-hand-on-scripts/main/tmux-setup.sh | bash

echo "[*] tmux-setup v9"

# Detect clipboard tool (macOS pbcopy or Linux xclip)
if [ "$(uname)" = "Darwin" ]; then
  COPY_CMD='pbcopy'
  PASTE_CMD='pbpaste'
else
  # </dev/null so apt can't eat the rest of the script when run via curl | bash
  command -v xclip >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq xclip; } </dev/null >/dev/null 2>&1
  COPY_CMD='xclip -in -selection clipboard'
  PASTE_CMD='xclip -out -selection clipboard'
fi

cat > ~/.tmux.conf <<EOF
set -g mouse on
setw -g mode-keys vi
set -s copy-command '$COPY_CMD'

# --- COPY: mouse select = instant clipboard copy ---
# At the bottom: flash highlight, then back to prompt.
# Scrolled up: highlight stays, view doesn't jump.
bind -T copy-mode-vi MouseDragEnd1Pane if -F '#{scroll_position}' \\
  { send -X copy-pipe-no-clear } \\
  { send -X copy-pipe-no-clear ; run -d 0.3 ; send -X cancel }

# Double-click = select word + copy (works from normal mode too)
bind -T copy-mode-vi DoubleClick1Pane  select-pane \\; send -X select-word \\; send -X copy-pipe-no-clear
bind -T root         DoubleClick1Pane  select-pane \\; copy-mode \\; send -X select-word \\; send -X copy-pipe-no-clear

# Triple-click = select line + copy (works from normal mode too)
bind -T copy-mode-vi TripleClick1Pane  select-pane \\; send -X select-line \\; send -X copy-pipe-no-clear
bind -T root         TripleClick1Pane  select-pane \\; copy-mode \\; send -X select-line \\; send -X copy-pipe-no-clear

# Click clears selection (don't exit copy mode if scrolled up)
bind -T copy-mode-vi MouseDown1Pane    select-pane \\; send -X clear-selection

# --- PASTE: prefix+p = paste from system clipboard ---
# (right-click won't work in browser-based terminals like Pwnbox)
bind p run '$PASTE_CMD | tmux load-buffer - && tmux paste-buffer -d'
# Middle-click paste (passes through most browsers unlike right-click)
bind -T root         MouseDown2Pane    run '$PASTE_CMD | tmux load-buffer - && tmux paste-buffer -d'
bind -T copy-mode-vi MouseDown2Pane    send -X cancel \\; run '$PASTE_CMD | tmux load-buffer - && tmux paste-buffer -d'

# --- SCROLL: smooth scroll-to-bottom exits copy mode ---
bind -T copy-mode-vi WheelDownPane if -F '#{==:#{scroll_position},0}' \\
  { send -X cancel } \\
  { send -X scroll-down ; send -X scroll-down ; send -X scroll-down }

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
echo "[+] Done ($(tmux -V)). Mouse select=copy, Ctrl+B then p=paste, middle-click=paste. DISPLAY=${DISPLAY:-<unset>}"
