# 《垃圾佬的装机日常》 — Junkyard PC Builder

> A portrait-mode casual management game about running a second-hand PC shop:
> scour flea markets for used parts, haggle, repair, assemble complete builds,
> and sell them before rent day.

**Platform:** TapTap mini-game (UrhoX / "Campfire" engine) · **Language:** Lua
**Orientation:** 1080×1920 portrait · **Version:** 1.0.6, pre-release

> ⚠️ **Temporary public mirror** of the full game project, published for
> portfolio / program review. It will return to private once the review
> window closes.

![Market](assets/image/bg_market.jpg)

## The game

You inherit a tiny used-PC shop and almost no cash. Each in-game day:

1. **Source** — flea-market stalls, scrap yards and used-parts channels offer
   parts with rolled condition, authenticity and hidden faults
2. **Haggle** — negotiate against seller personalities while daily market
   rumors push part prices around
3. **Repair** — diagnose, clean, test and refurbish parts on the workbench
4. **Assemble** — build complete PCs from mixed-era hardware; compatibility,
   PSU budget and part synergy feed a valuation model
5. **Sell** — price finished builds for walk-in customers; shop level, rent
   and daily action points keep the pressure on

## Project layout

```
scripts/
  main.lua            — the whole game: UI, state machine, economy,
                        valuation, day cycle (single-file by design)
  data/
    hardware.lua      — hardware catalog: real CPU/GPU generations
                        mapped into game tiers and eras
    events.lua        — random event pool
    rumors.lua        — market rumor table
    models.lua / parts.lua
assets/
  image/  sprites/    — pixel-art UI, backgrounds, part icons, animations
  audio/              — BGM and SFX
  Fonts/              — FusionPixel 12px (open font) for the pixel UI
  video/
```

## Tech notes

- Single-file architecture is deliberate: the TapTap mini-game toolchain
  and an AI-assisted workflow both favor one navigable 7,000-line module
  over a deep file tree; data tables are split out as Lua modules.
- The economy is fully data-driven: part prices derive from a hardware
  catalog with era tiers, condition grades and an honesty/valuation model,
  so balance tuning happens in data, not code.
- UI is code-drawn (no scene editor): a small widget layer (`btn`, `row`,
  `cardPanel`) with four button skins, recently restyled end-to-end into
  a consistent pixel-art look with the FusionPixel font family.

## Developer

Solo indie project by **Tsuki** — design, balance and production, with an
AI-assisted development workflow. Preparing for release on TapTap.

More from the same developer: [CyberYard](https://github.com/tsuki7121/cyberyard) —
a multi-resident AI companion house running on a home server.
