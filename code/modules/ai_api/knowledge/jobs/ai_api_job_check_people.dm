// Game checks about one person.

/// Returns the person the query names, or error text. A #handle, then the visible name, then the real name of crew with a record.
/proc/ai_api_job_find_person(datum/ai_api_tool/tool, datum/ai_api_brain/silicon/brain, query)
	var/mob/living/silicon/viewer = brain.pawn
	var/found = tool.lookup_handle(viewer, query)
	if(!isnull(found))
		if(istext(found))
			return found
		if(isliving(found) && found != viewer)
			return found
		return "[tool.echo_text(query)] is not a person. Give a person's name or the #handle of one."
	var/list/people = list()
	var/list/visible_names = list()
	var/list/real_names = list()
	for(var/mob/living/candidate as anything in GLOB.mob_living_list)
		if(candidate == viewer || !(ishuman(candidate) || issilicon(candidate)))
			continue
		people += candidate
		visible_names += candidate.name
		real_names += candidate.real_name
	var/list/hits = ai_api_watch_match(visible_names, query)
	var/list/names = visible_names
	if(!length(hits)) // A masked crew member is still known from the manifest.
		hits = ai_api_watch_match(real_names, query)
		names = real_names
		for(var/index in hits.Copy())
			if(!ishuman(people[index]) || !find_record(real_names[index], GLOB.manifest.general))
				hits -= index
	if(!length(hits))
		return "Nobody is called [tool.echo_text(query)]. Give the full name as the manifest or look shows it, or a #handle."
	if(length(hits) > 1)
		return "[tool.echo_text(query)] matches several people: [ai_api_job_list_names(brain, names, hits)]. Use the full name or a #handle."
	return people[hits[1]]

/// Returns the names at the indexes as text for an error, capped.
/proc/ai_api_job_list_names(datum/ai_api_brain/silicon/brain, list/names, list/indexes)
	var/list/shown = list()
	for(var/index in indexes)
		if(length(shown) >= AI_API_JOB_MAX_LISTED_NAMES)
			break
		shown += brain.escape_untrusted_text(names[index], AI_API_JOB_MAX_TARGET)
	var/more = length(indexes) - length(shown)
	return "[english_list(shown)][more > 0 ? " and [more] more" : ""]"

/// Shared code of the checks about one person.
/datum/ai_api_job_check/person
	/// The person, weakly held.
	var/datum/weakref/person

/datum/ai_api_job_check/person/Destroy()
	person = null
	return ..()

/// Finds the person from the target argument and keeps them. Returns null on success, or the reason it cannot.
/datum/ai_api_job_check/person/setup(datum/ai_api_tool/tool, datum/ai_api_brain/silicon/brain, list/input)
	var/query = get_target_text(tool, input)
	if(!query)
		return missing_target_text(tool, input)
	var/found = ai_api_job_find_person(tool, brain, query)
	if(istext(found))
		return found
	var/mob/living/target = found
	person = WEAKREF(target)
	label = brain.escape_untrusted_text(target.real_name || target.name, AI_API_JOB_MAX_TARGET)
	return null

/// Returns the person, or null once they are gone.
/datum/ai_api_job_check/person/proc/get_person()
	var/mob/living/found = person?.resolve()
	return QDELETED(found) ? null : found

/datum/ai_api_job_check/person/get_gone_text()
	return "[label] no longer exists."

/// Done when the person is inside a sleeper.
/datum/ai_api_job_check/person/in_sleeper
	kind = AI_API_JOB_CHECK_SLEEPER
	help = "check {kind: person_in_sleeper, target: a name or #handle}"

/datum/ai_api_job_check/person/in_sleeper/get_state()
	var/mob/living/target = get_person()
	if(!target)
		return AI_API_CHECK_GONE
	return istype(target.loc, /obj/machinery/sleeper) ? AI_API_CHECK_MET : AI_API_CHECK_PENDING

/datum/ai_api_job_check/person/in_sleeper/get_met_text()
	return "[label] is in a sleeper."

/// Done when the person's health is above a percentage.
/datum/ai_api_job_check/person/health_above
	kind = AI_API_JOB_CHECK_HEALTH
	help = "check {kind: person_health_above, target: a name or #handle, percent: 1-99}"
	/// The health percentage that must be passed.
	var/percent = 0

/datum/ai_api_job_check/person/health_above/setup(datum/ai_api_tool/tool, datum/ai_api_brain/silicon/brain, list/input)
	var/percent_input = tool.get_number_arg(input, "percent", AI_API_JOB_MIN_HEALTH_PERCENT, AI_API_JOB_MAX_HEALTH_PERCENT)
	if(isnull(percent_input))
		return "check percent: [tool.describe_number_arg_problem(input, "percent", AI_API_JOB_MIN_HEALTH_PERCENT, AI_API_JOB_MAX_HEALTH_PERCENT)] Usage: [help]"
	percent = percent_input
	return ..()

/datum/ai_api_job_check/person/health_above/get_state()
	var/mob/living/target = get_person()
	if(!target)
		return AI_API_CHECK_GONE
	if(!target.maxHealth || target.stat == DEAD)
		return AI_API_CHECK_PENDING
	return (100 * target.health / target.maxHealth) > percent ? AI_API_CHECK_MET : AI_API_CHECK_PENDING

/datum/ai_api_job_check/person/health_above/get_met_text()
	return "[label] is above [percent]% health."
