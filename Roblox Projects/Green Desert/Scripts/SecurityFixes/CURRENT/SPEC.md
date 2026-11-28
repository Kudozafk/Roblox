# SecurityFixes — SPEC (V1, CURRENT)

**What it is:** two server scripts changed by the security audit so players cannot give themselves items or break the camel ride. Exact Studio source in `SecurityFixes_V1/`.

| File | Studio location | Fix |
|---|---|---|
| ServerScriptService.CamelRide.luau | `ServerScriptService.CamelRide` (Script) | The ride input remote rejects NaN throttle or steer values (`t ~= t or s ~= s`) as well as non-numbers and non-riders. |
| ServerScriptService.Kits.Items.Playtest.luau | `ServerScriptService.Kits.Items.Playtest` (ModuleScript) | The items playtest tool (which can hand out items) now runs only in Studio (`RunService:IsStudio()`), never on live servers. |

Related fixes saved with other assets: the merchant reach check in Shop and the Studio-only PlayerData test hook (WaterSystem_V9).

## Audit result (2026-11-28)
- No client-reachable path grants items or coins; every remote is validated on the server. The admin system (APM) is rank-gated and was not changed.

## Fidelity
- Native script source, byte-for-byte match with Studio at save time.
