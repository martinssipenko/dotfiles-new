# Dotfiles Setup (macOS)

## Quick start on a new Mac

Prereqs: install git first. On a fresh macOS:
```bash
xcode-select --install
```

1) Clone into `~/.dotfiles`:
   ```bash
   git clone git@github.com:martinssipenko/dotfiles.git ~/.dotfiles
   ```
2) Run the setup script:
   ```bash
   ~/.dotfiles/setup.sh
   ```
   - Installs Homebrew if needed
   - Installs packages from `brew/Brewfile`
   - Symlinks configs via stow
   - Installs nvm (latest release) for Node version management

## Rerun after changes
If you edit `Brewfile` or configs, rerun:
```bash
~/.dotfiles/setup.sh
```

## Notes
- Repo is designed to be safe to re-run; it will relink configs idempotently.
- Extra `PATH` entries can be listed in `~/.config/bash/paths` (one path per line, `#` for comments).
- Terraform uses a shared provider cache at `~/.terraform.d/plugin-cache`. The `terraform` package links its configuration and its setup hook creates the cache directory; downloaded providers stay outside this repo.

## Remote Linux machines (via Rex)
To make a Linux machine that is connected to Rex as a host feel like the Mac
(aliases, functions, prompt, tab completion, readline, git aliases and colors):
```bash
~/.dotfiles/push-remote.sh StackForge   # Rex host label, see `rex hosts`
```
Rerun it after changing bash config. It copies `bash/` and the git config to
`~/.dotfiles` on the remote and runs `setup-linux.sh` there, which:
- appends a marked hook block to the end of the remote `~/.bashrc` (original saved
  as `~/.bashrc.pre-dotfiles`), so only interactive shells are affected
- links `~/.inputrc`
- copies only `alias.*` and `color.*` into the remote global git config (no
  identity, signing, or push settings)
- shows a machine label at the start of the prompt (`PROMPT_HOST`)

To undo on the remote: `cp ~/.bashrc.pre-dotfiles ~/.bashrc && rm ~/.inputrc`.

A machine built by a setup script can instead clone this repo into `~/.dotfiles`
and run `setup-linux.sh <label>` itself. The Foundry box does that for its
`martins` and shared accounts (stackradar/foundry `box/setup.sh`, `DOTFILES`),
following `main`, so a change here reaches it the next time its setup runs.
Nothing in this repo may hold a secret: it is public, and boxes pull it.
