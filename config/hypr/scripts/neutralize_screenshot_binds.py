#!/usr/bin/env python3
"""Remove upstream screenshot/record binds from hyprland/keybinds.lua.

OrbitOS owns these shortcuts in custom/keybinds.lua via
custom/scripts/screenshot.sh (per-shell native dispatch). The upstream
illogical-impulse file binds the same keys twice (quickshell global plus a
guarded grim/slurp fallback): under DMS the globals are dead and the guard
suppresses the fallback, under bare/noctalia both paths can fire. Removing
the upstream statements leaves exactly one bind per shortcut.

Idempotent: a marker comment is prepended after the first successful run.
Usage: neutralize_screenshot_binds.py <path-to-keybinds.lua>
"""
import sys

MARKER = "-- orbitos-screenshot-binds: utility binds owned by custom/keybinds.lua (screenshot.sh)"
TARGETS = {
    "SUPER + SHIFT + S", "SUPER + SHIFT + A", "SUPER + SHIFT + X",
    "SUPER + SHIFT + T", "SUPER + SHIFT + R", "SUPER + ALT + R",
    "SUPER + SHIFT + ALT + R", "CTRL + ALT + R", "Print", "CTRL + Print",
}


def remove_targets(text):
    out = []
    i = 0
    n = len(text)
    removed = 0
    while i < n:
        j = text.find("hl.bind(", i)
        if j == -1:
            out.append(text[i:])
            break
        k = j + len("hl.bind(")
        while k < n and text[k] in " \t":
            k += 1
        key = None
        if k < n and text[k] == '"':
            e = k + 1
            buf = []
            while e < n and text[e] != '"':
                if text[e] == "\\" and e + 1 < n:
                    buf.append(text[e + 1])
                    e += 2
                else:
                    buf.append(text[e])
                    e += 1
            key = "".join(buf)
        if key not in TARGETS:
            out.append(text[i:j + len("hl.bind(")])
            i = j + len("hl.bind(")
            continue
        out.append(text[i:j])
        depth = 0
        p = j + len("hl.bind")
        while p < n:
            c = text[p]
            if c == '"':
                p += 1
                while p < n and text[p] != '"':
                    if text[p] == "\\":
                        p += 1
                    p += 1
                p += 1
                continue
            if c == "[" and p + 1 < n and text[p + 1] == "[":
                e = text.find("]]", p + 2)
                p = n if e == -1 else e + 2
                continue
            if c == "(":
                depth += 1
            elif c == ")":
                depth -= 1
                if depth == 0:
                    p += 1
                    break
            p += 1
        if p < n and text[p] == "\n":
            p += 1
        removed += 1
        i = p
    return "".join(out), removed


def main():
    path = sys.argv[1]
    with open(path) as f:
        text = f.read()
    if MARKER in text:
        print("already neutralized: " + path)
        return 0
    new_text, removed = remove_targets(text)
    if removed == 0:
        print("no target binds found in " + path)
        return 0
    if not new_text.startswith("--"):
        new_text = MARKER + "\n" + new_text
    with open(path, "w") as f:
        f.write(new_text)
    print("removed " + str(removed) + " binds from " + path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
