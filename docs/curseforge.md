# Opcow's Combat Tracking

**Switches your minimap tracking to fit the enemy you target, and back when you're done.** For WoW: Forever.

## For hunters with Improved Tracking

The Survival talent **Improved Tracking** raises all your damage by up to 5% against the creature type you're tracking: Beasts, Demons, Dragonkin, Elementals, Giants, Humanoids or Undead. You only get it if the right tracking is on, and switching by hand before every pull is easy to forget.

This addon does it for you. Pick "Its creature type" and targeting a skeleton turns on Track Undead, targeting a wolf turns on Track Beasts, and so on. When the fight's over it switches back to what you like on the rest of the time: nothing, so the dots don't cover quest givers on the minimap, or Find Herbs.

## How it works

- **Changes nothing until you say so.** Every choice starts at "No change". Pick what you want in the options (`/oct`).
- **Target an enemy** out of combat and tracking switches to your "Enemy targeted" choice.
- **Stop targeting an enemy** for 2 seconds, or finish a fight, and it switches to your "No enemy targeted" choice.
- **Out of combat only, by default.** Each switch costs a global cooldown, so target before you pull. **Also switch in combat** turns switching on in fights too.
- **Your own picks stay.** A tracking type you turned on yourself stays, unless the enemy's creature type is tracked.
- **Only spell tracking** is touched (hunter tracks, Find Herbs, Find Minerals ...), never the town ones like flight masters.

## Choices

- **Enemy targeted:** its creature type (Track Beasts for a beast, Track Undead for a skeleton ...), the one you last fought with, no change, or any tracking type you have.
- **Its type unknown:** what an enemy gets when its type can't be told. Inside instances Forever hides which mob you've targeted, so that's every mob there.
- **No enemy targeted:** no change, nothing, or any tracking type you have.
- **After you're revived:** no change, or a tracking type turned on a second after you're resurrected, take the spirit healer or run back to your corpse.

## Learns creature types

Forever hides a live enemy's creature type, so the addon learns each kind of mob as you play: from corpses, neutral mobs and nameplates, shared by all your characters. Beasts with a family (Spider, Wolf ...) and enemy players are known at once. Druids and shamans in an animal form count as beasts.

## Commands

- `/oct` opens the options (also the minimap button and the addon compartment).
- `/oct on`, `/oct off` turn it on or off.
- `/oct kind` shows your target's creature type, and how many kinds of mob are learned.
- `/oct list` shows what the game reports for each tracking type.
