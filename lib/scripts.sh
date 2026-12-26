# lib/scripts.sh - helper functions used by install.sh (sourced)
# Kept separate from install.sh so --check / tests can render files the same
# way the installer does.

# Escape a string used on the right-hand side of a sed s/// replacement, so a
# $HOME containing &, \ or the | delimiter cannot corrupt the rewrite.
sed_repl_escape() {
    printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

# Print a source file as it would be installed: text files get placeholders
# rewritten for this machine ({{USER_HOME}} -> $HOME, {{USER_NAME}} -> user),
# everything else is copied byte for byte.
render_src() {
    if grep -Iq '^' "$1" && grep -qE '\{\{USER_HOME\}\}|\{\{USER_NAME\}\}' "$1"; then
        sed \
            -e "s|{{USER_HOME}}|$(sed_repl_escape "$USER_HOME")|g" \
            -e "s|{{USER_NAME}}|$(sed_repl_escape "$USER_NAME")|g" \
            "$1"
    else
        cat "$1"
    fi
}
