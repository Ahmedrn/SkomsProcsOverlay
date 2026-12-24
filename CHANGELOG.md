# Changelog

## 1.3.0 (2026-12-24)

- New option "Wrong stance color" (on by default): turn it off to keep warrior alerts in their normal color in any stance.

## 1.2.3 (2026-12-22)

- No more SAO warnings or errors in chat: they only show with Debug turned on.
- The "Invalid Action Usable flag" warning is gone for good.

## 1.2.2 (2026-12-22)

- Fixed alerts that wait for a spell to become usable: they never updated, and printed "Invalid Action Usable flag" in chat.

## 1.2.1 (2026-12-22)

- No more "action usable" warning in chat at login for spells this server does not have.

## 1.2.0 (2026-12-22)

- Warriors: the Sudden Death alert turns blue in Defensive Stance, where Execute cannot be used.

## 1.1.0 (2026-12-22)

- Warrior alerts: Revenge on the left, Sudden Death on top, Overpower and Taste for Blood on the right; no more Execute alert below 20%.
- Warriors: a dodge, a parry (with Glyph of Overpower) and Taste for Blood share one Overpower alert, which always shows the longest time left; a new dodge or parry, or a refreshed Taste for Blood, restarts it.
- Warriors: changing stance recolors the whole alert, its countdown included, without restarting it or replaying the sound.
- Visual countdown: an alert greys out from one end as its time runs out (buff time, or the 5 second Overpower and Revenge window). It can be turned off in the options.

## 1.0.0 (2026-12-21)

- First release: SpellActivationOverlay brought to Wrath of the Lich King 3.3.5a.
- Spell alerts around your character for the procs of all 10 classes.
- Warrior alerts for Overpower (dodge, or parry with Glyph of Overpower), Taste for Blood, Revenge and Execute, shown in blue while you are in the wrong stance.
- Options window (/sao) to choose your alerts, preview them, and set their opacity, size, distance, countdown and sound.
- Part of the Skom's addons: About tab and the shared Skom's minimap button.
