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

The current development machine has the models installed. Each developer rebuilding a client needs their own licensed downloads. With Godot closed, run `./tools/restore_local_art.ps1` from PowerShell in the project root. It reads the original local downloads and skips existing files. Reopen Godot and wait for import before running or exporting. No source downloads are needed by players using the packaged client or by the Pi.

* From `Downloads/ASCEND_Level_02/psx-location-surgery-lite-lite.zip`, copy the six `surgery_prop_*_01.glb` files for bed, lamp, mayo, optable, scrubsink and tray from `surgery-lite/Props/GLB/` to `levels/ASCEND_Level_02/models/surgery/`.
* Copy `Downloads/ASCEND_Level_03/Slime Enemy by Quaternius - eSLKTsbl7F.glb` as `levels/ASCEND_Level_03/monsters/local/Slime.glb`.

The local art folders and their generated import metadata are ignored by Git.

## Quarantine, Machine Sector and shared dressing

- Tevy (https://tevy.dev), CC0 1.0 as credited in each GLB. The locker bank, louvred wall vent and sci-fi corridor door use the original meshes and textures decoded from Meshopt, quantized attributes and Basis Universal into standard glTF.
- Quarantine alien supplied with the project, from ASCEND_Level_04/alien2low_poly.glb. Static model with runtime surface and movement effects. Security Camera by J-Toastie, supplied as Security Camera by J-Toastie - a6J7IDufQP.glb.
- Animated Mech Pack, George, supplied in ASCEND_Level_05/glTF-20261228T141947Z-1-001.zip. Includes the original rig, texture and clips. Run tools/restore_local_art.ps1 after checkout with the same local downloads available. Neither the alien nor the camera nor George is redistributed as a source file by Git. Retain the original permission records for all local art before public distribution.
- Metal025, Concrete043D and SurfaceImperfections018 from the supplied 2K JPG packages. Modular pipes, electrical cables, overhead crane, portable generator, power box, barrel, cardboard box and trash bag from the supplied 2K glTF packages. Original download archives remain intact.
- The supplied PSX Industrial Props CC0 library is already present in the office directory. Its license applies to reused models on all floors.

## Phase 04

- First Aid Kit by Quaternius, Hp80p6148W. Walkie talkie by Poly by Google, aYdn7ZZaYqa. Supplied GLBs with ASCEND material, label and geometry adaptations. Original sources remain local. No standalone model license accompanied these two downloads. Confirm their redistribution terms before public release.
- Lo-Fi Horror SFX by the2000demon, CC0 1.0, https://the2000demon.itch.io. See LoFi-license.txt.
- FilmCow Recorded SFX and FilmCow Designed SFX, used as effects in ASCEND under the supplied license. Recorded clips are clicky button 1, door knock 1, metal hit 1, pipe backup 1 and velcro 1. Designed clips are big distant thump 1 and sci fi click 1. No standalone redistribution of these sounds. See FilmCow-license.pdf.
- ASCEND logo and intro timing reference supplied by the team. The Godot reveal uses the logo geometry, live type and particles. No reference video soundtrack is included.
- Wear materials reuse Concrete043D and SurfaceImperfections018 from the project. Run tools/restore_local_art.ps1 with the original local downloads available before importing a fresh checkout.
