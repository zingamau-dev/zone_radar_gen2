# Zone Radar

### A Real-Time Contextual Encounter Diagnostic Tool for Pokémon Gen 1, Gen 2 and Gen 3 Recomp

**Version:** 2.1.1

Zone Radar is a lightweight utility mod that allows you to check the wild encounters of your current location directly from your START menu. It dynamically reads the engine's encounter tables, adapting to the current map, your active movement state (Walking vs. Surfing), and the active time of day.

## Features

* **Contextual Scanning:** The radar knows what you are doing. If you are walking, it scans the local grass or cave tables. If you are actively using Surf, it automatically switches to reading the local water tables.
* **Time of Day Integration:** Fully respects Gen 2's Morning/Day/Night encounter shifts for terrestrial encounters.
* **Safe Pagination:** Formats the output into easily readable pages (max 2 lines per page) to respect the native GameBoy hardware text limits.

## How to Use

1. Open your **START menu**.
2. Choose the **RADAR** option (located right above SAVE).
3. A text box will appear displaying the encounter slots for your current area, including the exact spawn percentage, species name, and level. Press 'A' to scroll through the pages.

*Note: The radar cannot be used during battles. On Gen 1 and Gen 2 it reads grass, caves and Surf, but not fishing.*

## Gen 1 (Red, Blue, Yellow)

It reads grass and caves, or the water table while you are surfing. Slots with the same species and level share one line.

## Gen 3 (Ruby, Sapphire, Emerald, FireRed, LeafGreen)

What it scans depends on what you are doing:

* **Surfing or diving:** the water table.
* **Facing a smashable rock:** the Rock Smash table.
* **Facing water with a rod in your bag:** the fishing table of each rod you own.
* **Anything else:** grass or cave.

Each species has one line, with its total odds and level range. **OWN** marks a species you have already caught.

Not shown: roaming Pokémon, mass outbreaks and Feebas spots.

## Installation

Download `zone_radar_gen2-2.1.1.zip` from the [Releases](https://github.com/zingamau-dev/zone_radar_gen2/releases) page, then in the game:

**Launcher → MODS → Import mod .zip**, or in a running game
**START → MODS → Import mod .zip**.

Because this mod includes its GitHub repository in the manifest, the launcher will keep it up to date automatically. When a new version is published, you can install it directly from the launcher's **Find mods** tab without having to manually download files again.