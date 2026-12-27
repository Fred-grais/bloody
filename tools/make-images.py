#!/usr/bin/env python3
"""Draw the README's pictures into docs/assets. Run it again after changing a scene.

The scenes show what the console really prints: check them against a session before changing them.
The font is JetBrains Mono, ASCII only (docs/assets/font, OFL). SVGs carry it, because GitHub doesn't
let a picture load anything. social-preview.png is cover.svg on a 1280x640 page, photographed by a browser.
"""
import base64, os

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "assets"))

RED, INK, PALE, DIM, SOFT, AMBER = "#ed2344", "#12090c", "#ffeef0", "#a98a90", "#ff8f9b", "#f0c27b"
# "bloody" in JetBrains Mono ExtraBold at 100 px, as shapes: 360 wide, standing on y = 0.
WORD = "M36.2 1Q30.7 1 26.8-1.9Q22.9-4.7 21.1-9.9L21.1 0L6.6 0L6.6-73L21.6-73L21.6-58L21.2-45.4Q23-50.5 26.9-53.2Q30.7-56 36.2-56Q44.2-56 49.1-50.2Q54-44.3 54-34.5L54-20.5Q54-10.7 49.1-4.9Q44.2 1 36.2 1M30.4-12Q34.5-12 36.8-14.4Q39-16.7 39-21L39-34Q39-38.4 36.8-40.7Q34.5-43 30.4-43Q26.1-43 23.9-40.6Q21.6-38.1 21.6-33.5L21.6-21.5Q21.6-16.9 23.9-14.5Q26.1-12 30.4-12M116.5 0L99.5 0Q93.7 0 89.3-2.5Q84.9-4.9 82.5-9.3Q80-13.7 80-19.5L80-59.5L62.5-59.5L62.5-73L95-73L95-20Q95-17.1 96.7-15.3Q98.3-13.5 101-13.5L116.5-13.5L116.5 0M150 1Q142.7 1 137.3-1.7Q131.9-4.5 128.9-9.5Q126-14.4 126-21L126-34Q126-40.6 128.9-45.6Q131.9-50.5 137.3-53.2Q142.7-56 150-56Q157.4-56 162.8-53.2Q168.1-50.5 171.1-45.6Q174-40.6 174-34L174-21Q174-14.4 171.1-9.5Q168.1-4.5 162.8-1.7Q157.4 1 150 1M150-12Q154.4-12 156.7-14.4Q159-16.7 159-21L159-34Q159-38.4 156.7-40.7Q154.4-43 150-43Q145.7-43 143.3-40.7Q141-38.4 141-34L141-21Q141-16.7 143.3-14.4Q145.7-12 150-12M210 1Q202.7 1 197.3-1.7Q191.9-4.5 188.9-9.5Q186-14.4 186-21L186-34Q186-40.6 188.9-45.6Q191.9-50.5 197.3-53.2Q202.7-56 210-56Q217.4-56 222.8-53.2Q228.1-50.5 231.1-45.6Q234-40.6 234-34L234-21Q234-14.4 231.1-9.5Q228.1-4.5 222.8-1.7Q217.4 1 210 1M210-12Q214.4-12 216.7-14.4Q219-16.7 219-21L219-34Q219-38.4 216.7-40.7Q214.4-43 210-43Q205.7-43 203.3-40.7Q201-38.4 201-34L201-21Q201-16.7 203.3-14.4Q205.7-12 210-12M263.8 1Q255.9 1 250.9-4.9Q246-10.7 246-20.5L246-34.5Q246-44.3 250.9-50.2Q255.9-56 263.8-56Q269.3-56 273.1-53.2Q277-50.5 278.8-45.4L278.4-58L278.4-73L293.4-73L293.4 0L278.9 0L278.9-9.9Q277.1-4.7 273.2-1.9Q269.3 1 263.8 1M269.6-12Q273.9-12 276.1-14.5Q278.4-16.9 278.4-21.5L278.4-33.5Q278.4-38.1 276.1-40.6Q273.9-43 269.6-43Q265.5-43 263.3-40.7Q261-38.4 261-34L261-21Q261-16.7 263.3-14.4Q265.5-12 269.6-12M331.3 18L315.6 18L323.1-2.7L302.4-55L318-55L326.9-31Q327.9-28.3 328.9-24.8Q330-21.3 330.4-18.2Q330.8-21.3 331.7-24.8Q332.6-28.3 333.6-31L341.9-55L357.6-55"
# A drop, 80 wide and 120 high, from (0, 0).
DROP = "M40 0C40 0 80 50 80 79A40 41 0 0 1 0 79C0 50 40 0 40 0Z"

