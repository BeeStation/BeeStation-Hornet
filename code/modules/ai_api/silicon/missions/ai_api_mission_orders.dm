// What the cyborgs of a mission are told, in plain words.

/// Returns the goal of each cyborg's job.
/datum/ai_api_mission/proc/get_job_goal()
	switch(rules)
		if(AI_API_MISSION_RULE_KILL)
			return "Mission: kill [target_label]"
		if(AI_API_MISSION_RULE_DELIVER)
			return "Mission: subdue [target_label] and deliver them to [delivery_label]"
	return "Mission: subdue and hold [target_label]"

/// Returns how everybody can tell the mission is done, for the cyborgs' job.
/datum/ai_api_mission/proc/get_job_done_when()
	switch(rules)
		if(AI_API_MISSION_RULE_KILL)
			return "The game sees [target_label] dead. The game closes this job."
		if(AI_API_MISSION_RULE_DELIVER)
			return "The game sees [target_label] at [delivery_label]. The game closes this job."
	return "The game sees [target_label] down with a cyborg of the mission beside them. The game closes this job."

/// Returns the rules of engagement sentence for the mission's rules.
/datum/ai_api_mission/proc/get_rules_text()
	var/text = AI_API_MISSION_STUN_RULES
	if(rules == AI_API_MISSION_RULE_KILL)
		text = AI_API_MISSION_KILL_RULES
	else if(rules == AI_API_MISSION_RULE_DELIVER)
		text = AI_API_MISSION_DELIVER_RULES
	return replacetext(replacetext(text, "%target", target_label), "%place", length(delivery_label) ? get_delivery_destination() : "")

/// Returns what the cyborg at the index does among the team: with two or more on a deliver mission, the first holds and the rest drag.
/datum/ai_api_mission/proc/get_role_text(index, list/names)
	if(length(names) < 2)
		return ""
	var/team = "Your team: [english_list(names)]."
	if(rules != AI_API_MISSION_RULE_DELIVER)
		return team
	if(index == 1)
		return "[team] You hold: subdue [target_label] and keep them down. The others drag."
	return "[team] You drag: keep clear until [target_label] is down, then cyborg_drag_to [get_delivery_destination()]. [names[1]] holds."

/// Returns the job_new event text a cyborg reads for its part of the mission.
/datum/ai_api_mission/proc/get_orders_text(datum/ai_api_brain/ai/ai_brain, datum/ai_api_job/job, goal_text, index, list/names)
	var/list/parts = list("[ai_brain.source_name] gave you job [job.get_tag()]: a MISSION against [target_label].")
	if(goal_text)
		parts += "[goal_text]."
	parts += get_rules_text()
	parts += get_role_text(index, names)
	parts += "Your AI sends [target_label]'s position when its cameras see them: go there with cyborg_move_to, then engage. It ends in [round((expires_at - world.time) / (1 MINUTES))] min or when the game sees the goal met, and you are told. If you cannot do it, say so with job fail."
	return parts.Join(" ")
