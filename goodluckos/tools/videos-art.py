#!/usr/bin/env python3
# The Videos system's art: a cartoon CRT TV with a play sign and a popcorn bucket, on a transparent 960x540 for nes-box
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 4                      # supersampling
W, H = 960, 540
INK = (36, 24, 56, 255)    # outline
OUT = 6 * S


def p(*xy):
    return [v * S for v in xy]


def rr(d, box, r, fill, outline=INK, width=OUT):
    d.rounded_rectangle(p(*box), radius=r * S, fill=fill, outline=outline, width=width)


def art():
    img = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))

    # soft shadow under everything
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse(p(520, 470, 950, 540), fill=(0, 0, 0, 90))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10 * S)))
    d = ImageDraw.Draw(img)

    # antennas
    for x0, x1, y1 in ((705, 625, 58), (765, 850, 70)):
        d.line(p(x0, 160, x1, y1), fill=INK, width=10 * S)
        d.ellipse(p(x1 - 14, y1 - 14, x1 + 14, y1 + 14), fill=(250, 204, 70, 255), outline=INK, width=OUT)
    d.ellipse(p(690, 140, 780, 180), fill=(120, 120, 140, 255), outline=INK, width=OUT)

    # legs
    for x in (600, 830):
        d.polygon(p(x, 425, x + 50, 425, x + 40, 468, x + 10, 468), fill=(70, 50, 90, 255), outline=INK)

    # body, with a darker lower half
    rr(d, (535, 160, 915, 440), 46, (232, 69, 44, 255))
    d.rounded_rectangle(p(541, 330, 909, 434), radius=40 * S, fill=(196, 48, 34, 255))
    d.rectangle(p(541, 300, 909, 345), fill=(232, 69, 44, 255))
    rr(d, (535, 160, 915, 440), 46, None)
    # highlight along the top
    d.rounded_rectangle(p(560, 172, 890, 186), radius=7 * S, fill=(255, 140, 110, 255))

    # screen
    rr(d, (562, 190, 800, 412), 34, (43, 38, 60, 255))
    scr = Image.new("RGBA", img.size, (0, 0, 0, 0))
    g = ImageDraw.Draw(scr)
    top, bot = (110, 214, 250), (34, 92, 180)
    for y in range(206 * S, 397 * S):
        t = (y - 206 * S) / (191 * S)
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,)
        g.line([(578 * S, y), (784 * S, y)], fill=c)
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(p(578, 206, 784, 396), radius=26 * S, fill=255)
    img.paste(scr, (0, 0), mask)
    # glare
    gl = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(gl).polygon(p(590, 220, 680, 220, 610, 330, 590, 330), fill=(255, 255, 255, 70))
    img.alpha_composite(Image.composite(gl, Image.new("RGBA", img.size, (0, 0, 0, 0)), mask))
    d = ImageDraw.Draw(img)
    # play sign with its shadow
    d.polygon(p(664, 252, 664, 358, 752, 305), fill=(20, 60, 130, 150))
    d.polygon(p(656, 244, 656, 350, 744, 297), fill=(255, 255, 255, 255), outline=INK, width=4 * S)

    # side panel: two knobs and the speaker
    rr(d, (818, 200, 892, 412), 18, (176, 40, 30, 255), width=4 * S)
    for y in (238, 296):
        d.ellipse(p(834, y - 20, 876, y + 22), fill=(250, 204, 70, 255), outline=INK, width=OUT)
        d.line(p(855, y + 1, 855, y - 14), fill=INK, width=5 * S)
    for y in range(340, 400, 14):
        d.line(p(834, y, 876, y), fill=INK, width=5 * S)

    # popcorn: bucket in front of the TV's right corner
    dx, dy = 250, 25
    pop = [(520, 318, 26), (552, 300, 28), (590, 296, 27), (625, 306, 26), (650, 326, 22), (540, 336, 22),
           (575, 322, 24), (612, 326, 24), (568, 280, 22), (604, 276, 20)]
    for x, y, r in pop:
        x, y = x + dx, y + dy
        d.ellipse(p(x - r, y - r, x + r, y + r), fill=(255, 246, 214, 255), outline=INK, width=4 * S)
        d.ellipse(p(x - r * 0.45, y - r * 0.15, x + r * 0.15, y + r * 0.45), fill=(250, 214, 110, 255))
    bucket = p(505 + dx, 338 + dy, 665 + dx, 338 + dy, 642 + dx, 505 + dy, 528 + dx, 505 + dy)
    d.polygon(bucket, fill=(255, 255, 255, 255))
    bm = Image.new("L", img.size, 0)
    ImageDraw.Draw(bm).polygon(bucket, fill=255)
    st = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(st)
    for i in range(-2, 8, 2):
        x = 505 + dx + i * 20
        sd.polygon(p(x, 338 + dy, x + 20, 338 + dy, x + 17, 505 + dy, x - 3, 505 + dy), fill=(225, 40, 50, 255))
    img.paste(st, (0, 0), Image.composite(st.getchannel("A"), Image.new("L", img.size, 0), bm))
    d = ImageDraw.Draw(img)
    d.polygon(bucket, outline=INK, width=OUT)
    rr(d, (498 + dx, 328 + dy, 672 + dx, 352 + dy), 10, (255, 255, 255, 255))
    for i in range(0, 9, 2):
        d.rectangle(p(500 + dx + i * 19, 333 + dy, 500 + dx + i * 19 + 19, 347 + dy), fill=(225, 40, 50, 255))
    rr(d, (498 + dx, 328 + dy, 672 + dx, 352 + dy), 10, None)

    # 85 %, right and bottom at nes-box's usual place, clear of the logo on the left
    box = img.getbbox()
    k = 0.85
    part = img.crop(box)
    part = part.resize((int(part.width * k), int(part.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.alpha_composite(part, (945 * S - part.width, 505 * S - part.height))
    return out.resize((W, H), Image.LANCZOS)


if __name__ == "__main__":
    # videos-art.py <nes-box's 960x540 picture> [<the drawing alone, for epic-cody>]
    img = art()
    img.save(sys.argv[1])
    if len(sys.argv) > 2:
        img.crop(img.getbbox()).save(sys.argv[2])
