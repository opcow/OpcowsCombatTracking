# Opcow's Combat Tracking

Switches your minimap tracking by what you target, for WoW: Forever. Keep a hunter's tracking on
for its bonus against the enemy you're fighting, and the minimap clear (or tracking herbs) the rest
of the time.

## How it works

- **Target an enemy** out of combat and tracking switches to your "Enemy targeted" choice.
- **Stop targeting an enemy** for 2 seconds, or finish a fight, and it switches to your "No enemy
  targeted" choice.
- Switching tracking costs a global cooldown, so it doesn't switch in combat unless you turn on
  **Also switch in combat**. Target before you pull.
- A tracking type you turned on yourself stays, unless the enemy's creature type is tracked.
- Only tracking from spells is touched (hunter tracks, Find Herbs ...), never the town ones like
  flight masters or quest givers.

## Enemy targeted

- **Its creature type:** Track Beasts for a beast, Track Undead for a skeleton ... No change when
  you have no track for its type, or its type isn't known yet.
- **Last fought with:** the tracking that was on when your last fight ended.
- **No change**, or any tracking type you have.

Forever hides a live enemy mob's creature type, so the addon learns each kind of mob as you play:
from corpses, neutral mobs and nameplates, shared by all your characters. Beasts with a family
(Spider, Wolf ...) and enemy players are known at once; druids and shamans in an animal form count
as beasts. `/oct kind` shows what it knows about your target.

## No enemy targeted

**No change** (the default), **Nothing**, or any tracking type you have.

## Commands

- `/oct`: options window (also the minimap button and the addon compartment)
- `/oct on` / `/oct off`
- `/oct kind`: your target's creature type, and how many kinds of mob are learned
- `/oct list`: what the game reports for each tracking type
