#!/bin/bash
# Re-colour the oh-my-posh prompt to match the newly applied Omarchy theme.
#
# omarchy-hook runs every hook with `bash <file>` regardless of its shebang,
# so this wrapper stays bash and hands off to the real implementation.
exec python3 "$HOME/.config/ohmyposh/omarchy-palette.py" "$@"
