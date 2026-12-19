// Tells the AI once when a crew member dies (as suit sensors show it) or vanishes from the crew manifest.
// The event carries its own guidance: how to investigate, that doing nothing is fine, and that it must not give away
// anything its laws or goals want hidden.

/// Shortest time between two comparisons of the manifest with the snapshot.
#define AI_API_SILICON_CREW_CHECK_INTERVAL (10 SECONDS)
/// Longest area name passed to the model, in characters.
#define AI_API_CREW_MAX_AREA_LENGTH 60

#define AI_API_CREW_ALERT_KIND_DEATH "death"
#define AI_API_CREW_ALERT_KIND_GONE "left_manifest"

/// How to investigate and what the AI may do with the answer. Shared by both alerts.
#define AI_API_CREW_INVESTIGATE_TEXT "This is the first report about this person and you will not be told about them again. You may investigate if you think it is worthwhile: the crew_monitor tool shows the last suit sensor readings, look with their #handle or coordinates shows the scene, and area_info shows what is in a place. If nothing looks suspicious or worth acting on, you do not need to do or say anything."
/// What the AI does if its own laws or goals are involved.
#define AI_API_CREW_SECRECY_TEXT "If your laws or goals wanted this to happen, or your laws mean you must hide a crime of your own, do not reveal what you know or did to anyone."

#define AI_API_CREW_DEATH_TEXT "Suit sensors report that [name] ([job]) has died[area_text]. Nothing says this was a crime: it may be an accident, an illness or an ordinary hazard of the job. [AI_API_CREW_INVESTIGATE_TEXT] [AI_API_CREW_SECRECY_TEXT]"
#define AI_API_CREW_GONE_TEXT "[name] ([job]) is no longer on the crew manifest: their record is gone. There are innocent explanations: they may have gone into cryosleep, left on a shuttle, or someone may have deleted or edited the record. It can also be a sign someone is hiding a disappearance. [AI_API_CREW_INVESTIGATE_TEXT] [AI_API_CREW_SECRECY_TEXT]"

/// Crew names the AI has already been told about, so each person is reported once. Name = TRUE.
/datum/ai_api_brain/ai/var/list/reported_crew = list()
/// Crew record names at the last check. Name = job. Null until the first check.
/datum/ai_api_brain/ai/var/list/crew_snapshot
/// World time of the next manifest comparison.
/datum/ai_api_brain/ai/var/next_crew_check = 0

/// Starts listening for deaths and takes the first manifest snapshot.
/datum/ai_api_brain/ai/proc/register_crew_watch()
	RegisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH, PROC_REF(on_crew_mob_death))
	crew_snapshot = get_manifest_snapshot()

/// Stops listening for deaths.
/datum/ai_api_brain/ai/proc/unregister_crew_watch()
	UnregisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH)

/datum/ai_api_brain/ai/process(delta_time)
	. = ..()
	if(tier_role == AI_API_TIER_PLANNER)
		return // The front desk watches the station for both minds: the planner's own checks reported each digest twice.
	check_manifest_changes()
	tick_rounds()
	tick_power_watch()
	tick_idle_duties()

/// Returns the crew record names with their job, as an assoc list.
/datum/ai_api_brain/ai/proc/get_manifest_snapshot()
	var/list/snapshot = list()
	for(var/datum/record/crew/person_record as anything in GLOB.manifest.general)
		snapshot[person_record.name] = person_record.rank
	return snapshot

/// Compares the manifest with the snapshot, at most once per interval. Reports names that vanished and quietly adds new ones.
/datum/ai_api_brain/ai/proc/check_manifest_changes()
	if(world.time < next_crew_check || !is_attached())
		return
	next_crew_check = world.time + AI_API_SILICON_CREW_CHECK_INTERVAL
	var/list/current = get_manifest_snapshot()
	if(!islist(crew_snapshot))
		crew_snapshot = current
		return
	for(var/name in crew_snapshot)
		if(!current[name])
			report_left_manifest(name, crew_snapshot[name])
	crew_snapshot = current

/// Queues the report for someone whose record is gone, unless they were already reported.
/datum/ai_api_brain/ai/proc/report_left_manifest(name, job)
	if(!claim_crew_report(name))
		return
	name = escape_untrusted_text(name, AI_API_SILICON_MAX_NAME_LENGTH)
	job = escape_untrusted_text(job, AI_API_SILICON_MAX_NAME_LENGTH)
	queue_event(AI_API_EVENT_CREW, "<crew_alert kind=\"[AI_API_CREW_ALERT_KIND_GONE]\" name=\"[name]\" job=\"[job]\">[AI_API_CREW_GONE_TEXT]</crew_alert>")

/// Marks a person as reported. Returns FALSE if they already were.
/datum/ai_api_brain/ai/proc/claim_crew_report(name)
	if(reported_crew[name])
		return FALSE
	reported_crew[name] = TRUE
	return TRUE

/// Returns the suit sensor level the crew monitor would use for this person, or SENSOR_OFF if it would not show them.
/datum/ai_api_brain/ai/proc/get_crew_sensor_level(mob/living/carbon/human/person)
	var/obj/item/clothing/under/uniform = person.w_uniform
	if(!istype(uniform) || uniform.has_sensor <= NO_SENSORS)
		return SENSOR_OFF
	if(person.is_jammed(JAMMER_PROTECTION_SENSOR_NETWORK))
		return SENSOR_OFF
	return uniform.sensor_mode

/// Queues a death report if the dead mob is crew whose suit sensors report it.
/datum/ai_api_brain/ai/proc/on_crew_mob_death(datum/source, mob/living/dead, gibbed)
	SIGNAL_HANDLER
	if(!ishuman(dead) || !is_attached())
		return
	var/datum/record/crew/person_record = find_record(dead.real_name, GLOB.manifest.general)
	if(!person_record)
		return
	var/sensor_level = get_crew_sensor_level(dead)
	if(sensor_level < SENSOR_LIVING || !claim_crew_report(person_record.name))
		return
	var/name = escape_untrusted_text(person_record.name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/job = escape_untrusted_text(person_record.rank, AI_API_SILICON_MAX_NAME_LENGTH)
	var/area_name = ""
	var/area_text = ""
	if(sensor_level >= SENSOR_COORDS)
		area_name = escape_untrusted_text(get_area_name(dead, TRUE), AI_API_CREW_MAX_AREA_LENGTH)
		area_text = " in [area_name]"
	queue_event(AI_API_EVENT_CREW, "<crew_alert kind=\"[AI_API_CREW_ALERT_KIND_DEATH]\" name=\"[name]\" job=\"[job]\" area=\"[area_name]\">[AI_API_CREW_DEATH_TEXT]</crew_alert>")

#undef AI_API_SILICON_CREW_CHECK_INTERVAL
#undef AI_API_CREW_MAX_AREA_LENGTH
#undef AI_API_CREW_ALERT_KIND_DEATH
#undef AI_API_CREW_ALERT_KIND_GONE
#undef AI_API_CREW_INVESTIGATE_TEXT
#undef AI_API_CREW_SECRECY_TEXT
#undef AI_API_CREW_DEATH_TEXT
#undef AI_API_CREW_GONE_TEXT
