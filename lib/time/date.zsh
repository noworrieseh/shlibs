
# zsh: the zsh/datetime module formats the time without a process.
zmodload -F zsh/datetime b:strftime p:EPOCHSECONDS 2>/dev/null

__time_date() {
    strftime "$1" "$EPOCHSECONDS"
}
