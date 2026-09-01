#!/usr/bin/env bash
#
# Install the Nebula oh-my-posh prompt on Omarchy, wired to follow the
# desktop theme. Safe to re-run: existing files are backed up, and the
# .bashrc line is replaced rather than duplicated.
#
#   ./install.sh            install (or re-install)
#   ./install.sh --uninstall
#
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OMP_DIR="$HOME/.config/ohmyposh"
CONFIG="$OMP_DIR/nebula.omp.json"
GENERATOR="$OMP_DIR/omarchy-palette.py"
HOOK_DIR="$HOME/.config/omarchy/hooks/theme-set.d"
HOOK="$HOOK_DIR/oh-my-posh-palette.sh"
BASHRC="$HOME/.bashrc"
MARKER="# oh-my-posh: nebula prompt"
STAMP="$(date +%Y%m%d-%H%M%S)"

if [[ -t 1 ]]; then
  bold=$'\e[1m'; green=$'\e[32m'; yellow=$'\e[33m'; red=$'\e[31m'; off=$'\e[0m'
else
  bold=""; green=""; yellow=""; red=""; off=""
fi
say()  { printf '\n%s==>%s %s\n' "$bold" "$off" "$*"; }
ok()   { printf '    %s>%s %s\n' "$green" "$off" "$*"; }
warn() { printf '    %s!%s %s\n' "$yellow" "$off" "$*"; }
die()  { printf '\n%sxx%s %s\n\n' "$red" "$off" "$*" >&2; exit 1; }

backup() {  # backup $1 only when it exists and differs from what we are about to write
  local dst=$1 new=$2
  [[ -f $dst ]] || return 0
  cmp -s "$dst" "$new" && return 0
  cp -p "$dst" "$dst.bak.$STAMP"
  warn "backed up $(basename "$dst") -> $(basename "$dst").bak.$STAMP"
}

# --- uninstall --------------------------------------------------------------

if [[ ${1-} == --uninstall ]]; then
  say "Removing the Nebula prompt"
  rm -fv "$HOOK" "$GENERATOR" "$CONFIG" 2>/dev/null || true
  python3 - "$BASHRC" "$MARKER" <<'PY'
import sys
path, marker = sys.argv[1], sys.argv[2]
try:
    lines = open(path, encoding="utf-8").read().split("\n")
except FileNotFoundError:
    sys.exit(0)
keep, drop_next = [], False
for line in lines:
    if line.strip() == marker:
        drop_next = True
        continue
    if drop_next and "oh-my-posh init bash" in line:
        drop_next = False
        continue
    drop_next = False
    keep.append(line)
open(path, "w", encoding="utf-8").write("\n".join(keep))
PY
  ok "removed the .bashrc hook (backups left in place)"
  echo
  exit 0
fi

# --- preflight --------------------------------------------------------------

say "Checking prerequisites"

[[ $(uname -s) == Linux ]] || die "This installer targets Omarchy. On macOS use ../General/nebula.omp.json instead."

command -v python3 >/dev/null || die "python3 is required (the palette generator needs it)."
python3 -c 'import tomllib' 2>/dev/null \
  || die "python3 is older than 3.11; the generator needs tomllib to read theme colours."
ok "python3 $(python3 -c 'import sys;print("%d.%d"%sys.version_info[:2])') with tomllib"

if ! command -v oh-my-posh >/dev/null; then
  if command -v omarchy >/dev/null; then
    say "Installing oh-my-posh"
    omarchy pkg aur add oh-my-posh-bin || die "could not install oh-my-posh-bin from the AUR."
  else
    die "oh-my-posh is not installed. Install it, then re-run this script."
  fi
fi
ok "oh-my-posh $(oh-my-posh --version)"

# The prompt is built from Nerd Font glyphs; without one it renders as tofu.
# Process substitution rather than a pipe: `grep -q` exits on the first match,
# and under `set -o pipefail` the resulting SIGPIPE on fc-list would fail the
# whole pipeline and report a missing font on every machine that has one.
if ! command -v fc-list >/dev/null; then
  warn "fc-list not available - cannot verify a Nerd Font is installed"
