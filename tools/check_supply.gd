extends SceneTree
# Run with --headless --script ... -- --server --config <unused loopback port>
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failures += 1

func run():
	var net = root.get_node("Coop")
	for size in range(1,5):
		net.party.clear()
		for j in size: net.party[2+j] = ["Slot",true]
		for index in net.FLOORS.size():
			var carried := {}
			if index:
				for id in net.party: carried[id] = id%2==0
			if not net.mount(index,carried):
				quit(1)
				return
			var w = net.world
			var spots := []
			for actor in w.actors.values():
				for other in spots: check(actor.global_position.distance_to(other)>.7,"Overlap")
				spots.append(actor.global_position)
			check(spots.size()==size and not root.get_camera_3d(),"Server roles")
			check(w.supply_ids().size()==(size if not index else 0),"Lamp count")
			print("Players ",size," floor ",index," free ",w.supply_ids().size()," held ",w.lamps.size())
			if not index:
				var pos := []
				for j in size:
					var item = w.slots[j].get_parent().get_node("FlashlightPickup"+(str(j) if j else ""))
					var at = item.position
					for marker in pos: check(at.distance_to(marker)>.14,"Placement overlap")
					check(absf(at.y-.04125)<.002,"Surface")
					pos.append(at)
				await physics_frame
				await physics_frame
				for j in size:
					var player = w.actors[2+j]
					var v: Vector3 = pos[j]-player.global_position
					if v.length()>2.: player.global_position.z = 64.
					v = pos[j]-player.global_position
					var aim := Vector2(atan2(-v.x,-v.z),atan2(v.y-player.eye_height,Vector2(v.x,v.z).length()-.19))
					w.running = true
					w.aim(player,aim)
					var a = player.aimed_action()
					check(a!=null,"Missing pickup ray")
					if a:
						a.interact(player)
						check(not a.can_interact(player),"Double pickup")
						check(player.equipment.current!=null,"Ownership")
						if j+1<size:
							check(not w.slots[j+1].get_parent().get_node("FlashlightPickup"+str(j+1)+"/Interaction").can_interact(player),"Double ownership")
					w.running = false
				check(w.supply_ids().is_empty(),"Unexpected floor lamps")
			else:
				for actor in w.actors.values(): check(actor.equipment.current!=null,"Carry")
			net.clear_world()
			await process_frame
	net.party.clear()
	print("Supply failures ",failures)
	quit(failures)

