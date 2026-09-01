#!/usr/bin/env python3
"""Regenerate the oh-my-posh palette from the current Omarchy theme.

Installed as an Omarchy theme-set hook, so the prompt re-colours itself
whenever the desktop theme changes. Rewrites only the "palette" block of
the oh-my-posh config -- segments, layout and templates are left alone.

Run by hand at any time:  ~/.config/omarchy/hooks/theme-set.d/oh-my-posh-palette
Preview without writing:  ... --dry-run [--theme <name>]
"""

import argparse
import json
import os
import re
import sys
import tomllib

CONFIG = os.path.expanduser("~/.config/ohmyposh/nebula.omp.json")

THEME_DIRS = [
    os.path.expanduser("~/.config/omarchy/themes"),
    "/usr/share/omarchy/themes",
]
CURRENT_THEME = [
    os.path.expanduser("~/.local/state/omarchy/current/theme"),
    os.path.expanduser("~/.config/omarchy/current/theme"),
]


# --- colour maths -----------------------------------------------------------

def rgb(h):
    h = h.strip().lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hex_(t):
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(c))) for c in t)


def luminance(h):
    def chan(c):
        c /= 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (chan(c) for c in rgb(h))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    lo, hi = sorted((la, lb))
    return (hi + 0.05) / (lo + 0.05)


def best_on(bgs, candidates):
    """Pick the candidate that reads best across every one of these backgrounds."""
    return max(candidates, key=lambda c: min(contrast(c, bg) for bg in bgs))


def fit(fg, bg, target=3.0):
    """Nudge fg toward black or white until it clears `target` contrast on bg."""
    if contrast(fg, bg) >= target:
        return fg
    goal = (0, 0, 0) if luminance(bg) > 0.4 else (255, 255, 255)
    cur = rgb(fg)
    for step in range(1, 21):
        mixed = tuple(c + (g - c) * step / 20 for c, g in zip(cur, goal))
        if contrast(hex_(mixed), bg) >= target:
            return hex_(mixed)
    return hex_(goal)


# --- theme lookup -----------------------------------------------------------

def find_colors(theme=None):
    if theme:
        for d in THEME_DIRS:
            p = os.path.join(d, theme, "colors.toml")
            if os.path.isfile(p):
                return p
        sys.exit("no colors.toml for theme %r" % theme)
    for d in CURRENT_THEME:
        p = os.path.join(d, "colors.toml")
        if os.path.isfile(p):
            return p
    sys.exit("no current Omarchy theme found")


def build(colors):
    def c(*names, default="#808080"):
        """First key present wins -- orange and brown are missing from some themes."""
        for n in names:
            if colors.get(n):
                return colors[n]
        return default

    bg = c("background")
    # Neutral capsules: `selection` and `muted` are tinted in every theme, so
    # they stay visible against the terminal background in light and dark alike.
    # The floor keeps the capsule from vanishing on near-black themes.
    surface = fit(c("selection"), bg, 1.4)
    surface_hi = fit(c("muted"), bg, 1.7)

    # Text colours are chosen by contrast rather than by name: in a light theme
    # `bright_foreground` is dark, and a yellow git block needs dark text even
    # though a blue one needs light text.
    inks = [c("darker_background"), bg, c("foreground"), c("bright_foreground")]

    path = c("accent")
    host = c("magenta")
    git = {
        "git-clean": c("green"),
        "git-dirty": c("yellow"),
        "git-sync": c("bright_blue", "blue"),
        "git-diverged": c("bright_red", "red"),
    }

    p = {
        "surface": surface,
        "surface-hi": surface_hi,
        "text": best_on([surface], inks),
        "subtle": best_on([surface], inks),
        "muted": fit(c("dark_foreground"), surface, 2.2),
        "rule": fit(c("dark_foreground"), bg, 2.6),

        "os": fit(c("accent"), surface_hi, 3.0),
        "path": path,
        "on-path": best_on([path], inks),
        "host": host,
        "on-host": best_on([host], inks),

        "ok": fit(c("green"), bg, 3.0),
        "err": fit(c("red"), bg, 3.0),
    }
    # Each git state gets its own text colour: one colour cannot serve a pale
    # yellow "dirty" block and a saturated blue "ahead" block on a light theme.
    p.update(git)
    for state, colour in git.items():
        p["on-" + state] = best_on([colour], inks)

    # Language icons take the theme's own hues, keeping each language roughly
    # recognisable while never clashing with the active theme.
    for key, names in [
        ("py", ("yellow",)),
        ("node", ("green",)),
        ("go", ("cyan",)),
        ("rust", ("orange", "bright_red", "red")),
        ("java", ("brown", "orange", "red")),
        ("dotnet", ("magenta",)),
        ("ruby", ("red",)),
        ("php", ("blue",)),
        ("lua", ("bright_blue", "blue")),
    ]:
        p[key] = fit(c(*names), surface, 3.0)

    return p


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("slug", nargs="?", help="theme slug (passed by the hook; ignored)")
    ap.add_argument("--theme", help="build from this theme instead of the current one")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--config", default=CONFIG)
    args = ap.parse_args()

    with open(find_colors(args.theme), "rb") as fh:
        palette = build(tomllib.load(fh))

    if args.dry_run:
        print(json.dumps(palette, indent=2))
        return

    if not os.path.isfile(args.config):
        return  # prompt config was removed; nothing to do

    with open(args.config, encoding="utf-8") as fh:
        src = fh.read()

    body = "".join('\n    %s: %s,' % (json.dumps(k), json.dumps(v))
                   for k, v in palette.items()).rstrip(",")
    block = '"palette": {%s\n  }' % body

    new, n = re.subn(r'"palette":\s*\{[^{}]*\}', lambda _: block, src, count=1)
    if n != 1:
        sys.exit("could not locate the palette block in %s" % args.config)

    json.loads(new)  # never leave a broken config behind
    tmp = args.config + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(new)
    os.replace(tmp, args.config)


if __name__ == "__main__":
    main()
