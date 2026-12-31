"""The Windows version, for whoever only wants to play: a clean copy of what the game needs, and nothing else, exported by Godot.
python tools/make_build.py stage <folder>     -> <folder>/game, ready to be exported
python tools/make_build.py unused              -> what lies in art/ that no line of the game can ask for
The game reads its paintings from the files themselves (WeaponArt._open), so they go in as they are ("keep"); what Godot has to prepare (models, fonts, the pointer)
goes in with what it has already made of them."""
import os, re, shutil, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PICTURES = (".png", ".jpg", ".webp")
MADE = ("art/models/", "art/fonts/", "art/ui/pointer", "icon.")      # Godot's own import is used of these


def asked_for():
    """Every path in the code as a pattern: %s, %d stand for anything, and a path that is only begun for all that begins so."""
    pats = set()
    for base, _, names in os.walk(os.path.join(ROOT, "scripts")):
        for n in names:
            if not n.endswith(".gd"): continue
            for line in open(os.path.join(base, n), encoding="utf-8"):
                for m in re.finditer(r'"res://(art/[^"]*)"', line.split("## ")[0]):
                    p = m.group(1); q = re.escape(p); q = re.sub(r"%0?\d*[sd]", ".*", q)
                    pats.add(q + ("$" if os.path.splitext(p)[1] else ""))
    return [re.compile(p) for p in sorted(pats)]


def files():
    pats = asked_for(); use, spare = [], []
    for base, dirs, names in os.walk(os.path.join(ROOT, "art")):
        if ".gdignore" in names: dirs[:] = []; continue
        for n in names:
            p = os.path.relpath(os.path.join(base, n), ROOT).replace("\\", "/")
            if p.endswith((".import", ".uid")) or "/zz_" in p or n.startswith("_"): continue
            (use if p.startswith(MADE) or any(q.match(p) for q in pats) else spare).append(p)
    return use, spare


def stage(out):
    to = os.path.join(out, "game")
    assert not os.path.exists(to), to + " is there already"
    def lay(p):
        t = os.path.join(to, p); os.makedirs(os.path.dirname(t), exist_ok=True); shutil.copy2(os.path.join(ROOT, p), t)
    for p in ["project.godot", "export_presets.cfg", "icon.png", "icon.png.import", "icon.ico"]: lay(p)
    for d in ["scripts", "scenes"]: shutil.copytree(os.path.join(ROOT, d), os.path.join(to, d))
    use, spare = files()
    for p in use:
        lay(p)
        if p.startswith(MADE):
            if os.path.exists(os.path.join(ROOT, p + ".import")): lay(p + ".import")
            if p.startswith("art/models/") and p.endswith(PICTURES):      # packed at 93 of 100: a third of the size, and nobody sees it. Godot makes them anew (--import)
                f = os.path.join(to, p + ".import"); t = open(f, encoding="utf-8").read()
                open(f, "w", encoding="utf-8").write(re.sub(r"lossy_quality=.*", "lossy_quality=0.93", t.replace("compress/mode=0", "compress/mode=1")))
        elif p.endswith(PICTURES): open(os.path.join(to, p + ".import"), "w").write('[remap]\n\nimporter="keep"\n')
    made = 0
    for base, _, names in os.walk(to):      # what Godot has made of the models, the fonts, the pointer
        for n in names:
            if not n.endswith(".import"): continue
            if "art/models" in base.replace("\\", "/") and n[:-7].endswith(PICTURES): continue
            for f in re.findall(r'"res://(\.godot/imported/[^"]+)"', open(os.path.join(base, n), encoding="utf-8").read()):
                if os.path.exists(os.path.join(ROOT, f)) and not os.path.exists(os.path.join(to, f)):
                    lay(f); made += 1
                    md5 = os.path.splitext(f)[0] + ".md5"
                    if os.path.exists(os.path.join(ROOT, md5)): lay(md5)
    size = sum(os.path.getsize(os.path.join(b, n)) for b, _, ns in os.walk(to) for n in ns)
    print("%d files of art, %d left out, %d prepared ones, %.0f MB" % (len(use), len(spare), made, size / 1e6))


if __name__ == "__main__":
    if sys.argv[1] == "stage": stage(sys.argv[2])
    else:
        use, spare = files(); by = {}
        for p in spare: k = "/".join(p.split("/")[:3 if p.count("/") > 2 else 2]); by.setdefault(k, [0, 0, p]); by[k][0] += 1; by[k][1] += os.path.getsize(os.path.join(ROOT, p))
        print("used %d files, %.0f MB" % (len(use), sum(os.path.getsize(os.path.join(ROOT, p)) for p in use) / 1e6))
        for k, v in sorted(by.items(), key=lambda q: -q[1][1])[:30]: print("%6.1f MB %5d  %s   e.g. %s" % (v[1] / 1e6, v[0], k, v[2]))
