/// Lets the owner or an admin hand an unplayed cyborg to Claude, or take it back, and set the cyborg model.

/// Returns an assoc list of choice label to cyborg, for the cyborgs that match the filter. Labels are made unique.
/datum/ai_api_control_menu/proc/list_cyborgs(want_attached)
	var/list/choices = list()
	for(var/mob/living/silicon/robot/cyborg as anything in GLOB.cyborg_list)
		if(QDELETED(cyborg) || cyborg.client || cyborg.shell)
			continue
		if(!!cyborg.ai_api_brain != want_attached)
			continue
		var/label = "[cyborg.real_name] ([get_area_name(cyborg)])"
		while(choices[label])
			label = "[label]*"
		choices[label] = cyborg
	return choices

/// Asks which unplayed cyborg Claude should play, then attaches a brain to it.
/datum/ai_api_control_menu/proc/attach_cyborg_brain(client/user)
	var/list/choices = list_cyborgs(FALSE)
	if(!length(choices))
		to_chat(user, span_warning("There is no unplayed cyborg without a Claude brain."))
		return
	var/choice = tgui_input_list(user, "Which cyborg should Claude play?", AI_API_CONTROL_TITLE, assoc_to_keys(choices))
	user = get_controller()
	if(!user || !(choice in choices))
		return
	var/mob/living/silicon/robot/cyborg = choices[choice]
	if(QDELETED(cyborg) || cyborg.client || cyborg.shell || cyborg.ai_api_brain)
		to_chat(user, span_warning("That cyborg is no longer available."))
		return
	var/datum/ai_api_brain/cyborg/brain = new
	brain.attach(cyborg)
	SSai_api.log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, "[user.ckey] attached Claude to [cyborg.real_name].")
	to_chat(user, span_notice("Claude now controls [cyborg.real_name].[SSai_api.is_active() ? "" : " The AI API is not active yet, so it will not act until it is enabled."]"))

/// Asks which Claude-controlled cyborg to release, then detaches its brain.
/datum/ai_api_control_menu/proc/detach_cyborg_brain(client/user)
	var/list/choices = list_cyborgs(TRUE)
	if(!length(choices))
		to_chat(user, span_warning("Claude does not control any cyborg."))
		return
	var/choice = tgui_input_list(user, "Which cyborg should Claude stop playing?", AI_API_CONTROL_TITLE, assoc_to_keys(choices))
	user = get_controller()
	if(!user || !(choice in choices))
		return
	var/mob/living/silicon/robot/cyborg = choices[choice]
	if(QDELETED(cyborg) || !cyborg.ai_api_brain)
		to_chat(user, span_warning("Claude no longer controls that cyborg."))
		return
	var/datum/ai_api_brain/cyborg/brain = cyborg.ai_api_brain
	brain.detach("detached by [user.ckey]")
	qdel(brain)
	SSai_api.log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, "[user.ckey] detached Claude from [cyborg.real_name].")
	to_chat(user, span_notice("Claude no longer controls [cyborg.real_name]."))

/// Lets the owner pick the model that Claude-controlled cyborgs use.
/datum/ai_api_control_menu/proc/set_cyborg_model()
	var/new_model = ask_model_id(SSai_api.cyborg_model)
	var/client/user = get_owner()
	if(user && new_model)
		report(user, SSai_api.set_setting(user, AI_API_SETTING_CYBORG_MODEL, new_model))