with open("font/JetBrainsMono-Regular-ascii.woff2", "rb") as f:
    FONT = "@font-face{font-family:m;src:url(data:font/woff2;base64," + base64.b64encode(f.read()).decode() + ")}"
FONT += "text{font-family:m,ui-monospace,Menlo,Consolas,monospace;white-space:pre;font-variant-ligatures:none}"

def escape(s):
    # Debian's python3-minimal has no `html`.
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")

def svg(name, width, height, title, style, body):
    with open(name, "w") as f:
        f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img">'
                f"<title>{escape(title)}</title>" + (f"<style>{style}</style>" if style else "") + f"{body}</svg>\n")

def text(x, y, size, fill, s, more=""):
    return f'<text x="{x}" y="{y}" font-size="{size}" fill="{fill}"{more}>{escape(s)}</text>'

def cover():
    drops = "".join(f'<path d="{DROP}" transform="translate({x} {y}) scale({s})" opacity="{o}"/>' for x, y, s, o in [
        (70, 46, .5, .10), (196, 268, .85, .07), (338, 40, .28, .13), (34, 262, .3, .12), (1130, 38, .8, .08),
        (1010, 292, .42, .11), (1190, 226, .5, .10), (926, 34, .3, .12)])
    body = f"""<defs><linearGradient id="b" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#2a0c14"/><stop offset="1" stop-color="#0d0608"/></linearGradient>
<radialGradient id="g"><stop stop-color="{RED}" stop-opacity=".38"/><stop offset="1" stop-color="{RED}" stop-opacity="0"/></radialGradient>
<linearGradient id="d" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#ff5a70"/><stop offset="1" stop-color="#d0142f"/></linearGradient>
<clipPath id="c"><rect width="1280" height="400" rx="28"/></clipPath></defs>
<g clip-path="url(#c)"><rect width="1280" height="400" fill="url(#b)"/><ellipse cx="905" cy="170" rx="330" ry="240" fill="url(#g)"/><g fill="{RED}">{drops}</g></g>
<path d="M340 126l52 42l-52 42" fill="none" stroke="{RED}" stroke-width="20" stroke-linecap="round" stroke-linejoin="round"/>
<path d="{WORD}" transform="translate(424 216) scale(1.17)" fill="{PALE}"/>
<path d="{DROP}" transform="translate(866 108) scale(.92)" fill="url(#d)"/>
<path d="M884 181a19 19 0 0 0 13 19" fill="none" stroke="#fff" stroke-opacity=".55" stroke-width="6" stroke-linecap="round"/>
{text(640, 306, 30, PALE, "An interactive console for Blood projects", ' text-anchor="middle"')}
{text(640, 348, 20, DIM, "Type a line. It runs with your whole application in reach.", ' text-anchor="middle"')}"""
    svg("cover.svg", 1280, 400, "bloody: an interactive console for Blood projects", FONT, body)

def logo():
    svg("logo.svg", 128, 128, "bloody", "", f"""<rect width="128" height="128" rx="28" fill="{INK}"/>
<path d="M26 43l25 21l-25 21" fill="none" stroke="{PALE}" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>
<path d="{DROP}" transform="translate(67 35) scale(.47)" fill="{RED}"/>""")

def window(width, height, title):
    dots = "".join(f'<circle cx="{26 + 22 * i}" cy="23" r="6.5" fill="{c}"/>' for i, c in enumerate([RED, "#5b2a34", "#5b2a34"]))
    return (f'<rect x=".5" y=".5" width="{width - 1}" height="{height - 1}" rx="14" fill="{INK}" stroke="#4a2029"/>'
            f'<path d="M1 46H{width - 1}" stroke="#321820"/>{dots}' + text(width / 2, 29, 14, DIM, title, ' text-anchor="middle"'))

