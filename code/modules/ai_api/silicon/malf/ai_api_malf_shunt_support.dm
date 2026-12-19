/// Returns the station APCs the malfunctioning AI has hacked. A shunted copy counts for its main core.
/proc/ai_api_get_hacked_apcs(mob/living/silicon/ai/ai)
	var/mob/living/silicon/ai/core = ai.parent || ai
	var/list/hacked = list()
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type(/obj/machinery/power/apc))
		if(QDELETED(apc) || apc.malfai != core || !is_station_level(apc.z))
			continue
		hacked += apc
	return hacked

/**
 * Hands the brain to another AI body, as when a malfunctioning AI shunts into an APC or returns to its core.
 *
 * The brain, its history and its tasks stay; only the mob it speaks and acts through changes. Returns FALSE if either body is not an AI.
 */
/datum/ai_api_brain/ai/proc/move_to_pawn(mob/living/silicon/ai/new_pawn)
	var/mob/living/silicon/ai/old_pawn = pawn
	if(!istype(old_pawn) || !istype(new_pawn) || QDELETED(new_pawn))
		return FALSE
	unregister_pawn_signals(old_pawn)
	UnregisterSignal(old_pawn, COMSIG_QDELETING)
	old_pawn.ai_api_brain = null
	if(HAS_TRAIT_FROM(old_pawn, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE))
		REMOVE_TRAIT(old_pawn, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE)
		ADD_TRAIT(new_pawn, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, AI_API_UI_TRAIT_SOURCE)
	pawn = new_pawn
	RegisterSignal(new_pawn, COMSIG_QDELETING, PROC_REF(on_pawn_qdeleting))
	new_pawn.ai_api_brain = src
	register_pawn_signals(new_pawn)
	planner?.follow_pawn(new_pawn) // The planner thinks with the same body.
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_CONTROL, "The brain moved from [old_pawn] to [new_pawn].")
	return TRUE
