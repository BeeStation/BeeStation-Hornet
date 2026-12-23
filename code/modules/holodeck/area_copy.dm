///List of all vars that will not be copied over when using DuplicateObject()
GLOBAL_LIST_INIT(duplicate_forbidden_vars, list(
	// these are grandfathered in, i'm too afraid to remove them
	"area", // unknown (possibly /obj/machinery/power/apc?)
	"group", // unknown

	nameof(/datum::_active_timers),
	nameof(/datum::_datum_components),
	nameof(/datum::_listen_lookup),
	nameof(/datum::_signal_procs),
	nameof(/datum::_status_traits),
	nameof(/datum::cooldowns),
	nameof(/datum::parent_type),
	nameof(/datum::tag),
	nameof(/datum::tgui_shared_states),
	nameof(/datum::type),
	nameof(/datum::vars),
	nameof(/datum/mind::quirks),
	nameof(/datum/component::parent),

	nameof(/atom::active_hud_list),
	nameof(/atom::appearance),
	nameof(/atom::contents),
	nameof(/atom::hud_list),
	nameof(/atom::loc),
	nameof(/atom::managed_overlays),
	nameof(/atom::managed_vis_overlays),
	nameof(/atom::overlays),
	nameof(/atom::pixloc),
	nameof(/atom::reagents),
	nameof(/atom::verbs),
	nameof(/atom::x),
	nameof(/atom::y),
	nameof(/atom::z),

	nameof(/turf::atmos_adjacent_turfs),

	nameof(/atom/movable::important_recursive_contents),
	nameof(/atom/movable::locs),

	nameof(/mob/living::status_effects),
	nameof(/mob::actions),
	nameof(/mob::ckey),
	nameof(/mob::computer_id),
	nameof(/mob::held_items),
	nameof(/mob::key),
	nameof(/mob::lastKnownIP),
	nameof(/mob::stat),

	nameof(/mob/living::implants),
	nameof(/mob/living::status_effects),

	nameof(/mob/living/carbon::bodyparts),
	nameof(/mob/living/carbon::hand_bodyparts),
	nameof(/mob/living/carbon::internal_organs_slot),
	nameof(/mob/living/carbon::internal_organs_slot),
	nameof(/mob/living/carbon::overlays_standing),
	nameof(/mob/living/simple_animal::AIStatus),
))

/proc/DuplicateObject(atom/original, perfectcopy = TRUE, sameloc, atom/newloc = null, nerf, holoitem)
	RETURN_TYPE(original.type)
	if(!original)
		return
	var/atom/O

	if(sameloc)
		O = new original.type(original.loc)
	else
		O = new original.type(newloc)

	if(perfectcopy && O && original)
		for(var/var_name, var_value in original.vars - GLOB.duplicate_forbidden_vars)
			if(islist(var_value))
				var/list/L = var_value
				O.vars[var_name] = L.Copy()
			else if(isdatum(var_value) || ismob(var_value))
				continue	// this would reference the original's object, that will break when it is used or deleted.
			else
				O.vars[var_name] = var_value

	if(isobj(O))
		var/obj/N = O
		if(holoitem)
			N.resistance_flags = LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF // holoitems do not burn

		if(nerf && isitem(O))
			var/obj/item/I = O
			I.damtype = STAMINA // thou shalt not

		N.update_icon()
		if(ismachinery(O))
			var/obj/machinery/M = O
			M.power_change()
			if(istype(O, /obj/machinery/button))
				var/obj/machinery/button/B = O
				B.setup_device()

	if(holoitem)
		O.flags_1 |= HOLOGRAM_1
		for(var/atom/thing in O)
			thing.flags_1 |= HOLOGRAM_1
		if(ismachinery(O))
			var/obj/machinery/M = O
			for(var/atom/contained_atom in M.component_parts)
				contained_atom.flags_1 |= HOLOGRAM_1
			if(M.circuit)
				M.circuit.flags_1 |= HOLOGRAM_1

	if(ismob(O)) //Overlays are carried over despite disallowing them, if a fix is found remove this.
		var/mob/M = O
		M.cut_overlays()
		M.regenerate_icons()
	return O


/area/proc/copy_contents_to(area/A , platingRequired = 0, nerf_weapons = 0 )
	//Takes: Area. Optional: If it should copy to areas that don't have plating
	//Returns: Nothing.
	//Notes: Attempts to move the contents of one area to another area.
	//       Movement based on lower left corner. Tiles that do not fit
	//		 into the new area will not be moved.

	if(!A || !src)
		return 0

	var/list/turfs_src = get_area_turfs(src.type)
	var/list/turfs_trg = get_area_turfs(A.type)

	var/src_min_x = 99999
	var/src_min_y = 99999
	var/list/refined_src = new/list()

	for (var/turf/T in turfs_src)
		src_min_x = min(src_min_x,T.x)
		src_min_y = min(src_min_y,T.y)
	for (var/turf/T in turfs_src)
		refined_src[T] = "[T.x - src_min_x].[T.y - src_min_y]"

	var/trg_min_x = 99999
	var/trg_min_y = 99999
	var/list/refined_trg = new/list()

	for (var/turf/T in turfs_trg)
		trg_min_x = min(trg_min_x,T.x)
		trg_min_y = min(trg_min_y,T.y)
	for (var/turf/T in turfs_trg)
		refined_trg["[T.x - trg_min_x].[T.y - trg_min_y]"] = T

	var/list/toupdate = new/list()

	var/copiedobjs = list()

	for (var/turf/T in refined_src)
		var/coordstring = refined_src[T]
		var/turf/B = refined_trg[coordstring]
		if(!istype(B))
			continue

		if(platingRequired)
			if(isspaceturf(B))
				continue

		var/old_dir1 = T.dir
		var/old_icon_state1 = T.icon_state
		var/old_icon1 = T.icon

		B = B.ChangeTurf(T.type)
		B.setDir(old_dir1)
		B.icon = old_icon1
		B.icon_state = old_icon_state1

		for(var/obj/O in T)
			var/obj/O2 = DuplicateObject(O , perfectcopy=TRUE, newloc = B, nerf=nerf_weapons, holoitem=TRUE)
			if(!O2)
				continue
			copiedobjs += O2.GetAllContents()

		for(var/mob/M in T)
			if(iscameramob(M))
				continue // If we need to check for more mobs, I'll add a variable
			var/mob/SM = DuplicateObject(M , perfectcopy=TRUE, newloc = B, holoitem=TRUE)
			copiedobjs += SM.GetAllContents()

		for(var/V in T.vars - GLOB.duplicate_forbidden_vars)
			if(V == "air")
				var/turf/open/O1 = B
				var/turf/open/O2 = T
				O1.air.copy_from(O2.return_air())
				continue
			B.vars[V] = T.vars[V]
		toupdate += B

	if(toupdate.len)
		for(var/turf/T1 in toupdate)
			CALCULATE_ADJACENT_TURFS(T1, KILL_EXCITED)

	return copiedobjs
