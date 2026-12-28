# ASCEND asset credits

Include these credits with each distributed client and retain the original license files when working on the project.

## Level 02

This work is based on "CC0 - Keypad Door Lock" (https://sketchfab.com/3d-models/cc0-keypad-door-lock-b722a6496ab344d78e74bf64be6c8eb8) by plaggy (https://sketchfab.com/plaggy) licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/)

The supplied license requires attribution despite the model title. ASCEND scales and mounts the keypad and adds interactive buttons, a display and game logic.

* Surgical Wing props — Assets by Tri Hard Studio (tri-hard-studio.itch.io). Six models used under the supplied game license. Packaged games are allowed. Keep raw and modified assets private and out of Git.
* Scary monster — Mint (mint.gg), with Mesh2Motion animation credits. The GLB carries CC0 metadata.
* Tiles133B and PaintedPlaster014 — 2K surfaces from the supplied texture sets. Keep the IDs for provenance. The ZIPs did not include separate licenses.
* The supplied Abandoned Hospital media kit from Jericowalang contains promotional images and documentation. No images from that kit are used in the game. The full Blender/Godot asset archive was absent. The floor uses an original layout, existing project furniture and the surgical props.

See `levels/ASCEND_Level_02/licenses/` for the supplied notices.

## Level 03

* Modular SciFi MegaKit Standard by Quaternius and Lab Assets by MilkAndBanana — CC0 per the supplied licenses in `levels/ASCEND_Level_03/licenses/`.
* Slime Enemy by Quaternius — local GLB with ASCEND material, deformation and animation adjustments. The download had no accompanying license file. Keep the source out of Git and confirm its distribution terms before a public release.
* Concrete034 and DiamondPlate002 — 2K surfaces from the supplied texture sets. Confirm the original texture sources and terms for both floors before publishing.

Retain the existing Intro and office notices, including the license in the industrial model directory. This file covers the new floor imports.

## Client source setup after a fresh clone

The current development machine has the models installed. Each developer rebuilding a client needs their own licensed downloads. With Godot closed, run `./tools/restore_local_art.ps1` from PowerShell in the project root. It reads only the two local downloads below and skips existing files. Reopen Godot and wait for import before running or exporting. No source downloads are needed by players using the packaged client or by the Pi.

* From `Downloads/ASCEND_Level_02/psx-location-surgery-lite-lite.zip`, copy the six `surgery_prop_*_01.glb` files for bed, lamp, mayo, optable, scrubsink and tray from `surgery-lite/Props/GLB/` to `levels/ASCEND_Level_02/models/surgery/`.
* Copy `Downloads/ASCEND_Level_03/Slime Enemy by Quaternius - eSLKTsbl7F.glb` as `levels/ASCEND_Level_03/monsters/local/Slime.glb`.

Both destination folders and their generated import metadata are ignored by Git.
