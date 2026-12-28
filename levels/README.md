# ASCEND floors and visual handoff

Open `project.godot` with Godot 4.8 stable. On a fresh checkout first follow [local art setup and credits](CREDITS.md). F5 opens the menu. Choose Singleplayer or connect to a dedicated server, create or join a room, ready up and start. For development select one of these scenes and press F6. Direct entry bypasses equipment carried from a previous floor.

| Folder | Entry scene | Route |
| --- | --- | --- |
| ASCEND_Intro | scenes/intro.tscn | Find a flashlight on the approach and enter the tower elevator. |
| ASCEND_Level_01 | scenes/main.tscn | Recover three fuses, restore the circuits and return to the lift. |
| ASCEND_Level_02 | scenes/hospital.tscn | Check the ward, operating theatre and isolation. Read the tags in chart order. At Security use E on each keypad button, then the confirm arrow. C clears the display. |
| ASCEND_Level_03 | scenes/laboratory.tscn | Work from Security to Chemical and Containment. Use the incident reports to isolate the return, purge the chambers and release lockdown at Control. Reach the north elevator together. |
| ASCEND_Level_04 | scenes/quarantine.tscn | Restore security power, disable lockdown and start evacuation. Use E twice to open a locker and enter. Use E to leave a locker or a surveillance console. Space cycles camera feeds. |
| ASCEND_Level_05 | scenes/machine.tscn | Isolate the workshop, start auxiliary power and follow the coolant markings upstairs. Reroute the system and arm the emergency lift. |

Use E to interact, F for a collected light and hold Tab on the upper floors to review shared documents. Close doors and break sight lines. Sprinting carries farther than footsteps. The slime can travel through ducts and briefly slow you with fresh trails. A focused beam buys a short window to escape. On capture or the temporary ending press R to retry the floor. In co-op everyone still connected votes. F10 disconnects. To resume, reconnect from the same running client and use Resume session while another crew member is still playing.

Each level owns its scenes, models, textures, monsters, animations, items, scripts and licenses. Embedded animation clips stay in their GLB. The office industrial props are also reused upstairs. Reusable scenes, player equipment, movement, audio, transition logic, UI and session code live in `shared/`. The campaign order is in `shared/coop/session.gd`. Server simulation and snapshots are in `shared/coop/round.gd`. See [deployment and testing](../deploy/README.md).

## Blender replacements

1. Work in metres. Apply transforms, export a GLB with embedded textures, and put it under the appropriate floor's models or monsters folder. Use a Node3D wrapper scene for alignment or multiple meshes. Exclude cameras, collision generators, controllers and duplicate gameplay nodes from visual assets.
2. Keep the gameplay root, collision, action names, markers and network paths intact. Save a separate wrapper instead of editing an imported scene. Attach it through the Inspector as below.
3. Run F6. Check visible collision shapes, interact from both sides of doors and test clearance for a crouching player and the hunter. A footprint change requires changing the matching collision in the layout too. Re-export both builds after changes and repeat the route tests.

| Visual | Assignment |
| --- | --- |
| Intro tower | In `ASCEND_Intro/scenes/intro_city.tscn`, change MainTowerSlot → Model. Align to temporary_tower.tscn. Preserve Footprint, entrance, lights and lift. |
| Office | Use [office handoff](ASCEND_Level_01/scenes/README.md) for individual layout, doors, equipment, monster and lift dimensions. |
| Hospital or lab shell | Select the floor root and set Shell Visual. The floor is built when play starts. This hides the generated structural surfaces while retaining their box colliders, trims, signs and functional modules. Align to floor Y = 0, ceiling Y = 3.5, X = ±18 and Z = ±24. Keep lift openings centred on X = 0. See shell() in shared/scripts/interior.gd. |
| Furniture | Add a String → PackedScene entry in the floor root's Replacements dictionary. Use the exact prop key in hospital.gd or laboratory.gd, e.g. `surgery_bed`, `lab/machine_microscope` or `kit/Prop_Computer`. The client fits the mesh to the existing bounds. Preserve proportions for best results. The server retains the original obstacle. |
| Doors | In Replacements use West0, East0, West1, East1, West2 or East2 for hall doors at Z = 16, 0, −16. Hall partitions are at X = ±2.2 in hospital and ±3.5 in lab. W8, E8, W-8 and E-8 are service doors at X = ±13. Match the 1.6 × 2.4 × 0.13 m sliding leaf. Keep its pocket clear. |
| Files, cards and keypad | Use Ward, Theatre, Isolation, Blue, Amber or Black in Replacements. Bottom-centre the model in metres. File width/depth is 0.35 × 0.43 and card width/depth is 0.24 × 0.16. Use `lock` for the keypad housing. Retain the interactive grid and labels. |
| Creatures | Open the level's monsters/hunter.tscn. Set Appearance to the new GLB path or override Model with a wrapper. Face +Z, feet at origin. Adjust VisualSlot scale and map Idle, Walk, Run and Bite to in-place clips on the first AnimationPlayer. Keep Hunter, Collision and Agent. The lab applies its slime shader to the visual meshes. |
| Elevator | In shared/scenes/elevator.tscn select Cabin and set Interior, Left Panel, Right Panel and the three alignment transforms. Use centre pivots for the two moving leaves and omit them from the interior GLB. Keep collision overrides and Arrival separate. |
| Flashlight | In shared/scenes/flashlight_pickup.tscn replace Housing and Button visuals under Flashlight or add a wrapper there and hide just those two meshes. Retain Flashlight, Beam, Switch, Interaction and the pickup shape. |

If adding new gameplay dependencies, include them in the Pi preset and the server verification list. Client-only art can use the existing visual loaders. Check case exactly on Linux. Keep art sources out of Git whenever the terms prohibit distributing raw files.
