# Nebula (fixed pastel palette)

The same prompt as [`../Omarchy`](../Omarchy), with the pastel
[Catppuccin Mocha](https://catppuccin.com) palette hardcoded. One file, nothing
to generate - for macOS, or any machine without Omarchy.

## Install

**1. oh-my-posh and a Nerd Font**

```bash
# macOS
brew install jandedobbeleer/oh-my-posh/oh-my-posh
brew install --cask font-jetbrains-mono-nerd-font

# Linux
curl -s https://ohmyposh.dev/install.sh | bash -s
```

Then set your terminal font to **JetBrainsMono Nerd Font** (any Nerd Font works).

**2. The config**

```bash
mkdir -p ~/.config/ohmyposh
cp nebula.omp.json ~/.config/ohmyposh/
```

**3. Your shell**

```bash
# zsh (the macOS default) - add to ~/.zshrc
eval "$(oh-my-posh init zsh --config ~/.config/ohmyposh/nebula.omp.json)"

# bash - add to ~/.bashrc
eval "$(oh-my-posh init bash --config ~/.config/ohmyposh/nebula.omp.json)"

# fish - add to ~/.config/fish/config.fish
oh-my-posh init fish --config ~/.config/ohmyposh/nebula.omp.json | source
```

Open a new terminal.

## Notes

The OS badge follows whatever it runs on - it shows the Apple logo on macOS,
and the config carries mappings for the common Linux distributions.

The runtime pill on the right is a right-aligned `prompt` block rather than an
`rprompt` block. zsh and fish support true right prompts, but **bash silently
drops `rprompt` blocks**, so this form is used for portability - it renders
identically everywhere.

Execution time shows on every command, including `3ms` ones. For a quieter
prompt set `"threshold": 500` in the `executiontime` segment to only show
commands slower than half a second.

## Customising

Every colour is in the `palette` block at the top of the file:

```jsonc
"path":     "#89b4fa",   // the path block
"host":     "#cba6f7",   // the hostname block
"git-clean":"#a6e3a1",   // git: clean / dirty / ahead-behind / diverged
"rule":     "#6c7086",   // the ╭─ │ ╰─ frame
```

The `on-*` entries are the text colour drawn *on* the block of the same name -
if you change a block colour to something light, set its `on-*` to a dark colour
so the text stays readable.

Want the frame tighter? Delete the block whose only segment is `"template": "│"`
for a two-line `╭─ … ╰─❯` prompt with no gap.
