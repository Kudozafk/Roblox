# Core game concepts (every game)

Learned from the owner's 12 TikTok videos (on-screen captions read; speech was not transcribed). Roblox rules in section 6 were checked against Roblox docs and DevForum posts, 2027-01-02. Full detail and the per-video list live in the anthropic-skills:game-core-concepts skill. Run this checklist on any game work. Skip an item only when the owner says so for that game.

## 1. Reasons to stay
- A visible goal: next reward, unlock, or goal bar.
- Timed rewards: a prize every few minutes, each better than the last (example: 12 prizes, one every 5 minutes).
- On-screen countdown with an alert when ready (example: "next prize in 0:30").
- Prizes given on the server so nobody cheats.
- Five ways to stay longer: (1) goal right away, (2) show what players work toward, (3) small wins, (4) future rewards and milestones shown before unlock, (5) when players leave, a clear reason to come back.
- Remove dead time and anything that makes players bored.
- Satisfying actions: sound, effect, number pop.
- Engagement countdown: a reward unlocks after about 10 minutes of play.

## 2. Social
- Make the game social: give friends and players ways to compete, interact, or play together.
- Friend boost: +10% money per Roblox friend in the server, max +50%. Show it on screen (bottom left). Update when friends join or leave.
- Easy way to invite friends and share the game. Join a Discord to meet other developers.

## 3. Monetization
- Clean shop with clear icons.
- Cheap one-time starter pack with a best value tag.
- Robux prompt at the right moment, not at random.
- Price ladder from small coin packs up to big ones, for big spenders (high payer conversion).
- Show monetized items on screen, in the game page, or in the community.

## 4. Funnels and drop-offs
- Build an onboarding funnel with clear steps (example: join, first dig, egg opened, shovel bought, tutorial done).
- One analytics event per step (AnalyticsService:LogOnboardingFunnelStepEvent).
- Fix the biggest drop-off first. Check drop-offs often.
- Checkpoints so a player who leaves can return to where they were.
- Funnel steps expire after 180 days with no events. Up to ten funnels per dashboard.

## 5. First 30 seconds and progression
- Players understand what to do in the first 30 seconds.
- Progression feels rewarding.
- Remove unnecessary downtime and long waits.
- A clear reason to keep playing toward something.

## 6. Discovery and Roblox targets
- Thumbnails: Roblox docs say homepage thumbnail personalization starts when 2+ thumbnails are active. Video thumbnails must be authentic and show real in-game content; they are reviewed. Trailer rule from the handoff file: not found as a requirement in Roblox docs (checked 2027-01-02). [create.roblox.com thumbnails docs]
- Creator Hub analytics: concurrent users, sessions, impressions.
- Roblox Kids and Select (under-16 audiences) need: account in good standing, ID verification, 2-Step Verification, a content maturity rating, and a publishing fee or Roblox Plus/Premium. [create.roblox.com kids-and-select doc]
- New games reach only 16+ users until eligibility is met. [Roblox DevForum, publishing requirements, 2026]
- Highly Engaged Player entry threshold: 100 (owner confirmed 2027-01-02; newest source is a third-party blog, change announced 2026-10-12, previously 250). Maintenance bar: 25 (Roblox DevForum, introduced 2026-07-16). The threshold has changed several times, so check the Audience Reach tab in Creator Hub before relying on it. [third-party blog; Roblox DevForum]
- Ad campaigns can bring players in. Watch spend against results.

## 7. Game feel
- Every action gives feedback: sound, visual, number change.
- Big rewards feel big: clear pop, glow, or sound.

## Skip
- AI game-builder promotion is not a game concept.
