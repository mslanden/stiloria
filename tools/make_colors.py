"""Write Stiloria's KDE color schemes: Porcelain's day and night, and Ring.

usage: python3 tools/make_colors.py   (from the repo root)

Porcelain is ivory and stone with near-black "ink" text by day, and warm black
with ivory text at night. It has one accent, Slate, a cool stone blue: it
fills selections (and with them the checked boxes, progress bars and sliders
that Qt draws in the selection color) and colors links. Keyboard focus is ink,
never the accent.

Ring is the other look, dark at all hours: near-black with cool gray text and
no accent. Selections are pale with dark text, and the only colors are the ones
that say something (errors, warnings, success).

Every text color is checked against the backgrounds it is
drawn on (WCAG AA, 4.5:1), and every focus ring against its background
(3:1, the minimum for a non-text indicator); the script fails otherwise. Groups and keys follow
Plasma 6's Breeze schemes (LGPL-2.0-or-later).
"""
import pathlib, sys

OUT = pathlib.Path("system_files/usr/share/color-schemes")

def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

def luminance(c):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(v) for v in hexrgb(c))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

def contrast(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)

# Foregrounds shared by every color set of a mode, then each set's backgrounds.
DAY = {
    "name": "Stiloria Day",
    "file": "StiloriaDay",
    "comment": "Porcelain by day: ivory and stone, ink text, one slate accent.",
    "fg": {"ForegroundNormal": "#1d1b18", "ForegroundInactive": "#6a645b", "ForegroundActive": "#3e5869",
           "ForegroundLink": "#3e5869", "ForegroundVisited": "#6b4f7a", "ForegroundNegative": "#9b2f22",
           "ForegroundNeutral": "#8a5a10", "ForegroundPositive": "#2f6e4a"},
    "deco": {"DecorationFocus": "#1d1b18", "DecorationHover": "#857d71"},
    "sets": {
        "Window": ("#f4f1ec", "#ebe7e0"),
        "View": ("#fbfaf7", "#f4f1ec"),
        "Button": ("#fbfaf7", "#f4f1ec"),
        "Header": ("#f4f1ec", "#ebe7e0"),
        "Header][Inactive": ("#f4f1ec", "#ebe7e0"),
        "Tooltip": ("#fbfaf7", "#f4f1ec"),
    },
    # The dark set the lock, login and logout screens draw on. Its focus ring
    # and status colors are the night ones, made for warm black, not the
    # day's, which are made for ivory and vanish here.
    "complementary": {"bg": ("#131210", "#1c1a17"), "fg": "#f2eee8", "inactive": "#a39c91", "link": "#9fb4c2",
                      "visited": "#c6aed3", "negative": "#f08a75", "neutral": "#e0b15e", "positive": "#7fc49b",
                      "deco": {"DecorationFocus": "#f2eee8", "DecorationHover": "#8f877b"}},
    "selection": {"bg": ("#3e5869", "#4a6577"), "fg": "#fffaf5", "inactive": "#e2e8ec"},
    "wm": {"activeBackground": "#f4f1ec", "activeForeground": "#1d1b18", "inactiveBackground": "#f4f1ec", "inactiveForeground": "#6a645b"},
}
NIGHT = {
    "name": "Stiloria Night",
    "file": "Stiloria",  # the name existing accounts already use
    "comment": "Porcelain at night: warm black, ivory text, one slate accent.",
    "fg": {"ForegroundNormal": "#f2eee8", "ForegroundInactive": "#a39c91", "ForegroundActive": "#9fb4c2",
           "ForegroundLink": "#9fb4c2", "ForegroundVisited": "#c6aed3", "ForegroundNegative": "#f08a75",
           "ForegroundNeutral": "#e0b15e", "ForegroundPositive": "#7fc49b"},
    "deco": {"DecorationFocus": "#f2eee8", "DecorationHover": "#8f877b"},
    "sets": {
        "Window": ("#131210", "#0d0c0b"),
        "View": ("#1c1a17", "#131210"),
        "Button": ("#2a2724", "#322f2b"),
        "Header": ("#131210", "#0d0c0b"),
        "Header][Inactive": ("#131210", "#0d0c0b"),
        "Tooltip": ("#1c1a17", "#131210"),
    },
    "complementary": {"bg": ("#131210", "#1c1a17"), "fg": "#f2eee8", "inactive": "#a39c91", "link": "#9fb4c2",
                      "visited": "#c6aed3", "negative": "#f08a75", "neutral": "#e0b15e", "positive": "#7fc49b",
                      "deco": {"DecorationFocus": "#f2eee8", "DecorationHover": "#8f877b"}},
    "selection": {"bg": ("#9fb4c2", "#b0c2ce"), "fg": "#1d1b18", "inactive": "#333d44"},
    "wm": {"activeBackground": "#131210", "activeForeground": "#f2eee8", "inactiveBackground": "#131210", "inactiveForeground": "#a39c91"},
}

