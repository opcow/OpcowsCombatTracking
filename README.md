# Opcow's Combat Tracking

**Switches your minimap tracking to fit the enemy you target, and back when you're done.** For WoW:
Forever.

## For hunters with Improved Tracking

The Survival talent **Improved Tracking** raises all your damage by up to 5% against the creature
type you're tracking: Beasts, Demons, Dragonkin, Elementals, Giants, Humanoids or Undead. You only
get it if the right tracking is on, and switching by hand before every pull is easy to forget.

Pick "Its creature type" and targeting a skeleton turns on Track Undead, targeting a wolf turns on
Track Beasts, and so on. When the fight's over it switches back to what you like on the rest of the
time: nothing, so the dots don't cover quest givers on the minimap, or Find Herbs.

## How it works

Out of the box it changes nothing: every choice starts at **No change**. Pick what you want in the
options (`/oct`).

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
- **No change** (the default), or any tracking type you have.

Forever hides a live enemy mob's creature type, so the addon learns each kind of mob as you play:
from corpses, neutral mobs and nameplates, shared by all your characters. Beasts with a family
(Spider, Wolf ...) and enemy players are known at once; druids and shamans in an animal form count
as beasts. `/oct kind` shows what it knows about your target.

Inside instances Forever hides even which mob you've targeted, so no type can be told there. The
**Its type unknown** column (shown with "Its creature type" picked) says what those enemies get: no
change, last fought with, or a tracking type you pick.

## No enemy targeted

**No change** (the default), **Nothing**, or any tracking type you have.

## After you're revived

**No change** (the default), or any tracking type you have. It's turned on a second after you're
resurrected, take the spirit healer or run back to your corpse; after the fight if you're revived in
combat, unless **Also switch in combat** is on.

## Commands

- `/oct`: options window (also the minimap button and the addon compartment)
- `/oct on` / `/oct off`
- `/oct kind`: your target's creature type, and how many kinds of mob are learned
- `/oct list`: what the game reports for each tracking type
