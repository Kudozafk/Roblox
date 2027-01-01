# Analytics — SPEC (V2, CURRENT)

## Changed in V2 (2027-01-01)
- Coins from pouring are added up and sent every 20 seconds (`POUR_SECONDS`), and before coins are spent or the player leaves. They were sent several times a second, and Roblox silently drops events past its limit.

Tested in Studio: 20 casts became 2 events. Not verified: the Creator Hub dashboard.

**Files changed (exact Studio source):** `ServerScriptService.Analytics`.

**What it is:** server-side analytics for Green. One module (`ServerScriptService.Analytics`) and a runner (`ServerScriptService.AnalyticsRunner`) that starts the per-player work. Nothing trusts the client, and no event fires twice for the same thing in one session. Folder `Analytics_V2/` holds the exact Studio source.

## Events
| Event | Kind | Fires when |
|---|---|---|
| Joined, First Pour, First Refill, First Coins, First Tool | Onboarding funnel (new players only: no Watering Can and under 100 pours) | Joined: save loads; First Pour: Areas.bump; First Refill: Tools.refill; First Coins: first earn; First Tool: first tool bought |
| Earned, Claimed (session = area id) | Area reward funnel | Areas.giveArea / Areas.claim |
| restore, area rewards, hidden springs, codes | Economy source (Gold) | Coins added |
| tools, upgrades, loot containers | Economy sink (Gold) | Coins spent |
| WaterCapacityUp | Custom | AreaBonus rises |
| CamelRide | Custom | Camel seat |
| ThunderBottleReleased | Custom | Bottle released |
| SessionSeconds, SessionPours | Custom | Player leaves |

## Dependencies
- Hooks in WaterSystem_V15 (Areas, Codes, Restore, Shop, Springs, Tools), CamelRide_V5, ItemsKit_V3, ThunderCloud_V3.
- Needs the `DataLoaded` attribute set by PlayerData.

## Verified / not verified
- Verified: checksums of the three files in Studio.
- Not verified: events and funnel names in the Creator Hub dashboard.
