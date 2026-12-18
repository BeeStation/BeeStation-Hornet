/// Shared code of look and examine: what the eye can see, and names for it.
/datum/ai_api_tool/awareness/sight

/// Returns the scan of what the viewer sees and the labelled things in it, as list(scan, labelled). Mobs come before objects, nearest first.
/datum/ai_api_tool/awareness/sight/proc/see(mob/living/silicon/viewer)
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	scan.scan(viewer)
	return list(scan, scan.label(scan.mobs + scan.objects))

/// Describes what the eye sees.
/datum/ai_api_tool/awareness/sight/look
	name = "look"
	description = "Describe what your eye can see right now through the cameras: creatures with their state, notable machines, open doors, fire and plasma. Nearest first. Use examine for details."

/datum/ai_api_tool/awareness/sight/look/build_input_schema()
	return make_schema(list("range" = number_property("How many tiles around the eye to look. Default [AI_API_AWARE_LOOK_DEFAULT_RANGE].", 1, AI_API_AWARE_LOOK_MAX_RANGE)))

/datum/ai_api_tool/awareness/sight/look/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	var/range = round(get_number_arg(input, "range", 1, AI_API_AWARE_LOOK_MAX_RANGE) || AI_API_AWARE_LOOK_DEFAULT_RANGE)
	var/list/seen = see(viewer)
	var/datum/ai_api_scan/scan = seen[1]
	var/list/labelled = seen[2]
	var/list/lines = list("[location_prefix] [get_eye_area_name(viewer)].")
	var/mob_count = 0
	var/object_count = 0
	for(var/label in labelled)
		var/atom/thing = labelled[label]
		if(get_dist(scan.center, thing) > range)
			continue
		if(isliving(thing))
			if(mob_count++ < AI_API_AWARE_MAX_LOOK_MOBS)
				lines += describe_mob(scan.center, label, thing)
		else if(object_count++ < AI_API_AWARE_MAX_LOOK_OBJECTS)
			lines += "[label] [describe_position(scan.center, thing)]"
	if(mob_count > AI_API_AWARE_MAX_LOOK_MOBS)
		lines += "...and [mob_count - AI_API_AWARE_MAX_LOOK_MOBS] more creatures."
	if(object_count > AI_API_AWARE_MAX_LOOK_OBJECTS)
		lines += "...and [object_count - AI_API_AWARE_MAX_LOOK_OBJECTS] more objects."
	if(scan.fire_tiles)
		lines += "FIRE visible on [scan.fire_tiles] tiles."
	if(scan.plasma_tiles)
		lines += "PLASMA gas visible on [scan.plasma_tiles] tiles."
	if(length(lines) == 1)
		lines += "Nothing notable in view."
	return success(lines.Join("\n"))

/// Returns the line about one creature: label, job, state and where it is.
/datum/ai_api_tool/awareness/sight/look/proc/describe_mob(turf/center, label, mob/living/creature)
	var/list/details = list()
	var/job = get_apparent_job(creature)
	if(job)
		details += job
	details += get_state_text(creature)
	return "[label] ([details.Join(", ")]) [describe_position(center, creature)]"

/// Returns the job on the ID the creature wears in plain sight, or null.
/datum/ai_api_tool/awareness/sight/look/proc/get_apparent_job(mob/living/creature)
	if(!ishuman(creature))
		return null
	var/mob/living/carbon/human/person = creature
	var/obj/item/card/id/id_card = person.wear_id?.GetID()
	return id_card?.get_assignment()

/// Returns whether the creature is dead, down or visibly hurt.
/datum/ai_api_tool/awareness/sight/look/proc/get_state_text(mob/living/creature)
	if(creature.stat == DEAD)
		return "dead"
	var/list/states = list()
	if(creature.stat != CONSCIOUS)
		states += "unconscious"
	else
		states += (creature.body_position == LYING_DOWN) ? "lying down" : "standing"
	var/lost_fraction = creature.maxHealth ? (creature.maxHealth - creature.health) / creature.maxHealth : 0
	if(lost_fraction >= AI_API_AWARE_BADLY_HURT_FRACTION)
		states += "badly injured"
	else if(lost_fraction >= AI_API_AWARE_HURT_FRACTION)
		states += "injured"
	return states.Join(", ")

/// Returns where a thing is relative to the eye.
/datum/ai_api_tool/awareness/sight/look/proc/describe_position(turf/center, atom/thing)
	var/distance = get_dist(center, thing)
	if(!distance)
		return "at the eye"
	return "[distance] tile[distance == 1 ? "" : "s"] [dir2text(get_dir(center, thing))]"

/// Gives the normal examine text of something the eye can see.
/datum/ai_api_tool/awareness/sight/examine
	name = "examine"
	description = "Examine a creature or object the eye can see, using its name from look or search_view. Gives the normal examine text."

/datum/ai_api_tool/awareness/sight/examine/build_input_schema()
	return make_schema(list("name" = text_property("Name as shown by look, matched exactly or by a unique start of the name.", AI_API_AWARE_MAX_QUERY_LENGTH)), list("name"))

/datum/ai_api_tool/awareness/sight/examine/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/viewer = get_viewer(brain)
	if(!viewer)
		return error(missing_body_text)
	var/problem = get_problem(viewer)
	if(problem)
		return error(problem)
	var/query = get_text_arg(input, "name", AI_API_AWARE_MAX_QUERY_LENGTH)
	if(!query)
		return error("No name was given. Set name to a name shown by look or search_view.")
	var/list/labelled = see(viewer)[2]
	var/list/matches = find_matches(assoc_to_keys(labelled), query)
	if(!length(matches))
		// Not a look name: try the wider set search_view names things from.
		var/datum/ai_api_scan/wide_scan = viewer.ai_api_new_scan()
		labelled = wide_scan.label(wide_scan.collect_all(viewer, AI_API_AWARE_SEARCH_MAX_RANGE))
		matches = find_matches(assoc_to_keys(labelled), query)
	if(!length(matches))
		return error("Nothing called \"[query]\" is in view of your cameras. Call look or search_view for exact names, or move your eye with camera_goto.")
	if(length(matches) > 1)
		return error("\"[query]\" matches several things: [describe_candidates(matches)]. Use a longer or exact name.")
	var/atom/thing = labelled[matches[1]]
	var/text = strip_markup(jointext(thing.examine(viewer), "\n"))
	return success(copytext(text, 1, AI_API_AWARE_MAX_EXAMINE_LENGTH + 1))
