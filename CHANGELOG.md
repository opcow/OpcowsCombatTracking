# Changelog

## 0.1.0 (2026-12-12)

### Added

- Switches minimap tracking when you target an enemy out of combat, and goes back 2 seconds after
  you stop targeting one or after a fight.
- **Enemy targeted:** the tracking for the enemy's creature type, the type you last fought with, no
  change, or a tracking type you pick.
- **Its type unknown:** with "Its creature type", what an enemy whose type can't be told gets: no
  change, the type you last fought with, or a tracking type you pick. In an instance that's every
  mob, since Forever hides which mob it is there.
- **No enemy targeted:** no change, nothing, or a tracking type you pick (Find Herbs, Find
  Minerals ...).
- Learns creature types as you play, from corpses, neutral mobs and nameplates, for all your
  characters. Beasts with a family and enemy players (shapeshift forms included) are known at once.
- **After you're revived:** no change, or a tracking type you pick, turned on a second after you're
  resurrected or back in your body (after the fight, unless switching in combat is on).
- **Also switch in combat** (off by default): each switch costs a global cooldown.
- Changes nothing until you pick something: every choice starts at "No change".
- Options window (`/oct`), minimap button and addon compartment entry.
