#!/bin/zsh

# Enable vi mode.
bindkey -v

# Reduce delay when switching modes.
export KEYTIMEOUT=1

# Improve backspace behavior.
bindkey -v '^?' backward-delete-char

# Delete the previous word with ctrl-w.
bindkey '^W' backward-kill-word

# Delete to the start of the line with ctrl-u.
bindkey '^U' backward-kill-line

# Search history with ctrl-r, insert a path with ctrl-t, jump to a folder with alt-c.
# Skipped when a script starts the shell, because fzf prints warnings there.
[[ -t 0 ]] && source <(fzf --zsh)

# Go through commands that start with what's typed, using up and down.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search

# Allow comments in pasted commands.
setopt INTERACTIVE_COMMENTS

# Edit command line in $EDITOR with ctrl-e.
autoload edit-command-line
zle -N edit-command-line

bindkey '^e' edit-command-line
bindkey -M vicmd '^e' edit-command-line

# Fix delete key behavior in vi modes.
bindkey -M vicmd '^[[3~' vi-delete-char
bindkey -M visual '^[[3~' vi-delete

# Change cursor shape depending on vi mode.
function zle-keymap-select() {
    case $KEYMAP in
        vicmd)
            echo -ne '\e[1 q' ;;      # block cursor
        viins|main)
            echo -ne '\e[5 q' ;;      # beam cursor
    esac
}

zle -N zle-keymap-select

# Start each shell in insert mode.
function zle-line-init() {
    zle -K viins
    echo -ne '\e[5 q'
}

zle -N zle-line-init

# Restore beam cursor before commands execute.
preexec() {
    echo -ne '\e[5 q'
}
