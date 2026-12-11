#!/usr/bin/env bash
# Screenshot dispatcher for all OrbitOS shells. Bound once in custom/keybinds.lua;
# upstream hyprland/keybinds.lua utility binds are removed at activation time
# (see modules/desktop/app-configs.nix) so exactly one bind owns each shortcut.
#
# Per-shell native capture, best effort first, grim/slurp fallback:
#   end4-pC / illogical-impulse / ii-vynx : quickshell IPC (region screenshot/search/ocr/qr/record,
#                                           screenTranslator translate). ii-vynx IPC has no qr.
#   caelestia / midnight                  : quickshell IPC picker (openClip/openSearch). The
#                                           midnight package ships no `caelestia` CLI, so its
#                                           picker clipboard path is broken upstream; grim
#                                           fallback covers it.
#   dms                                   : `dms screenshot` CLI (region/full/window/scroll,
#                                           --stdout for annotate/ocr/lens/qr pipelines)
#   noctalia / none / unknown             : grim + slurp
#
# Modes: copy | annotate | lens | ocr | qr | translate | window | scroll |
#        record | record-sound | record-full | full-copy | full-save
# Region copy semantics follow each shell natively (ii: clipboard only,
# dms: save + clipboard, grim fallback: clipboard only).

set -u

MODE="${1:-copy}"
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/orbitos/active_shell"
SAVE_DIR="$(xdg-user-dir PICTURES 2>/dev/null)/Screenshots"
[ -n "$SAVE_DIR" ] || SAVE_DIR="$HOME/Pictures/Screenshots"
TMPDIR_SHOT="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_SHOT"' EXIT
SHOT="$TMPDIR_SHOT/shot.png"

notify() { notify-send -a "Screenshot" "$1" "${2:-}"; }
die_cancelled() { exit 0; }

detect_shell() {
    local s=""
    [ -f "$STATE_FILE" ] && s="$(tr -d '[:space:]' < "$STATE_FILE")"
    case "$s" in
        end4-pC|illogical-impulse) echo "ii:end4-pC"; return ;;
        ii-vynx)                   echo "ii:ii-vynx"; return ;;
        caelestia|midnight)        echo "caelestia"; return ;;
        dms)                       echo "dms"; return ;;
        noctalia)                  echo "noctalia"; return ;;
        none)                      echo "none"; return ;;
    esac
    # State file empty or stale: fall back to what is actually running.
    if pgrep -f "dms run" >/dev/null 2>&1; then echo "dms"; return; fi
    if pgrep -x caelestia-shell >/dev/null 2>&1; then echo "caelestia"; return; fi
    if pgrep -x quickshell >/dev/null 2>&1; then
        if pgrep -a -x quickshell 2>/dev/null | grep -q "ii-vynx"; then echo "ii:ii-vynx"; return; fi
        echo "ii:end4-pC"; return
    fi
    if pgrep -x noctalia >/dev/null 2>&1; then echo "noctalia"; return; fi
    echo "none"
}

SHELL_KIND="$(detect_shell)"

# Capture the interactive region as a PNG file. Returns nonzero on cancel.
capture_region() {
    case "$SHELL_KIND" in
        dms)
            dms screenshot region --stdout --no-file --no-clipboard --no-notify > "$SHOT" 2>/dev/null \
                && [ -s "$SHOT" ]
            ;;
        *)
            pidof slurp >/dev/null 2>&1 && return 1
            local geo
            geo="$(slurp 2>/dev/null)" || return 1
            [ -n "$geo" ] || return 1
            grim -g "$geo" "$SHOT" 2>/dev/null
            ;;
    esac
}

copy_png_to_clipboard() {
    wl-copy --type image/png < "$1"
}

save_png() {
    mkdir -p "$SAVE_DIR"
    local dst="$SAVE_DIR/Screenshot_$(date '+%Y-%m-%d_%H.%M.%S').png"
    cp "$1" "$dst"
    echo "$dst"
}

