# Nebula on Omarchy

The prompt, plus a hook that re-colours it from the active Omarchy theme.

```bash
./install.sh
```

Then open a new terminal (or `source ~/.bashrc`).

To remove everything it installed: `./install.sh --uninstall`

## What the installer does

1. Checks for `python3` 3.11+ (the generator needs `tomllib`), `oh-my-posh`,
   and a Nerd Font - installing the missing ones through `omarchy pkg`.
2. Copies `nebula.omp.json` and `omarchy-palette.py` to `~/.config/ohmyposh/`.
3. Installs `oh-my-posh-palette.sh` as an Omarchy `theme-set` hook.
4. Adds the `oh-my-posh init bash` line to `~/.bashrc`, replacing any existing
   one rather than stacking a second prompt on top.
5. Runs the generator once so the prompt matches your current theme immediately.

Re-running is safe. Existing files are backed up with a timestamp, and the
`.bashrc` line is replaced in place.

## How the theme following works

Every Omarchy theme ships a `colors.toml` with a semantic palette (`accent`,
`green`, `yellow`, `magenta`, `selection`, `muted`, ...). On a theme change
`omarchy-theme-set` swaps the current theme directory into place and then calls
`omarchy-hook theme-set`, which runs everything in
`~/.config/omarchy/hooks/theme-set.d/`. Our hook reads the new `colors.toml`
and rewrites **only** the `palette` block of `nebula.omp.json` - segments,
layout and templates are untouched.

oh-my-posh re-reads its config on every prompt and caches nothing, so terminals
you already have open pick up the new colours on their next prompt. No restart.

### Colours are chosen by contrast, not by name

Six stock themes are light (`catppuccin-latte`, `flexoki-light`, `lupine`,
`rose-pine`, `white`) and there `bright_foreground` is *dark* - so mapping
colours by name produces unreadable text. Instead every text colour is picked
by WCAG contrast against the specific block it sits on.

Git needs one colour per state for the same reason: a single text colour cannot
serve both a pale yellow "dirty" block and a saturated blue "ahead" block. Worst
case across all installed themes:

| | worst contrast |
|---|---|
| text on capsule | 4.67 |
| path / host / git / language icons | 3.14 / 3.02 / 2.96 / 3.00 |
| frame rule (decorative) | 2.60 |

Language icons take the theme's own hues rather than fixed brand colours -
Python maps to the theme's yellow, Go to its cyan, Rust to its orange. On a
monochrome theme they collapse toward grey, which is correct: the theme has no
cyan to give.

## Files

| | |
|---|---|
| `install.sh` | Installer / uninstaller |
| `nebula.omp.json` | The prompt. Ships with the pastel palette; the hook overwrites that block on first run |
| `omarchy-palette.py` | Reads `colors.toml`, writes the palette. The real implementation |
| `oh-my-posh-palette.sh` | The installed hook - a bash wrapper around the above |

### Why two files for one hook

`omarchy-hook` runs every hook with `bash <file>`, **ignoring the shebang**. A
Python hook is parsed as shell and fails - and because `omarchy-theme-set` calls
the runner with `>/dev/null`, you never see it. So the hook is bash and delegates
to the Python script. Anything you add to a `theme-set.d/` directory must be bash.

## Troubleshooting

Prompt did not change after a theme switch? Run the hook by hand - silence means
success:

```bash
omarchy-hook theme-set $(cat ~/.local/state/omarchy/current/theme.name)
```

Preview another theme's palette without switching to it:

```bash
python3 ~/.config/ohmyposh/omarchy-palette.py --theme tokyo-night --dry-run
```

A custom theme with no `colors.toml` leaves the prompt on the previous palette
rather than breaking. Add a `colors.toml` to make it work.

The `palette` block is machine-generated - hand edits survive until the next
theme change. To change the mapping permanently, edit `build()` in
`omarchy-palette.py`.