def demo():
    """A session that types itself, forever. Without motion, for those who ask for that, it is finished."""
    size, step, line, left, top = 18, 10.8, 27, 26, 80
    now, row, column = 0.6, 0, 0
    marks, moves = [], []  # (time, what to draw), (time, x, y) of the cursor

    def put(s, colour):
        nonlocal column
        marks.append((now, text(round(left + column * step, 1), top + row * line, size, colour, s, f' textLength="{len(s) * step:.1f}"')))
        column += len(s)
        moves.append((now, left + column * step, top + row * line))

    def newline():
        nonlocal row, column
        row, column = row + 1, 0

    def keys(s):
        nonlocal now
        for c in s:
            now += 0.055
            put(c, PALE)

    def answer(parts, wait=0.45):
        nonlocal now
        now += wait
        for s, colour in parts: put(s, colour)
        newline()

    def prompt():
        put("shop (development)> ", DIM)

    def entry(s, *parts):
        nonlocal now
        prompt()
        now += 0.7
        keys(s)
        now += 0.25
        newline()
        answer(parts)

    put("$ ", DIM)
    now += 0.5
    keys("bloody console")
    newline()
    answer([("bloody console on shop. Type help for help.", DIM)])
    answer([("Preparing services...", DIM)], 0.1)
    now += 0.6
    entry("total(pen(), 2)", ("=> ", RED), ("500", PALE))
    entry("reserve(9)", ("failed: OutOfStock { wanted: 9 }", SOFT))
    entry("let item = pen()", ("=> ", RED), ("Item { name: pen, cents: 250 }", PALE))
    prompt()
    now += 0.7
    keys("item.")
    now += 0.6
    # Tab.
    newline()
    answer([("name: str", AMBER)], 0)
    answer([("cents: u64", AMBER)], 0)
    prompt()
    put("item.", PALE)
    now += 1.1
    keys("cents = 300")
    now += 0.25
    newline()
    answer([("=> ", RED), ("()", PALE)])
    entry("total(item, 2)", ("=> ", RED), ("600", PALE))
    prompt()
    total = now + 5

    height = top + row * line + 30
    # The same moment shares one rule.
    style, body, names = FONT + "@media(prefers-reduced-motion:no-preference){", "", {}
    for at, drawn in marks:
        if at not in names:
            names[at] = f"t{len(names)}"
            style += f"@keyframes {names[at]}{{0%{{opacity:0}}{at / total * 100:.2f}%{{opacity:1}}}}.{names[at]}{{animation:{names[at]} {total:.1f}s step-end infinite}}"
        body += drawn.replace("<text ", f'<text class="{names[at]}" ', 1)
    x0, y0 = moves[-1][1], moves[-1][2]
    last = {}
    for at, x, y in moves: last[at] = (x, y)
    stops = "0%%{transform:translate(%.1fpx,%dpx)}" % (left - x0, top - y0)
    stops += "".join("%.2f%%{transform:translate(%.1fpx,%dpx)}" % (at / total * 100, x - x0, y - y0) for at, (x, y) in last.items())
    style += f"@keyframes c{{{stops}}}.c{{animation:c {total:.1f}s step-end infinite}}}}"
    body += f'<g class="c"><path d="{DROP}" transform="translate({x0 + 1:.1f} {y0 - 14}) scale(.14)" fill="{RED}"/></g>'
    svg("demo.svg", 900, height, "A session in the console", style, window(900, height, "bloody console") + body)

def modes():
    cards = [
        ("Read-only", "the default outside development", "#6fcf97", "(production, read-only)>", [("refused: the database is", SOFT), ("read-only here. ...", SOFT)], "Nothing changes."),
        ("Sandbox", "--sandbox", AMBER, "(production, sandbox)>", [("=> 1", PALE), ("", PALE)], "Undone when you leave."),
        ("Write", "--write", RED, "(production, WRITE)>", [("=> 1", PALE), ("", PALE)], "Kept. It asks you first."),
    ]
    body = ""
    for i, (title, flag, colour, prompt, out, after) in enumerate(cards):
        x = 1 + i * 420
        body += f'<g transform="translate({x} 1)"><rect width="398" height="308" rx="16" fill="{INK}" stroke="#4a2029"/><rect x="24" y="26" width="6" height="50" rx="3" fill="{colour}"/>'
        body += text(46, 48, 24, PALE, title) + text(46, 74, 16, DIM, flag) + '<path d="M1 100H397" stroke="#321820"/>'
        body += text(24, 138, 17, DIM, prompt) + text(24, 166, 17, PALE, 'add("bread")')
        for n, (s, c) in enumerate(out): body += text(24, 194 + 26 * n, 17, c, s)
        body += '<path d="M24 246H374" stroke="#321820"/>' + text(24, 280, 18, colour, after) + "</g>"
    svg("modes.svg", 1240, 310, "What each mode does with a line that changes the database", FONT, body)

cover()
logo()
demo()
modes()
