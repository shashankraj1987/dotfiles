#!/usr/bin/env bash
# Add zoxide initialization to the shell that launched bootstrap.

active_shell_name() {
    local parent_command
    parent_command="$(ps -p "$PPID" -o comm= 2>/dev/null || true)"
    parent_command="${parent_command##*/}"
    parent_command="${parent_command#-}"

    case "$parent_command" in
        bash|zsh|fish) printf '%s\n' "$parent_command"; return ;;
    esac

    local login_shell="${SHELL:-}"
    login_shell="${login_shell##*/}"
    case "$login_shell" in
        bash|zsh|fish) printf '%s\n' "$login_shell" ;;
        *) return 1 ;;
    esac
}

step_zoxide() {
    local shell_name config_file init_line
    if ! shell_name="$(active_shell_name)"; then
        write_warn "Could not identify a supported shell for zoxide (bash, zsh, or fish)."
        return
    fi

    case "$shell_name" in
        bash)
            config_file="$HOME/.bashrc"
            init_line='if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init bash)"; fi'
            ;;
        zsh)
            config_file="$HOME/.zshrc"
            init_line='if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init zsh)"; fi'
            ;;
        fish)
            config_file="$HOME/.config/fish/config.fish"
            init_line='if type -q zoxide; zoxide init fish | source; end'
            ;;
    esac

    local begin_marker='# >>> dotfiles zoxide >>>'
    local end_marker='# <<< dotfiles zoxide <<<'
    local block
    block="$(printf '%s\n%s\n%s' "$begin_marker" "$init_line" "$end_marker")"

    mkdir -p "$(dirname "$config_file")"
    touch "$config_file"

    if ! grep -qF "$begin_marker" "$config_file" &&
        grep -Eq "^[[:space:]]*[^[:space:]#].*zoxide[[:space:]]+init[[:space:]]+$shell_name([[:space:]\"')|;]|$)" "$config_file"; then
        write_skip "zoxide is already initialized in $config_file."
        return
    fi

    if grep -qF "$begin_marker" "$config_file"; then
        local current
        current="$(awk -v b="$begin_marker" -v e="$end_marker" '
            $0==b {flag=1}
            flag {print}
            $0==e {flag=0}
        ' "$config_file")"

        if [ "$current" = "$block" ]; then
            write_skip "zoxide is already configured for $shell_name."
            return
        fi

        backup_file "$config_file" >/dev/null
        awk -v b="$begin_marker" -v e="$end_marker" '
            $0==b {flag=1; next}
            $0==e {flag=0; next}
            !flag {print}
        ' "$config_file" > "$config_file.tmp"
        mv "$config_file.tmp" "$config_file"
    fi

    printf '\n%s\n' "$block" >> "$config_file"
    write_success "zoxide initialization added to $config_file."
}

register_step "zoxide"
