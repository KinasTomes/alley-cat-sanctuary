"""Original pine branch cutouts, shared by all botanical meshes. Run before Blender export."""
import math
import json
import random
from pathlib import Path
from PIL import Image, ImageDraw

OUT=Path(__file__).resolve().parents[1]/'art/maps/neighborhood-v1'
OUT.mkdir(parents=True,exist_ok=True)
atlas=Image.new('RGBA',(1024,1024),(93,120,58,0))


def pine_tile(snow=False):
    image=Image.new('RGBA',(512,512),(93,120,58,0))
    draw=ImageDraw.Draw(image)
    rng=random.Random(16)
    draw.line([(252,478),(258,260),(252,35)],fill=(93,99,55,255),width=5)
    for level in range(9):
        y=450-level*44
        for hand in (-1,1):
            width=170*(1-level/12)
            start=(255,y)
            end=(255+hand*width,y-50)
            draw.line([start,end],fill=(100,117,59,255),width=3)
            dx,dy=end[0]-start[0],end[1]-start[1]
            norm=math.hypot(dx,dy);ax,ay=dx/norm,dy/norm
            for needle in range(17):
                t=.08+needle*.053
                x,y0=start[0]+dx*t,start[1]+dy*t
                for side in (-1,1):
                    length=rng.uniform(30,47)*(1-t*.3)
                    tip=(x+ax*length*.4-ay*side*length,y0+ay*length*.4+ax*side*length)
                    c=rng.choice([(69,96,42,255),(84,119,48,255),(104,142,54,255),(127,159,67,255),(146,174,85,255)])
                    if snow and rng.random()<.78:c=rng.choice([(225,232,207,255),(242,239,215,255),(196,214,196,255)])
                    draw.polygon([(x-ay*5,y0+ax*5),tip,(x+ay*5,y0-ax*5)],fill=c)
    for k in range(12):
        y=68+k*7
        draw.line([(253,y),(253+(-1 if k%2 else 1)*17,y-18)],fill=(227,233,212,255) if snow else (127,158,66,255),width=3)
    return image


# PNG image rows are top-down; the manifest rectangles use bottom-up UV coordinates.
atlas.paste(pine_tile(),(256,512))
atlas.paste(pine_tile(True),(256,0))
draw=ImageDraw.Draw(atlas)
for i,color in enumerate(json.loads((OUT/'palette.json').read_text())):
    x,y=(i%8)*32,1024-(i//8+1)*32
    draw.rectangle((x,y,x+31,y+31),fill=tuple(int(color[k:k+2],16) for k in (0,2,4))+(255,))
atlas.save(OUT/'Botanical-Cutouts.png',optimize=True)
print('PASS: original 1024px RGBA pine sprigs, green and snow; palette reserved in lower-left 256px')
