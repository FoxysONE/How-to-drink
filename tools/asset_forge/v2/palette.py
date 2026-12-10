import ast
import json
from pathlib import Path

from PIL import Image, ImageDraw


def build(project, output):
    source=ast.parse((project/"tools/forge/core.py").read_text(encoding="utf-8-sig"))
    palette=next(ast.literal_eval(node.value) for node in source.body if isinstance(node,ast.Assign)
                 and any(isinstance(target,ast.Name) and target.id=="PALETTE" for target in node.targets))
    output.mkdir(exist_ok=True,parents=True)
    colors=sorted(set(palette.values()))
    tile=16
    columns=8
    width,height=columns*tile,((len(colors)+columns-1)//columns)*tile
    image=Image.new("RGB",(width,height),"#000000")
    draw=ImageDraw.Draw(image)
    coordinates={}
    for i,hexcode in enumerate(colors):
        x,y=(i%columns)*tile,(i//columns)*tile
        draw.rectangle((x,y,x+tile-1,y+tile-1),fill="#"+hexcode)
        coordinates[hexcode]=[(x+tile/2)/width,1-(y+tile/2)/height]
    image.save(output/"shared-palette.png")
    (output/"shared-palette.json").write_text(json.dumps(
        {"colors_srgb":palette,"swatch_centers_blender_uv":coordinates,"texture_size":[width,height],
         "filter":"nearest","alpha_and_emission":"separate material surfaces",
         "original_metric_uv":"TEXCOORD_1 in the atlas GLB"},indent=2)+"\n",encoding="utf-8")
