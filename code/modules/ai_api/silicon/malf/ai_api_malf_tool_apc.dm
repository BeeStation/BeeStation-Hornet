/// Starts hacking an APC, the way a human malf AI does from the APC interface.
/datum/ai_api_tool/malf/hack_apc
	name = "malf_hack_apc"
	description = "Malfunctioning AI only. Hack the APC of an area seen on camera. Takes 1 minute, you cannot act meanwhile; grants processing power."

/datum/ai_api_tool/malf/hack_apc/build_input_schema()
	return make_schema(list(
		"area_name" = text_property("Area to hack.", AI_API_MALF_MAX_NAME_LENGTH),
	), list("area_name"))

/datum/ai_api_tool/malf/hack_apc/execute_malf(datum/ai_api_brain/brain, mob/living/silicon/ai/ai, list/input)
	var/wanted = get_text_arg(input, "area_name", AI_API_MALF_MAX_NAME_LENGTH)
	if(!wanted)
		return error("\"area_name\" is missing, empty or too long. Give the name of an area whose APC you can see on camera.")
	if(ai.malfhacking)
		return error("You are already hacking an APC. Wait for it to finish (about a minute).")
	var/list/apcs = get_station_apcs()
	var/list/names = list()
	for(var/obj/machinery/power/apc/candidate as anything in apcs)
		names += get_area_name(candidate)
	var/index = ai_api_match_name(names, wanted)
	if(!index)
		return error("No single camera-visible station area with an APC matches \"[wanted]\": nothing matched or several did. Some areas: [ai_api_name_suggestions(names)].")
	var/obj/machinery/power/apc/apc = apcs[index]
	var/problem = get_hack_problem(ai, apc)
	if(problem)
		return error(problem)
	apc.malfhack(ai)
	if(!ai.malfhacking)
		return error("The hack did not start. Try a different APC.")
	return success("Hacking the [names[index]] APC. It finishes in about a minute.")

/// Returns the station APCs that the cameras can see. Mapped APCs are subtypes (auto_name and the directional ones), so subtypes must be included.
/datum/ai_api_tool/malf/hack_apc/proc/get_station_apcs()
	var/list/apcs = list()
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(QDELETED(apc) || !is_station_level(apc.z) || !GLOB.cameranet.checkTurfVis(get_turf(apc)))
			continue
		apcs += apc
	return apcs

/// Returns why the APC cannot be hacked right now, or null if it can.
/datum/ai_api_tool/malf/hack_apc/proc/get_hack_problem(mob/living/silicon/ai/ai, obj/machinery/power/apc/apc)
	if(apc.machine_stat & BROKEN)
		return "That APC is broken. Hack a different one."
	if(apc.aidisabled)
		return "That APC is not responding to AI control. Hack a different one."
	if(apc.get_malf_status(ai) != APC_AI_NO_HACK)
		return "That APC cannot be hacked by you right now: it may already be yours, or you are shunted. Hack a different one."
	return null
