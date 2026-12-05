# Setup Notes

## Fresh Machine (Windows)

1. Install PowerShell 7 if it is not already available.
2. Clone this repository.
3. Optionally generate and commit `config/projects/projects.tsv` on the old
   machine, then run `pwsh -ExecutionPolicy Bypass -File .\bootstrap.ps1`.
4. Restart PowerShell.
5. Run `.\scripts\verify.ps1`.

### How It Works

`bootstrap.ps1` loads installer files from `installers/`. Each installer registers a step with `Register-BootstrapStep`.

The PowerShell installer replaces the user profile with a loader:

```powershell
. "D:\git_apps\Personal_Projects\dotfiles\profile.ps1"
```

That means the live shell configuration stays in this repository, and future changes apply after pulling the repo and restarting PowerShell.

The Windows package step installs Oh My Posh through Winget. The profile loads
its tracked theme before initializing zoxide.

Zoxide records a directory when a PowerShell prompt appears after a directory
change (`cd`, `Set-Location`, or `z`). Its initialization in `profile.ps1` must
come after Oh My Posh, which also defines the prompt. Zoxide does not import
previous PowerShell directory history or track changes made in File Explorer.
After restarting PowerShell, visit directories normally to build its database.
Check that the hook loaded with `(Get-Command prompt).Definition.Contains("__zoxide_hook")`
and inspect recorded paths with `zoxide query --list`.

## Fresh Machine (Linux)

1. Clone this repository.
2. Optionally generate and commit `config/projects/projects.tsv` on the old
   machine, then run `./bootstrap.sh` (installs packages with `sudo`, so it will
   prompt for a password).
3. Restart your terminal, or run `exec zsh`.
4. Run `./scripts/verify.sh`.

To additionally keep a GNOME laptop awake when its lid is closed, run
`./bootstrap.sh --ignore-lid-switch`. This behavior is opt-in.

Supports Debian/Ubuntu (`apt`), Fedora (`dnf`), and Arch (`pacman`/`yay`) — see "Linux Config Parity" below.

### How It Works

`bootstrap.sh` loads installer files from `installers/` (`common.sh`, `packages.sh`, `zsh.sh`, `git.sh`, `systemd-logind.sh`). Each installer registers a step with `register_step`, and `invoke_steps` runs them in order. Before any steps run, `bootstrap.sh` calls `detect_package_manager` (in `common.sh`) to pick `apt`, `dnf`, or `pacman` based on what's on `PATH`, and aborts if none of the three is found.

The `systemd_logind` step is disabled by default. Pass `--ignore-lid-switch` to
install `config/linux/systemd/logind.conf.d/lid.conf` at
`/etc/systemd/logind.conf.d/lid.conf`. A differing existing file is backed up
before replacement. The step restarts `systemd-logind` after a change, which
may interrupt the current desktop session. When GNOME power settings are
available, the step also sets both AC and battery idle actions to `nothing` for
the user running bootstrap. This prevents GNOME's independent idle timer from
suspending the laptop while leaving manual suspend available. Verification and
rollback commands are documented in the main README under
[Optional keep-awake behavior](../README.md#optional-keep-awake-behavior).

The `zsh` step installs `zsh` and [Oh My Zsh](https://ohmyz.sh) first if either is missing (using Oh My Zsh's official unattended installer with `--keep-zshrc`, so it never overwrites an existing `~/.zshrc`), sets `zsh` as your default shell if it isn't already, and then appends a marker-delimited block to `~/.zshrc`:

```bash
# >>> dotfiles bootstrap >>>
[ -f "/path/to/dotfiles/profile.zsh" ] && source "/path/to/dotfiles/profile.zsh"
# <<< dotfiles bootstrap <<<
```

Re-running the bootstrap replaces only the content between those markers, so Oh My Zsh and any other existing `~/.zshrc` content is left alone (a timestamped backup is taken before the first edit and before any content change).

`profile.zsh` loads Oh My Zsh if `~/.zshrc` has not already loaded it, then sources `.my_config.zsh` (the base zsh options, aliases, completion, and keybindings) and adds eza-based `ls`/`ll`/`la`/`lt` and fzf's default-command env vars when those tools are installed. A separate bootstrap step adds zoxide initialization to the startup file for the shell that launched it: `~/.bashrc`, `~/.zshrc`, or `~/.config/fish/config.fish`. Oh My Zsh supplies the Linux prompt.

### Linux Config Parity

`.my_config.zsh` is the single source of truth for base zsh behavior on Linux (history, completion, keybindings, core aliases), and Oh My Zsh remains the shell framework — the bootstrap never replaces its `~/.zshrc`, only appends to it. `installers/packages.sh` installs the CLI tools `.my_config.zsh` and `profile.zsh` expect, through whichever package manager `detect_package_manager` found:

- `eza`, `bat` (binary `batcat` on Debian/Ubuntu), `fd`/`fd-find` (binary `fdfind` on Debian/Ubuntu), `ripgrep`, `zoxide`, `fzf` — via `apt`, `dnf`, or `pacman`/`yay`, per the `name:apt:dnf:pacman` table in `installers/packages.sh`.
- `bottom` (`btm`) — via `pacman`/`yay` on Arch (it's in the official repos there); via the latest GitHub release `.deb` on `apt`; via the release tarball dropped into `~/.local/bin` on `dnf`.

On Arch-based systems, `yay` is bootstrapped automatically the first time a package needs installing (`ensure_yay` in `installers/common.sh` builds `yay-bin` from the AUR via `makepkg`) since it's never preinstalled.

Git config (`config/git/gitconfig.linux`) is available but, like the Windows side, only applied with `--force` since it overwrites `~/.gitconfig`.
