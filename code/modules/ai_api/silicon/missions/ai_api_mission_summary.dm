// The missions of an agent, for the activity log sidebar (see code/modules/ai_api/ai_api_active_items.dm).

/// Missions this agent runs (an AI) or is a member of (a cyborg).
/datum/ai_api_brain/silicon/proc/add_mission_items(list/items)
	var/datum/ai_api_brain/ai/ai_brain = src
	var/mob/living/silicon/robot/robot_pawn = pawn
	for(var/datum/ai_api_mission/mission as anything in GLOB.ai_api_missions)
		var/is_mine = istype(ai_brain) ? mission.get_owner()?.get_primary() == ai_brain.get_primary() : (istype(robot_pawn) && mission.find_member(robot_pawn))
		if(!is_mine)
			continue
		items += list(ai_api_make_active_item(AI_API_ACTIVE_KIND_MISSION, "mission against [mission.target_label]", "rules: [mission.rules]", mission.expires_at))
