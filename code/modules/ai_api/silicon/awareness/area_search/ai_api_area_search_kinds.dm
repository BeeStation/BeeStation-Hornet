// Which things an area_search counts, and which containers it may look into.

/// Returns TRUE if the thing is one of the kind's types or a subtype of one. Effects (decals, lights, sparks) never count, even for kind any.
/proc/ai_api_area_search_is_kind(obj/thing, list/kind_types)
	if(istype(thing, /obj/effect))
		return FALSE
	for(var/type_path in kind_types)
		if(istype(thing, type_path))
			return TRUE
	return FALSE

/// Returns TRUE if the thing is closed storage anyone may open: a closet or crate that is shut, unlocked and unwelded, or a storage item that is not locked. Never a creature.
/proc/ai_api_area_search_is_open_container(obj/thing)
	var/obj/structure/closet/closet = thing
	if(istype(closet))
		return !closet.opened && !closet.locked && !closet.welded
	var/obj/item/storage/storage_item = thing
	if(!istype(storage_item) || !storage_item.atom_storage)
		return FALSE
	return !storage_item.atom_storage.locked

/// Returns the pressure a tank or canister shows, as text like "101 kPa", or null for anything else.
/proc/ai_api_area_search_pressure_text(obj/thing)
	var/datum/gas_mixture/mixture
	var/obj/item/tank/tank = thing
	var/obj/machinery/portable_atmospherics/canister/canister = thing
	if(istype(tank))
		mixture = tank.air_contents
	else if(istype(canister))
		mixture = canister.air_contents
	return mixture ? "[round(mixture.return_pressure())] kPa" : null