elif grep -qi 'nerd font' <(fc-list : family); then
  ok "Nerd Font present"
elif command -v omarchy >/dev/null; then
  warn "no Nerd Font found - installing ttf-jetbrains-mono-nerd-basic"
  omarchy pkg add ttf-jetbrains-mono-nerd-basic || warn "install it manually, or icons will show as boxes"
else
  warn "no Nerd Font found. Install one (e.g. ttf-jetbrains-mono-nerd-basic) or icons will show as boxes."
fi

command -v omarchy >/dev/null || warn "omarchy not found - installing the prompt without theme following"

# --- prompt config and generator --------------------------------------------

say "Installing the prompt"

mkdir -p "$OMP_DIR"
backup "$CONFIG" "$SRC/nebula.omp.json"
install -m 644 "$SRC/nebula.omp.json" "$CONFIG"
ok "$CONFIG"

install -m 755 "$SRC/omarchy-palette.py" "$GENERATOR"
ok "$GENERATOR"

# --- theme-set hook ---------------------------------------------------------

if command -v omarchy >/dev/null; then
  say "Wiring the theme-set hook"
  # omarchy-hook runs every hook with `bash <file>`, ignoring the shebang, so
  # the installed hook must be a bash script - it delegates to the python one.
  if omarchy hook install theme-set "$SRC/oh-my-posh-palette.sh" >/dev/null 2>&1; then
    ok "installed via 'omarchy hook install'"
  else
    mkdir -p "$HOOK_DIR"
    install -m 755 "$SRC/oh-my-posh-palette.sh" "$HOOK"
    ok "copied to $HOOK"
  fi
fi

# --- shell wiring -----------------------------------------------------------

say "Wiring bash"

python3 - "$BASHRC" "$MARKER" "$CONFIG" <<'PY'
import os, sys
path, marker, config = sys.argv[1], sys.argv[2], sys.argv[3]
home = os.path.expanduser("~")
pretty = config.replace(home, "~", 1) if config.startswith(home) else config
init = 'eval "$(oh-my-posh init bash --config %s)"' % pretty

try:
    src = open(path, encoding="utf-8").read()
except FileNotFoundError:
    src = ""
lines = src.split("\n")

# Replace any existing oh-my-posh init line in place, so switching themes or
# re-running the installer never stacks up duplicate prompts.
for i, line in enumerate(lines):
    if "oh-my-posh init bash" in line and not line.lstrip().startswith("#"):
        if line == init and i and lines[i - 1].strip() == marker:
            print("    already wired")
            sys.exit(0)
        lines[i] = init
        if not (i and lines[i - 1].strip() == marker):
            lines.insert(i, marker)
        open(path, "w", encoding="utf-8").write("\n".join(lines))
        print("    replaced the existing oh-my-posh line")
        sys.exit(0)

if src and not src.endswith("\n"):
    src += "\n"
open(path, "w", encoding="utf-8").write(src + "\n%s\n%s\n" % (marker, init))
print("    appended to %s" % path.replace(home, "~", 1))
PY

# --- first paint ------------------------------------------------------------

if command -v omarchy >/dev/null; then
  say "Colouring the prompt from the current theme"
  if python3 "$GENERATOR"; then
    name_file="$HOME/.local/state/omarchy/current/theme.name"
    ok "matched to $( [[ -f $name_file ]] && cat "$name_file" || echo 'the current theme')"
  else
    warn "could not read the current theme; keeping the shipped pastel palette"
  fi
fi

say "Done"
cat <<EOF

    Open a new terminal, or run:  source ~/.bashrc

    The prompt re-colours itself on every theme change. To preview another
    theme without switching:

        python3 ~/.config/ohmyposh/omarchy-palette.py --theme tokyo-night --dry-run

    To check the hook after a theme switch (silence means success):

        omarchy-hook theme-set \$(cat ~/.local/state/omarchy/current/theme.name)

EOF
