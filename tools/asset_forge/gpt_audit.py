"""Audit packaged 2D references and prepare separate, conservatively cleaned copies."""
from collections import Counter, defaultdict, deque
from hashlib import sha256
from io import BytesIO
from pathlib import PurePosixPath
import re
from zipfile import ZipFile

from PIL import Image, ImageChops, ImageStat

from forge import ROOT, REPORTS, csv_write, sheet

OUT = ROOT / "builds/asset-forge-gpt"
IMAGE_EXT = {".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tif", ".tiff"}
GRAPHIC = re.compile(r"icons?|sprites?|ui|skill|emote|ingredients?|portrait|glassware", re.I)
TEXT = re.compile(r"label|letter|poster|sign|banner|rank|price|card|achievement|menu|type|wanted|example", re.I)
VISUAL_FLAGS = {
    "furniture/table_chairs.png": "concept_tile_tight_crop",
    "02_UI/examples/money_example.png": "fixed_ui_value_confirmed",
    "hud_examples/money.png": "fixed_ui_value_confirmed",
    "hud_examples/clock.png": "fixed_ui_value_confirmed",
    "How_to_Drink_V9/hud_examples/checklist.png": "visible_incomplete_contour",
    "How_to_Drink_V3_Complete/A/wanted_originals/wanted_03.png": "embedded_reward_value",
}
FRAMED = re.compile(r"texture|tile|screen|background|concept|turnaround|atlas|map|sheet", re.I)


