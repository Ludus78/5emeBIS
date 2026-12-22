# Changelog

What each version changed, newest first.

## 1.4.0

- live in-game item tooltips: hovering any item shows its BiS rank (#1 to #3) or upcoming #1 BiS level for your spec and score (toggleable in Settings or `/bis tooltip`)
- runner-up (#2) alternative shown in the item detail sheet alongside score delta vs your currently equipped item
- taint-free minimap addon menu declared in the TOC (no longer calls `AddonCompartmentFrame:RegisterAddon`, preventing Blizzard popup taint) and fixed icon path escaping
- immediate level-up refresh using `PLAYER_LEVEL_UP`'s new level argument

## 1.3.0

- says how to open it the first time and adds an addon-menu entry; the window speaks the game's 11 languages, with a readable font in Russian, Korean and Chinese; /bis scale 0,8 and /bis me work.
