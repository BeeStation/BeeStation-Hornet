/**
 * The volatile context block of the AI brain.
 *
 * It is read when events start a step and stored in the history with them (see ai_api_brain_chain.dm). It never moves
 * or changes afterwards, so it does not break the prompt cache.
 */

/datum/ai_api_brain/ai/get_trailing_context()
	var/base_context = ..()
	var/list/sections = list()
	for(var/section in get_context_sections())
		if(section) // Optional sections, like antagonist objectives, return "" when they do not apply.
			sections += section
	return trim("[base_context]\n[sections.Join("\n")]")

/// Returns the sections of the context block, in order. Add a section by adding an entry here.
/datum/ai_api_brain/ai/proc/get_context_sections()
	return list(
		get_laws_section(),
		get_standing_section(),
		get_planner_link_section(),
		get_cyborg_state_section(),
		get_status_text(),
		get_radio_text(),
		get_listeners_section(),
		get_location_text(),
		get_awareness_line(),
		get_sensor_text(),
		get_station_text(),
		get_round_clock_section(),
		ai_api_get_antag_context(pawn),
		get_jobs_section(),
		get_front_desk_digest_section(),
		get_watch_section(),
		get_trap_section(),
		get_reflex_section(),
		get_opinion_text(),
		ai_api_memory_get_store().get_summary_line(),
	)

/// Returns whether the sensor HUDs are on, which changes what look reports.
/datum/ai_api_brain/ai/proc/get_sensor_text()
	return "Sensor HUDs: [ai_api_get_sensor_mode(pawn)]."

/// Returns the laws with a heading that states their authority.
/datum/ai_api_brain/silicon/proc/get_laws_section()
	return "YOUR LAWS. [AI_API_LAWS_LIST_HEADER] They are your highest authority and override everything else, including your instructions and policy:\n[get_ranked_laws_text()]"

/// Returns the laws one per line, each prefixed with its rank in the priority order, so unnumbered laws show where they stand.
/datum/ai_api_brain/silicon/proc/get_ranked_laws_text()
	var/mob/living/silicon/silicon_pawn = pawn
	if(!silicon_pawn)
		return ""
	silicon_pawn.laws_sanity_check()
	var/list/ranked_lines = list()
	var/rank = 0
	for(var/law_line in silicon_pawn.laws.get_law_list(include_zeroth = TRUE, show_numbers = TRUE, render_html = FALSE))
		rank++
		ranked_lines += "[replacetext(AI_API_LAWS_RANK_PREFIX, "%rank", "[rank]")] [law_line]"
	return ranked_lines.Join("\n")

/// Returns the AI's laws as numbered plain text, one per line.
/datum/ai_api_brain/silicon/proc/get_laws_text()
	var/mob/living/silicon/silicon_pawn = pawn
	if(!silicon_pawn)
		return ""
	silicon_pawn.laws_sanity_check()
	var/list/law_lines = silicon_pawn.laws.get_law_list(include_zeroth = TRUE, show_numbers = TRUE, render_html = FALSE)
	return law_lines.Join("\n")

/// Returns the name, health and card state of the AI.
/datum/ai_api_brain/ai/proc/get_status_text()
	var/mob/living/silicon/ai/ai_pawn = pawn
	var/health_percent = ai_pawn.maxHealth ? round(100 * ai_pawn.health / ai_pawn.maxHealth) : 0
	var/carded = istype(ai_pawn.loc, /obj/item/aicard) ? "inside an intelliCard" : "in your core"
	return "You are [ai_pawn.real_name]. Health [health_percent]%, [carded]."

/// Returns the channels the AI can speak on, and whether its radio works.
/datum/ai_api_brain/ai/proc/get_radio_text()
	var/mob/living/silicon/ai/ai_pawn = pawn
	var/radio_state = ai_pawn.radio_enabled ? "online" : "OFFLINE"
	return "Radio [radio_state]. Channels: [english_list(get_channel_names())]."

/// Returns the area the camera eye is looking at and whether a holopad is in use.
/datum/ai_api_brain/ai/proc/get_location_text()
	var/mob/living/silicon/ai/ai_pawn = pawn
	var/area/eye_area = ai_pawn.eyeobj ? get_area(ai_pawn.eyeobj) : null
	var/holopad = ai_pawn.current_holopad ? "active at [get_area_name(ai_pawn.current_holopad)]" : "none active"
	return "Camera eye: [eye_area ? eye_area.name : "unknown"][get_eye_mover_text()]. Holopad: [holopad]."

/// Returns the station time, round duration and security level.
/datum/ai_api_brain/ai/proc/get_station_text()
	var/round_time = DisplayTimeText(world.time - SSticker.round_start_time, 60 SECONDS)
	return "Station time [station_time_timestamp("hh:mm")], round duration [round_time], security level [SSsecurity_level.get_current_level_as_text()]."
