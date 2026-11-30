import sys, os
from PIL import Image, ImageChops
SRC = sys.argv[1]; OUT = sys.argv[2]; SHEET = sys.argv[3] if len(sys.argv) > 3 else None
SKIN = (205, 150, 108); HAIR = (60, 40, 38); EYE = (220, 160, 50)
GROUPS = ["back_hair","body","blushes","neck","outfits","headphones_base","front_hair","eyes","mouths","glasses","eye_cover_hair","headphones_up","accessories"]

def find(group, item):
    gdir = [d for d in os.listdir(SRC) if d[3:] == group][0]
    return os.path.join(SRC, gdir, item)

def tint(im, col):
    r, g, b, a = im.split()
    r = r.point(lambda v: v * col[0] // 255); g = g.point(lambda v: v * col[1] // 255); b = b.point(lambda v: v * col[2] // 255)
    return Image.merge("RGBA", (r, g, b, a))

def compose(choice):
    canvas = Image.new("RGBA", (1000, 1200), (0, 0, 0, 0))
    for group in GROUPS:
        if group not in choice:
            continue
        d = find(group, choice[group])
        for layer in ["skin", "base", "highlights", "static"]:
            p = os.path.join(d, layer + ".png")
            if not os.path.exists(p):
                continue
            im = Image.open(p).convert("RGBA")
            if layer == "skin":
                im = tint(im, SKIN)
            elif layer == "base" and "hair" in group:
                im = tint(im, HAIR)
            elif layer == "base" and group == "eyes":
                im = tint(im, EYE)
            canvas.alpha_composite(im)
    return canvas

if SHEET:   # 옷 후보 미리보기
    outfits = sorted(os.listdir(os.path.join(SRC, "04_outfits")))
    thumbs = []
    for o in outfits:
        c = compose({"back_hair":"07_long","body":"00_body","outfits":o,"front_hair":"08_hime_cut","eyes":"06_neutral_big","mouths":"01_closed_smile_1"})
        bg = Image.new("RGBA", c.size, (230, 220, 210, 255)); bg.alpha_composite(c)
        thumbs.append(bg.resize((200, 240)))
    sheet = Image.new("RGBA", (200 * 6, 240 * 3), (255, 255, 255, 255))
    for i, t in enumerate(thumbs):
        sheet.paste(t, ((i % 6) * 200, (i // 6) * 240))
    sheet.save(SHEET); print(outfits)
else:
    import json
    c = compose(json.loads(OUT.split("|")[1])) if "|" in OUT else None
