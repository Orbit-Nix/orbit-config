-- OrbitOS custom keybinds. Loaded last by hyprland.lua, so these own their
-- combos outright. Upstream hyprland/keybinds.lua binds for the same utility
-- keys are removed at activation time (modules/desktop/app-configs.nix), so
-- there is exactly one bind per shortcut and screenshot.sh dispatches to
-- each shell's native capture (ii IPC, dms CLI, caelestia IPC, grim fallback).

local shot = "$HOME/.config/hypr/custom/scripts/screenshot.sh"

hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), { description = "Edit user keybinds" })

-- Screenshot utilities (see custom/scripts/screenshot.sh for the dispatch table)
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd(shot .. " copy"), { description = "Utilities: Screen snip (region to clipboard)" })
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd(shot .. " lens"), { description = "Utilities: Google Lens (region)" })
hl.bind("SUPER + SHIFT + X", hl.dsp.exec_cmd(shot .. " ocr"), { description = "Utilities: OCR region to clipboard" })
hl.bind("SUPER + SHIFT + E", hl.dsp.exec_cmd(shot .. " annotate"), { description = "Utilities: Annotate region (swappy)" })
hl.bind("SUPER + SHIFT + Q", hl.dsp.exec_cmd(shot .. " qr"), { description = "Utilities: Scan QR code in region" })
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(shot .. " translate"), { description = "Utilities: Translate screen content" })
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd(shot .. " window"), { description = "Utilities: Screenshot active window" })
hl.bind("SUPER + SHIFT + K", hl.dsp.exec_cmd(shot .. " scroll"), { description = "Utilities: Scrolling capture (DMS only)" })
hl.bind("Print", hl.dsp.exec_cmd(shot .. " full-copy"), { locked = true, description = "Utilities: Fullscreen screenshot to clipboard" })
hl.bind("CTRL + Print", hl.dsp.exec_cmd(shot .. " full-save"), { locked = true, description = "Utilities: Fullscreen screenshot to file and clipboard" })

-- Recording utilities
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd(shot .. " record"), { locked = true, description = "Utilities: Record region (no sound)" })
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.exec_cmd(shot .. " record-sound"), { locked = true, description = "Utilities: Record region (with sound)" })
hl.bind("CTRL + ALT + R", hl.dsp.exec_cmd(shot .. " record-full"), { locked = true, description = "Utilities: Record fullscreen" })
