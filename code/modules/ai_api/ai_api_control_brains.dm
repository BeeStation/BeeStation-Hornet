/// Lets the owner or an admin hand an unplayed AI to Claude, or take it back.

/// Returns an assoc list of choice label to AI mob, for the AIs that match the filter. Labels are made unique.
/datum/ai_api_control_menu/proc/list_ais(want_attached)
	var/list/choices = list()
	for(var/mob/living/silicon/ai/ai as anything in GLOB.ai_list)
		if(QDELETED(ai) || ai.client)
			continue
		if(!!ai.ai_api_brain != want_attached)
			continue
		var/label = "[ai.real_name] ([get_area_name(ai)])"
		while(choices[label])
			label = "[label]*"
		choices[label] = ai
	return choices

/// Asks which unplayed AI Claude should play, then attaches a brain to it.
/datum/ai_api_control_menu/proc/attach_brain(client/user)
	var/list/choices = list_ais(FALSE)
	if(!length(choices))
		to_chat(user, span_warning("There is no unplayed AI without a Claude brain."), confidential = TRUE)
		return
	var/choice = tgui_input_list(user, "Which AI should Claude play?", AI_API_CONTROL_TITLE, assoc_to_keys(choices))
	user = get_controller()
	if(!user || !(choice in choices))
		return
	var/mob/living/silicon/ai/ai = choices[choice]
	if(QDELETED(ai) || ai.client || ai.ai_api_brain)
		to_chat(user, span_warning("That AI is no longer available."), confidential = TRUE)
		return
	var/datum/ai_api_brain/ai/brain = new
	brain.attach(ai)
	SSai_api.log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, "[user.ckey] attached Claude to [ai.real_name].")
	to_chat(user, span_notice("Claude now controls [ai.real_name].[SSai_api.is_active() ? "" : " The AI API is not active yet, so it will not act until it is enabled."]"), confidential = TRUE)

/// Asks which Claude-controlled AI to release, then detaches its brain.
/datum/ai_api_control_menu/proc/detach_brain(client/user)
	var/list/choices = list_ais(TRUE)
	if(!length(choices))
		to_chat(user, span_warning("Claude does not control any AI."), confidential = TRUE)
		return
	var/choice = tgui_input_list(user, "Which AI should Claude stop playing?", AI_API_CONTROL_TITLE, assoc_to_keys(choices))
	user = get_controller()
	if(!user || !(choice in choices))
		return
	var/mob/living/silicon/ai/ai = choices[choice]
	if(QDELETED(ai) || !ai.ai_api_brain)
		to_chat(user, span_warning("Claude no longer controls that AI."), confidential = TRUE)
		return
	var/datum/ai_api_brain/ai/brain = ai.ai_api_brain
	brain.detach("detached by [user.ckey]")
	qdel(brain)
	SSai_api.log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, "[user.ckey] detached Claude from [ai.real_name].")
	to_chat(user, span_notice("Claude no longer controls [ai.real_name]."), confidential = TRUE)
