--[[ BUILD GUIDE: ARTIFACT RARITY (12 artifacts), the owner's plan, 2026-12-28. Notes only; nothing runs from here.
What was built from it is in ArtifactData (numbers), ArtifactServer (rules), Features.ArtifactClient and ArtifactShelf (screens).

1. LIST          dig   sells    artifacts
   Common        3 s   150      Clay Jar, Papyrus Scroll, Scarab Stone
   Uncommon      4 s   400      Bronze Ankh, Cat Idol, Eye Amulet
   Rare          5 s   1,200    Golden Scarab, Jackal Jar
   Legendary     7 s   5,000    Pharaoh Mask, Sun Disk
   One of a Kind 8 s+  25,000   Tear of the Nile, First Seed          one of each = 64,050 coins
2. CHANCE  55 / 28 / 12 / 4.5 / 0.5 %. The rarity first, then one inside it. About 690 coins a dig: watch the shop prices.
3. DATA    one server-side module holds id, name, rarity, dig time, price, model.
4. DIGGING the server picks when digging starts, checks distance and that the full time passed; a spot is used once and
           comes back elsewhere. (Built with the green-bar mini game of the owner's first board in place of a plain hold.)
5. SELLING at the Desert Villager; the server checks, takes, then pays; never a price from the player.
6. SHELF   Treasure Tent: sold ones stand on your own shelf, the rest stay dark; saved; 12 of 12 = collection complete.
7. LOOK    one pedestal style; Common and Uncommon no glow; Rare small sparkle; Legendary warm glow and a sound; One of a
           Kind bright glow, particles and its own sound.
8. ONE OF A KIND means: each player can find each one once.
]]
return nil
