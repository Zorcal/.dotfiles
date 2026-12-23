#!/bin/zsh

# Activate zsh completion system.
autoload -Uz compinit
mkdir -p "$XDG_CACHE_HOME/zsh"
compinit -d "$XDG_CACHE_HOME/zsh/zcompdump"

# Make completion menus interactive.
zstyle ':completion:*' menu select

# Ignore case when nothing matches exactly.
zstyle ':completion:*' matcher-list '' 'm:{a-zA-Z}={A-Za-z}'
