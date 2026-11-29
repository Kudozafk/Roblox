# Water VFX textures (draft, not an approved version)

Stylized water textures drawn to match the owner's references in `/VFX` (water.png, water 2.png, water 3.png):
cel-shaded cyan water, white highlight edges, darker blue shading, bubbles and splash blobs.

| File | Size | Used for |
|---|---|---|
| GD_WaterRibbon.png | 512x128 | Trails and Beams: flowing water bands (tiles along its length) |
| GD_WaterSwirl.png | 256x256 | Spinning crescent swooshes around the staff orb and tools |
| GD_SplashRing.png | 256x256 | Foamy ring where water lands |
| GD_WaterBlob.png | 128x128 | Splash blobs |
| GD_Droplet.png | 64x64 | Droplets |
| GD_Bubble.png | 64x64 | Bubbles |
| GD_Sparkle.png | 64x64 | Glints |
| GD_DropGlass.png | 256x320 | Water holder HUD: the empty glass drop |
| GD_DropWater.png | 256x320 | Water holder HUD: the water inside (same outline, revealed from the bottom) |

`make_textures.py` regenerates the effect textures and `make_drops.py` the two drops (`python3 make_textures.py <folder>`; needs numpy and Pillow).
They are uploaded to Roblox as image assets; the asset ids live in `ReplicatedStorage.Shared.Water.WaterFX`.
