#!/bin/zsh

source "$ZDOTDIR/history.zsh"
source "$ZDOTDIR/prompt.zsh"
source "$ZDOTDIR/completion.zsh"
source "$ZDOTDIR/plugins.zsh"
source "$ZDOTDIR/keybinds.zsh"
source "$ZDOTDIR/alias.zsh"

zsh_source_file "work.zsh"

export NODE_AUTH_TOKEN="$(security find-generic-password -s npm-pkg-github -w)"
