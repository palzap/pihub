#!/usr/bin/env python3
# Adapts Skyscraper output to ES-DE "directories interpreted as files" (Game.m3u/ folders):
# one gamelist entry per folder and media named "Game.m3u.<ext>".
import sys, os, re, shutil, html
home = os.path.expanduser("~/ES-DE")
for s in sys.argv[1:]:
    gl = f"{home}/gamelists/{s}/gamelist.xml"
    if os.path.exists(gl):
        x = open(gl).read()
        def fix(m):
            block = m.group(0); p = html.unescape(re.search(r"<path>(.*?)</path>", block).group(1))
            d, f = os.path.split(p)
            if not re.search(r"\.(m3u|cue|gdi)$", d, re.I): return block
            if os.path.basename(d) != f: return ""
            return block.replace(m.group(1), html.escape(d, quote=False).replace("'", "&apos;"))
        x = re.sub(r"\s*<game>\s*<path>(.*?)</path>.*?</game>", lambda m: fix(m), x, flags=re.S)
        open(gl, "w").write(x)
    md = f"{home}/downloaded_media/{s}"
    if not os.path.isdir(md): continue
    for t in os.listdir(md):
        for sub in os.listdir(f"{md}/{t}"):
            sp = f"{md}/{t}/{sub}"
            if not (os.path.isdir(sp) and re.search(r"\.(m3u|cue|gdi)$", sub, re.I)): continue
            stem = os.path.splitext(sub)[0]
            for f in os.listdir(sp):
                if os.path.splitext(f)[0] == stem:
                    shutil.move(f"{sp}/{f}", f"{md}/{t}/{sub}{os.path.splitext(f)[1]}")
            shutil.rmtree(sp)
