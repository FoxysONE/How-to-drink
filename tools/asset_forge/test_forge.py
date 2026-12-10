import json
from pathlib import Path
import tempfile
import unittest

from PIL import Image

from forge import cached, gltf_json, stable_hash
from gpt_audit import review_image, signature_for


class ForgeTests(unittest.TestCase):
    def test_hash_is_deterministic_and_parameter_sensitive(self):
        self.assertEqual(stable_hash({"seed": 42,"variant": "honey"}), stable_hash({"variant": "honey","seed": 42}))
        self.assertNotEqual(stable_hash(42), stable_hash(17))

    def test_cache_requires_metadata_and_output(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp)
            (path/"asset.json").write_text(json.dumps({"key": "good"}))
            self.assertFalse(cached(path,"asset.json","good",["sample.glb"]))
            (path/"sample.glb").touch()
            self.assertTrue(cached(path,"asset.json","good",["sample.glb"]))
            self.assertFalse(cached(path,"asset.json","old",["sample.glb"]))
            (path/"asset.json").write_text("truncated")
            self.assertFalse(cached(path,"asset.json","good",["sample.glb"]))

    def test_glb_header_validation(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp)/"asset.glb"
            path.write_bytes(b"not a GLB")
            with self.assertRaises(ValueError):
                gltf_json(path)

    def test_cleanup_preserves_visible_pixels_canvas_and_alpha(self):
        image=Image.new("RGBA",(120,140),(233,18,29,0))
        image.putpixel((20,40),(104,90,54,170))
        clean,flags,changes,bounds=review_image(image,"icons/coin.png")
        self.assertEqual(clean.size,image.size)
        self.assertEqual(clean.getpixel((20,40)),image.getpixel((20,40)))
        self.assertEqual(clean.getpixel((0,0)),(0,0,0,0))
        self.assertEqual(changes,["cleared_invisible_rgb"])
        self.assertEqual(bounds,(20,40,21,41))
        self.assertEqual(flags,[])

    def test_opaque_icon_is_retained_and_flagged(self):
        image=Image.new("RGB",(120,140),"white")
        clean,flags,changes,_=review_image(image,"icons/coin.png")
        self.assertIn("opaque_uniform_corners",flags)
        self.assertEqual(changes,[])
        self.assertEqual(signature_for(image.convert("RGBA")),signature_for(clean))


if __name__=="__main__":
    unittest.main()