def remote_components(alpha):
    mask = alpha.copy()
    mask.thumbnail((64,64),Image.Resampling.NEAREST)
    w,h = mask.size
    pixels={(i % w,i // w) for i,a in enumerate(mask.tobytes()) if a >= 96}
    groups=[]
    while pixels:
        seed=pixels.pop()
        queue=deque([seed])
        group=[seed]
        while queue:
            x,y=queue.popleft()
            for xy in ((x-1,y),(x+1,y),(x,y-1),(x,y+1),(x-1,y-1),(x+1,y+1),(x-1,y+1),(x+1,y-1)):
                if xy in pixels:
                    pixels.remove(xy)
                    group.append(xy)
                    queue.append(xy)
        if len(group) >= 3:
            groups.append(group)
    if len(groups) < 2:
        return False
    main=max(groups,key=len)
    x0,y0=min(x for x,y in main),min(y for x,y in main)
    x1,y1=max(x for x,y in main),max(y for x,y in main)
    return any(g is not main and len(g) < len(main)*.32 and
               any(x < x0-w*.1 or x > x1+w*.1 or y < y0-h*.1 or y > y1+h*.1 for x,y in g)
               for g in groups)


def review_image(image, name):
    flags,changes=[],[]
    rgba=image.convert("RGBA")
    w,h=rgba.size
    alpha=rgba.getchannel("A")
    bounds=alpha.getbbox()
    framed=bool(FRAMED.search(name))
    subject=bool(GRAPHIC.search(name)) and not framed
    if min(w,h)<96:
        flags.append("small_source_review")
    if bounds is None:
        return rgba,["empty_alpha"],changes,bounds
    if alpha.getextrema()[0] == 255 and subject:
        pixels=rgba.load()
        corners=[pixels[x,y][:3] for x,y in ((0,0),(w-1,0),(0,h-1),(w-1,h-1))]
        flags.append("opaque_uniform_corners" if max(max(k)-min(k) for k in zip(*corners))<=12 else "opaque_graphic_review")
    elif alpha.getextrema()[0] < 255:
        if bounds != (0,0,w,h):
            # Preserve dimensions and alignment, including padding and cursor hotspots.
            mask=alpha.point(lambda a: 255 if a else 0)
            clean=Image.composite(rgba,Image.new("RGBA",rgba.size),mask)
            if any(ImageChops.difference(rgba.getchannel(channel),clean.getchannel(channel)).getbbox()
                   for channel in "RGB"):
                changes.append("cleared_invisible_rgb")
                rgba=clean
        if subject and (bounds[0]==0 or bounds[1]==0 or bounds[2]==w or bounds[3]==h):
            flags.append("alpha_touches_edge")
        if subject and remote_components(alpha):
            flags.append("detached_alpha_islands_review")
    if TEXT.search(name):
        flags.append("possible_embedded_text_review")
    return rgba,flags,changes,bounds


def signature_for(image):
    small=image.resize((9,8),Image.Resampling.LANCZOS)
    background=Image.new("RGBA",small.size,"#ae9b87")
    background.alpha_composite(small)
    gray=background.convert("L").tobytes()
    bits=0
    for y in range(8):
        for x in range(8):
            bits=(bits<<1) | (gray[9*y+x]>gray[9*y+x+1])
    return image.width/image.height,bits,ImageStat.Stat(background.convert("RGB")).mean


def main():
    REPORTS.mkdir(exist_ok=True,parents=True)
    rows=[]
    known={}
    similar = defaultdict(list)
    for pack in sorted((ROOT/"assets/gpt").glob("*.zip")):
        pack_rows=[]
        tiles=[]
        with ZipFile(pack) as archive:
            for info in archive.infolist():
                path=PurePosixPath(info.filename)
                if info.is_dir():
                    continue
                row=dict(pack=pack.name,member=info.filename,width="",height="",mode="",alpha_bounds="",
                         status="non_image",flags="",corrections="",clean_path="",duplicate_of="",similar_candidate="",sha256="")
                rows.append(row)
                if path.suffix.lower() not in IMAGE_EXT:
                    continue
                try:
                    raw=archive.read(info)
                    with Image.open(BytesIO(raw)) as image:
                        rgba,flags,changes,bounds=review_image(image,info.filename)
                        row.update(width=image.width,height=image.height,mode=image.mode,alpha_bounds=bounds,
                                   sha256=sha256(raw).hexdigest())
                except (OSError,ValueError) as exc:
                    row.update(status="unreadable",flags=str(exc))
                    continue
                if info.filename in VISUAL_FLAGS:
                    flags.append(VISUAL_FLAGS[info.filename])
                signature=(rgba.size,sha256(rgba.tobytes()).hexdigest())
                ratio, dhash, channels = signature_for(rgba)
                group = similar[(pack.name,path.stem.casefold())]
                for other_ratio, other_hash, other_channels, other_path in group:
                    if (abs(ratio-other_ratio) <= .045*ratio and (dhash^other_hash).bit_count() <= 9
                            and max(abs(a-b) for a,b in zip(channels,other_channels)) <= 20):
                        row["similar_candidate"]=other_path
                        flags.append("similar_crop_review")
                        break
                group.append((ratio,dhash,channels,info.filename))
                if signature in known:
                    target,original=known[signature]
                    row["duplicate_of"]=original
                    flags.append("duplicate_pixels")
                else:
                    stem=re.sub(r"[^a-zA-Z0-9._-]+","-",path.stem).strip(".")[:70]
                    target=OUT/"library"/pack.stem/f"{len(pack_rows)+1:03}-{stem}.png"
                    target.parent.mkdir(exist_ok=True,parents=True)
                    rgba.save(target,compress_level=4)
                    known[signature]=(target,f"{pack.name}/{info.filename}")
                pack_rows.append(row)
                row.update(status="review" if flags else "cleaned" if changes else "copied",
                           flags=" | ".join(flags),corrections=" | ".join(changes),
                           clean_path=target.relative_to(ROOT).as_posix())
                thumb=OUT/"thumbs"/pack.stem/f"{len(pack_rows):03}.png"
                thumb.parent.mkdir(exist_ok=True,parents=True)
                rgba.thumbnail((115,115),Image.Resampling.LANCZOS)
                board=Image.new("RGBA",rgba.size,"#ae9b87")
                board.alpha_composite(rgba)
                board.convert("RGB").save(thumb)
                tiles.append((f"{len(pack_rows):03} {path.stem[:14]}",thumb))
        if tiles:
            sheet(REPORTS/f"gpt-{pack.stem}.jpg",tiles,11,120)
    csv_write(REPORTS/"gpt-inventory.csv",rows)
    print("GPT audit", Counter(r["status"] for r in rows),
          "corrected:",sum(bool(r["corrections"]) for r in rows),
          "duplicates:",sum(bool(r["duplicate_of"]) for r in rows),
          "similar:",sum(bool(r["similar_candidate"]) for r in rows))


if __name__=="__main__":
    main()