ocr_png() {
    local langs
    langs="$(tesseract --list-langs 2>/dev/null | awk 'NR>1{print $1}' | paste -sd+)"
    tesseract "$1" stdout -l "$langs" 2>/dev/null
}

lens_png() {
    local url
    url="$(curl -sF "files[]=@$1" https://uguu.se/upload | jq -r '.files[0].url // empty')"
    [ -n "$url" ] || { notify "Lens failed" "Upload to uguu.se returned no URL"; exit 1; }
    xdg-open "https://lens.google.com/uploadbyurl?url=${url}"
}

qr_png() {
    if ! command -v ZXingReader >/dev/null 2>&1; then
        notify "QR scan unavailable" "Install the zxing-cpp package (pkgs.zxing-cpp)"
        exit 1
    fi
    local text
    text="$(ZXingReader -single -bytes "$1" 2>/dev/null)"
    if [ -n "$text" ]; then
        printf '%s' "$text" | wl-copy
        notify "QR code copied" "$text"
    else
        notify "No QR code found" "Try a larger or sharper selection"
    fi
}

# Try the ii-family shell IPC handler. Args: config, function...
# Returns 0 if the call went through, 1 if the shell/config is not there.
ii_ipc() {
    local cfg="$1"; shift
    command -v qs >/dev/null 2>&1 || return 1
    timeout 5 qs -c "$cfg" ipc call "$@" >/dev/null 2>&1
}

grim_region_or_exit() {
    capture_region || die_cancelled
}

case "$MODE" in
copy)
    case "$SHELL_KIND" in
        ii:*)
            cfg="${SHELL_KIND#ii:}"
            ii_ipc "$cfg" region screenshot && exit 0
            grim_region_or_exit
            copy_png_to_clipboard "$SHOT" && notify "Screenshot copied" "Copied to clipboard"
            ;;
        caelestia)
            timeout 5 qs ipc call --newest picker openClip >/dev/null 2>&1 && exit 0
            grim_region_or_exit
            copy_png_to_clipboard "$SHOT" && notify "Screenshot copied" "Copied to clipboard"
            ;;
        dms)
            exec dms screenshot region
            ;;
        *)
            grim_region_or_exit
            copy_png_to_clipboard "$SHOT" && notify "Screenshot copied" "Copied to clipboard"
            ;;
    esac
    ;;
annotate)
    grim_region_or_exit
    swappy -f "$SHOT"
    ;;
lens)
    case "$SHELL_KIND" in
        ii:*)
            cfg="${SHELL_KIND#ii:}"
            ii_ipc "$cfg" region search && exit 0
            ;;
        caelestia)
            timeout 5 qs ipc call --newest picker openSearch >/dev/null 2>&1 && exit 0
            ;;
    esac
    grim_region_or_exit
    lens_png "$SHOT"
    ;;
ocr)
    case "$SHELL_KIND" in
        ii:*)
            cfg="${SHELL_KIND#ii:}"
            ii_ipc "$cfg" region ocr && exit 0
            ;;
    esac
    grim_region_or_exit
    text="$(ocr_png "$SHOT")"
    [ -n "$text" ] || { notify "OCR found no text" "Try a larger selection"; exit 1; }
    printf '%s' "$text" | wl-copy
    notify "Text copied" "OCR: $(printf '%s' "$text" | wc -c | tr -d ' ') chars recognised"
    ;;
qr)
    case "$SHELL_KIND" in
        ii:*)
            cfg="${SHELL_KIND#ii:}"
            ii_ipc "$cfg" region qr && exit 0
            ;;
    esac
    grim_region_or_exit
    qr_png "$SHOT"
    ;;
translate)
    case "$SHELL_KIND" in
        ii:*)
            cfg="${SHELL_KIND#ii:}"
            ii_ipc "$cfg" screenTranslator translate && exit 0
            ;;
    esac
    # No native screen translator outside the ii family: OCR to clipboard.
    grim_region_or_exit
    text="$(ocr_png "$SHOT")"
    [ -n "$text" ] || { notify "OCR found no text" "Try a larger selection"; exit 1; }
    printf '%s' "$text" | wl-copy
    notify "Text copied" "No native translator in this shell, OCR copied instead"
    ;;
