/**
 * The lists camera_search may read.
 *
 * The model names a kind from a fixed list and this maps it to one of the game's own global lists. The world is never
 * searched, and no text from the model is turned into a type or a reference.
 */

/**
 * Returns the things to look at for the kind, as a list the search may change: a copy of the game's list, or of several joined.
 * Each entry may be a datum that stands for an atom (a component, an implant, an organ); ai_api_search_resolve() finds the atom.
 * Returns null if the kind is not one of AI_API_SEARCH_KINDS. For machine, machine_word picks a type from AI_API_SEARCH_MACHINE_TYPES.
 */
/proc/ai_api_search_source(kind, machine_word)
	switch(kind)
		if(AI_API_SEARCH_KIND_HUMAN)
			return GLOB.human_list.Copy()
		if(AI_API_SEARCH_KIND_MOB)
			return GLOB.mob_living_list.Copy()
		if(AI_API_SEARCH_KIND_CARBON)
			return GLOB.carbon_list.Copy()
		if(AI_API_SEARCH_KIND_ANIMAL)
			return ai_api_search_animals()
		if(AI_API_SEARCH_KIND_CORPSE)
			return GLOB.dead_mob_list.Copy()
		if(AI_API_SEARCH_KIND_SILICON)
			return GLOB.silicon_mobs.Copy()
		if(AI_API_SEARCH_KIND_CYBORG)
			return GLOB.cyborg_list.Copy()
		if(AI_API_SEARCH_KIND_AI)
			return GLOB.ai_list.Copy()
		if(AI_API_SEARCH_KIND_PAI)
			return GLOB.pai_list.Copy()
		if(AI_API_SEARCH_KIND_DRONE)
			return GLOB.drones_list.Copy()
		if(AI_API_SEARCH_KIND_MECH)
			return GLOB.mechas_list.Copy()
		if(AI_API_SEARCH_KIND_BOT)
			return GLOB.bots_list.Copy()
		if(AI_API_SEARCH_KIND_MACHINE)
			var/list/machine_types = AI_API_SEARCH_MACHINE_TYPES
			var/machine_type = machine_types[machine_word]
			return machine_type ? SSmachines.get_machines_by_type_and_subtypes(machine_type) : SSmachines.get_all_machines()
		if(AI_API_SEARCH_KIND_ITEM_OF_INTEREST)
			return ai_api_search_points_of_interest()
		if(AI_API_SEARCH_KIND_NUKE_DISK)
			return SSpoints_of_interest.real_nuclear_disks.Copy()
		if(AI_API_SEARCH_KIND_BLOB)
			return GLOB.blobs | GLOB.blob_cores | GLOB.blob_nodes
		if(AI_API_SEARCH_KIND_CLOCKWORK)
			return GLOB.clockwork_marauders | GLOB.clockwork_slabs
		if(AI_API_SEARCH_KIND_SPIDER)
			return GLOB.spidermobs.Copy()
		if(AI_API_SEARCH_KIND_MIMITE)
			return GLOB.all_mimites.Copy()
		if(AI_API_SEARCH_KIND_ZOMBIE)
			return GLOB.zombie_infection_list.Copy()
		if(AI_API_SEARCH_KIND_SINGULARITY)
			return GLOB.singularities.Copy()
		if(AI_API_SEARCH_KIND_METEOR)
			return GLOB.meteor_list.Copy()
		if(AI_API_SEARCH_KIND_JAMMER)
			return GLOB.active_jammers.Copy()
		if(AI_API_SEARCH_KIND_PORTAL)
			return GLOB.portals.Copy()
		if(AI_API_SEARCH_KIND_SPAWNER)
			return ai_api_search_spawners()
		if(AI_API_SEARCH_KIND_IMPLANT)
			return GLOB.tracked_implants | GLOB.tracked_chem_implants
		if(AI_API_SEARCH_KIND_RCD)
			return GLOB.rcd_list.Copy()
		if(AI_API_SEARCH_KIND_JANITOR)
			return GLOB.janitor_devices.Copy()
		if(AI_API_SEARCH_KIND_INTERCOM)
			return GLOB.intercoms_list.Copy()
		if(AI_API_SEARCH_KIND_BEACON)
			return GLOB.navbeacons.Copy()
	return null

/// Returns the atom an entry of a source list stands for, or null: the entry itself if it is a movable atom, the parent of a component, the carrier of an implant or an infection organ.
/proc/ai_api_search_resolve(entry)
	if(istype(entry, /datum/component))
		var/datum/component/part = entry
		return istype(part.parent, /atom/movable) ? part.parent : null
	if(istype(entry, /obj/item/implant))
		var/obj/item/implant/implant = entry
		return implant.imp_in
	if(istype(entry, /obj/item/organ))
		var/obj/item/organ/organ = entry
		return organ.owner
	if(istype(entry, /atom/movable))
		return entry
	return null

/// Returns the simple and basic animals, from the four lists the game keeps by how active they are.
/proc/ai_api_search_animals()
	var/list/animals = list()
	for(var/list/by_status as anything in GLOB.simple_animals)
		animals += by_status
	return animals

/// Returns the objects the game lists as ghost role spawners. Entries that are polls and not objects are left out.
/proc/ai_api_search_spawners()
	var/list/spawners = list()
	for(var/group in GLOB.mob_spawners)
		for(var/datum/entry as anything in GLOB.mob_spawners[group])
			if(isobj(entry))
				spawners += entry
	return spawners

/// Returns the things that are points of interest and not mobs: the nuke disk and the like.
/proc/ai_api_search_points_of_interest()
	var/list/things = list()
	for(var/datum/point_of_interest/poi as anything in SSpoints_of_interest.other_points_of_interest)
		if(!QDELETED(poi.target))
			things += poi.target
	return things

/// Returns a readable list of every kind with what it searches, for an error.
/proc/ai_api_search_kind_help()
	var/list/labels = AI_API_SEARCH_KIND_LABELS
	var/list/lines = list()
	for(var/kind in labels)
		lines += "[kind] ([labels[kind]])"
	return lines.Join("; ")

/// Returns the kind a search uses when none was given: people when it looks for equipment, else any creature.
/proc/ai_api_search_default_kind(has_equipment)
	return has_equipment ? AI_API_SEARCH_KIND_HUMAN : AI_API_SEARCH_KIND_MOB

/// Returns the lowercase alternatives of a "a|b|c" text as a list, at most AI_API_SEARCH_MAX_TERMS, each cleaned like a name. Empty if there are none.
/proc/ai_api_search_terms(text)
	var/list/terms = list()
	if(!istext(text))
		return terms
	for(var/piece in splittext(text, AI_API_SEARCH_TERM_SEPARATOR))
		var/term = ai_api_name_key(piece)
		if(length(term) && length(terms) < AI_API_SEARCH_MAX_TERMS)
			terms += term
	return terms

/// Returns TRUE if the name contains any of the terms, or if there are no terms.
/proc/ai_api_search_name_has_term(name, list/terms)
	if(!length(terms))
		return TRUE
	var/key = ai_api_name_key(name)
	for(var/term in terms)
		if(findtext(key, term))
			return TRUE
	return FALSE
