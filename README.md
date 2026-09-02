# Nebula

An [oh-my-posh](https://ohmyposh.dev) prompt: a three-line frame with an OS
badge, path, rich git status, language versions and hostname on the header row,
the last command's runtime right-aligned, and the cursor on its own line.

```
╭─   ~/Work/api   main ≡   ~2 │  +1    3.14.7 │ .venv    Ettiene-Laptop         1.3s
│
╰─❯
```

The header reads left to right: OS badge, current path, git branch with
ahead/behind and working/staged counts, whichever language toolchains the
directory actually uses, and the hostname (with an SSH marker when remote).
The `❯` turns red when the last command exited non-zero.

## Two flavours

| | |
|---|---|
| [`Omarchy/`](Omarchy) | Installs the prompt on [Omarchy](https://omarchy.org) and wires it to **follow the desktop theme** - switch themes and the prompt re-colours itself on the next prompt, in every open terminal. |
| [`General/`](General) | The same prompt with a fixed pastel (Catppuccin Mocha) palette, for macOS or any other machine. One file, no dependencies beyond oh-my-posh. |

Both need [oh-my-posh](https://ohmyposh.dev) and a
[Nerd Font](https://www.nerdfonts.com) - the prompt is built from Nerd Font
glyphs and renders as empty boxes without one.
