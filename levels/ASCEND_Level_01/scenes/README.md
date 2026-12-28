# ASCEND · 01 / Operations

F5 opens the main menu. Singleplayer starts the city. F6 on `res://levels/ASCEND_Level_01/scenes/main.tscn` starts the same office at the arrival marker. The flashlight on the case is available if you did not bring one. Use E on a door or its luminous switch. Crouch to move quietly. Break line of sight behind full-height shelving and close doors when clear. The hunter can open them. R retries after capture. The powered elevator leads to Level 02.

## Art handoff

Export in metres, apply transforms and keep gameplay collision, cameras and lights out of the art GLB. Import into a new folder such as `res://shared/assets/custom/`. Keep the old source files. A wrapper scene with a Node3D root works for multi-part models. Use the Inspector to drag a GLB, GLTF or wrapper scene into a Model field. Save and reopen the scene or run F6 to verify.

| Replace | Edit | Alignment and collision |
| --- | --- | --- |
| Desks, computers, storage and other props | Open `layout.tscn`, select an instance under its room and change Model. Multi-select matching instances to change a family. | Size is width, height and depth. The pivot is bottom centre. Fit Model normalizes visible mesh bounds. Disable it for native dimensions. Adjust Offset, Angles in degrees and Stretch. Collision Size defaults to Size when zero. Collision Offset moves just the box. Decor instances are visual only. |
| Walls, floor, ceiling | Select the module under Structure. Set Model, or leave it empty and use Finish for textured geometry. | Keep the wall thickness and doorway clearances. Only the solid boxes contribute to navigation. Floor surface is at local Y = 0, world Y = 0.25. Ceiling starts at 3.32 m. |
| Office doors | Open `res://shared/scenes/door.tscn`, select Leaf, change Model. | Use a single 1.6 × 2.4 × 0.13 m sliding leaf. Keep the switch, Interaction and collision. The leaf slides 1.68 m along local +X into a 0.24 m wall. |
| Pickups and board | Under Records, Offices and Storage select the Fuse instances. Under Maintenance select Switchboard. Keep the existing node names and Interaction child. | Set Model and collision as for furniture. For the installed cartridges edit `cartridge.tscn` with a centred horizontal model 0.26 m long. The board faces local +Z. |
| Monster | Open `monster.tscn`. Set Model on Hunter and map Idle, Walk, Run and Bite to exact AnimationPlayer names including library prefixes. | Use in-place clips, feet at origin, facing local +Z. Reset VisualSlot scale from 0.26 to 1 for a metre-scale export. Align with the slot transform. Edit Collision capsule, Agent and the bake dimensions in floor.gd together for a larger creature. The temporary shader applies only to ZombieSmooth. |
| Lift | Open `res://shared/scenes/elevator.tscn`. On Cabin assign Interior, Left Panel and Right Panel. For a single exported GLB, make three visual wrapper scenes with only the corresponding parts visible. | Origin at the landing centre, +Z outwards. Static cabin extends 3.2 m into −Z with 3.6 m outside width. Omit moving panels from Interior. Each leaf is 1.39 × 2.8 m with a centre pivot. Use the three Transform fields for alignment. Collision Overrides takes AABB values in cabin space keyed by LeftJamb, LeftWall, RightJamb, RightWall, Rear, Floor or Ceiling. Leaf collision is on Left and Right. Keep Arrival, Motor, call panel and scripts. |

The office rebuilds its navigation mesh from solid boxes on entry. Doors are traversable in the route planner and physical in the world. The AI operates them when close. After moving props, check door pockets and the clearance to all three pickups with visible collision shapes enabled.

## Progression and tests

The office uses the player's inventory and `objective.gd` to support partial deposits. The monster parameters and patrol points are on Hunter. Main’s Elevator now points at the hospital and its ArrivalLift/Arrival marker. Keep it aligned with the co-op floor list. Future floors need one player and the named spawn marker.

Run with a graphical Godot 4.8 binary from the project directory, keeping the mouse captured. The office check uses a known route with timed waits for the patrol, so adjust its waypoints when changing the layout or balance.

```
godot --fixed-fps 60 --disable-vsync --script tools/check_elevator.gd
godot --fixed-fps 60 --disable-vsync --script tools/check_office.gd
```