window)
    case "$SHELL_KIND" in
        dms)
            exec dms screenshot window
            ;;
    esac
    pidof slurp >/dev/null 2>&1 && exit 0
    geo="$(hyprctl activewindow -j 2>/dev/null | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')"
    [ -n "$geo" ] && [ "$geo" != "null" ] || exit 0
    grim -g "$geo" "$SHOT" 2>/dev/null || die_cancelled
    copy_png_to_clipboard "$SHOT" && notify "Screenshot copied" "Active window copied to clipboard"
    ;;
scroll)
    if [ "$SHELL_KIND" = "dms" ]; then
        exec dms screenshot scroll
    fi
    notify "Scroll capture unavailable" "Scrolling capture is DMS-only (dms screenshot scroll)"
    ;;
record|record-sound)
    case "$SHELL_KIND" in
        ii:*)
            cfg="${SHELL_KIND#ii:}"
            fn="record"; [ "$MODE" = "record-sound" ] && fn="recordWithSound"
            ii_ipc "$cfg" region "$fn" && exit 0
            ;;
    esac
    # Fallback toggle recorder (wf-recorder). Second press stops.
    if pidof wf-recorder >/dev/null 2>&1; then
        pkill -INT wf-recorder
        notify "Recording stopped" "Saved to ~/Videos"
        exit 0
    fi
    pidof slurp >/dev/null 2>&1 && exit 0
    geo="$(slurp 2>/dev/null)" || exit 0
    [ -n "$geo" ] || exit 0
    mkdir -p "$HOME/Videos"
    rec_file="$HOME/Videos/screen-recording_$(date '+%Y-%m-%d_%H.%M.%S').mp4"
    audio_args=(); [ "$MODE" = "record-sound" ] && audio_args=(-a)
    wf-recorder "${audio_args[@]}" -g "$geo" -f "$rec_file" >/dev/null 2>&1 &
    notify "Recording started" "Press the record key again to stop"
    ;;
record-full)
    case "$SHELL_KIND" in
        ii:*)
            cfg="${SHELL_KIND#ii:}"
            rec_script="$HOME/.config/quickshell/$cfg/scripts/videos/record.sh"
            [ -x "$rec_script" ] && { "$rec_script" --fullscreen >/dev/null 2>&1 & exit 0; }
            ;;
    esac
    if pidof wf-recorder >/dev/null 2>&1; then
        pkill -INT wf-recorder
        notify "Recording stopped" "Recording saved to ~/Videos"
        exit 0
    fi
    mkdir -p "$HOME/Videos"
    rec_file="$HOME/Videos/screen-recording_$(date '+%Y-%m-%d_%H.%M.%S').mp4"
    wf-recorder -f "$rec_file" >/dev/null 2>&1 &
    notify "Recording started" "Press Ctrl+Alt+R again to stop"
    ;;
full-copy)
    case "$SHELL_KIND" in
        dms)
            exec dms screenshot full --no-file
            ;;
    esac
    mon="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.monitor')"
    grim -o "$mon" - 2>/dev/null | wl-copy --type image/png \
        && notify "Screenshot copied" "Fullscreen copied to clipboard"
    ;;
full-save)
    case "$SHELL_KIND" in
        dms)
            exec dms screenshot full
            ;;
    esac
    mkdir -p "$SAVE_DIR"
    dst="$SAVE_DIR/Screenshot_$(date '+%Y-%m-%d_%H.%M.%S').png"
    mon="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.monitor')"
    grim -o "$mon" "$dst" 2>/dev/null || exit 1
    wl-copy --type image/png < "$dst"
    notify "Screenshot saved" "Saved to $dst (also copied)"
    ;;
*)
    echo "Usage: screenshot.sh {copy|annotate|lens|ocr|qr|translate|window|scroll|record|record-sound|record-full|full-copy|full-save}" >&2
    exit 2
    ;;
esac