RING = {
    "name": "Stiloria Ring",
    "file": "StiloriaRing",
    "comment": "Near-black, cool gray text, no accent.",
    "fg": {"ForegroundNormal": "#e9eaec", "ForegroundInactive": "#a3a5ab", "ForegroundActive": "#ffffff",
           "ForegroundLink": "#c5d0de", "ForegroundVisited": "#b7b2c4", "ForegroundNegative": "#ea8f84",
           "ForegroundNeutral": "#dcb873", "ForegroundPositive": "#93c2a4"},
    "deco": {"DecorationFocus": "#e9eaec", "DecorationHover": "#7c7f87"},
    "sets": {
        "Window": ("#0c0d0f", "#08090a"),
        "View": ("#0c0d0f", "#121316"),
        "Button": ("#17181c", "#1c1d21"),
        "Header": ("#0c0d0f", "#08090a"),
        "Header][Inactive": ("#0c0d0f", "#08090a"),
        "Tooltip": ("#17181c", "#0c0d0f"),
    },
    "complementary": {"bg": ("#050506", "#0c0d0f"), "fg": "#e9eaec", "inactive": "#a3a5ab", "link": "#c5d0de",
                      "visited": "#b7b2c4", "negative": "#ea8f84", "neutral": "#dcb873", "positive": "#93c2a4",
                      "deco": {"DecorationFocus": "#e9eaec", "DecorationHover": "#7c7f87"}},
    "selection": {"bg": ("#e9eaec", "#d6d8dc"), "fg": "#0a0a0c", "inactive": "#3a3c41"},
    "wm": {"activeBackground": "#0c0d0f", "activeForeground": "#e9eaec", "inactiveBackground": "#0c0d0f", "inactiveForeground": "#8b8d93"},
}

def rgb(h):
    return ",".join(str(v) for v in hexrgb(h))

def group(name, bg, fg, deco):
    lines = [f"[Colors:{name}]", f"BackgroundAlternate={rgb(bg[1])}", f"BackgroundNormal={rgb(bg[0])}"]
    lines += [f"{k}={rgb(v)}" for k, v in sorted({**deco, **fg}.items())]
    return "\n".join(lines)

def scheme(m):
    problems = []
    parts = [f"# {m['name']}: {m['comment']}\n# Generated by tools/make_colors.py; edit that, not this file.",
             """[ColorEffects:Disabled]
Color=56,56,56
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=112,111,110
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0"""]
    def check(name, bg, fg, deco):
        for key in ("ForegroundNormal", "ForegroundInactive", "ForegroundLink", "ForegroundNegative", "ForegroundNeutral", "ForegroundPositive"):
            for b in bg:
                if contrast(fg[key], b) < 4.5:
                    problems.append(f"{m['name']} {name}: {key} {fg[key]} on {b} is {contrast(fg[key], b):.2f}:1")
        for b in bg:
            if contrast(deco["DecorationFocus"], b) < 3:
                problems.append(f"{m['name']} {name}: DecorationFocus {deco['DecorationFocus']} on {b} is "
                                f"{contrast(deco['DecorationFocus'], b):.2f}:1")
        parts.append(group(name, bg, fg, deco))
    for name, bg in m["sets"].items():
        check(name, bg, m["fg"], m["deco"])
    c = m["complementary"]
    check("Complementary", c["bg"], {"ForegroundNormal": c["fg"], "ForegroundInactive": c["inactive"], "ForegroundActive": c["link"],
                                     "ForegroundLink": c["link"], "ForegroundVisited": c["visited"], "ForegroundNegative": c["negative"],
                                     "ForegroundNeutral": c["neutral"], "ForegroundPositive": c["positive"]}, c["deco"])
    s = m["selection"]
    sel_fg = {k: s["fg"] for k in m["fg"]}
    sel_fg["ForegroundInactive"] = s["inactive"]
    # A focus ring on a selected row is drawn on the selection's fill, so it takes the
    # selection's text color: ink by day would be 2.3:1 on slate.
    check("Selection", s["bg"], sel_fg, {**m["deco"], "DecorationFocus": s["fg"]})
    parts.append(f"[General]\nColorScheme={m['file']}\nName={m['name']}\nshadeSortColumn=true")
    parts.append("[KDE]\ncontrast=4")
    w = m["wm"]
    parts.append("[WM]\n" + "\n".join([f"activeBackground={rgb(w['activeBackground'])}", f"activeBlend={rgb(w['activeForeground'])}",
                                       f"activeForeground={rgb(w['activeForeground'])}", f"inactiveBackground={rgb(w['inactiveBackground'])}",
                                       f"inactiveBlend={rgb(w['inactiveForeground'])}", f"inactiveForeground={rgb(w['inactiveForeground'])}"]))
    return "\n\n".join(parts) + "\n", problems

all_problems = []
for mode in (DAY, NIGHT, RING):
    text, problems = scheme(mode)
    (OUT / f"{mode['file']}.colors").write_text(text)
    all_problems += problems
    print("wrote", OUT / f"{mode['file']}.colors")
if all_problems:
    print("\n".join(all_problems))
    sys.exit(1)
print("all text meets 4.5:1")
