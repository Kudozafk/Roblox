"""Two more pictures for the charged bomb: Surge (water that tiles both ways, running along u) and its glow, and Storm, the skin of a full bomb."""
import numpy as np
exec(open('fxtex.py').read().split('# flowing water')[0]); rng = np.random.default_rng(31)
H, W = 512, 1024; n1, n2, n3, n4 = tile_noise(H, W, (11, 4)), tile_noise(H, W, (26, 8)), tile_noise(H, W, (5, 3)), tile_noise(H, W, (12, 7)); rg = lambda n, a: np.clip((1 - np.abs(n - .5) * 2 - a) / (1 - a), 0, 1)
line, fine, foam = rg(n1, .90) ** 1.1, rg(n2, .90), np.clip((n3 * .6 + n4 * .5 - .64) / .13, 0, 1)
save('Surge', tint(.16 * n3 + .85 * line + .5 * fine + .9 * foam, (.03, .33, .93)), np.clip(.66 + .3 * line + .3 * foam - .22 * np.clip((.36 - n4) / .1, 0, 1), 0, 1)); save('SurgeGlow', [np.clip(.25 + .8 * line + .3 * fine + .6 * foam, 0, 1)] * 3, np.ones((H, W)))
n1, n2, n3 = tile_noise(H, W, (7, 7)), tile_noise(H, W, (17, 17)), tile_noise(H, W, (40, 40)); c = rg(n1, .80) + .8 * rg(n2, .84) + .4 * rg(n3, .86); save('Storm', tint(.35 + .9 * c, (.05, .50, 1.)), np.clip(.45 + .75 * c, 0, 1)); save('StormGlow', [np.clip(.45 + c, 0, 1)] * 3, np.ones((H, W)))
