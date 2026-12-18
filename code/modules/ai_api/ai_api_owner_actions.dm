// Owner and admin controls: kill switch, enable/disable, key, and notifications.

/// Sends a chat message to the owner if they are online.
/datum/controller/subsystem/ai_api/proc/notify_owner(message)
	for(var/client/player as anything in GLOB.clients)
		if(is_owner(player))
			to_chat(player, message, confidential = TRUE)

/// Sends a chat message to the owner and to every admin.
/datum/controller/subsystem/ai_api/proc/notify_owner_and_admins(message)
	for(var/client/player as anything in GLOB.clients)
		if(can_control(player))
			to_chat(player, message, confidential = TRUE)

/**
 * Turns the API on or off. The owner can do both, admins can only turn it off.
 * Enabling clears the kill switch. Returns null on success or an error string.
 */
/datum/controller/subsystem/ai_api/proc/set_enabled(client/user, new_state)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	if(!can_control(user))
		return "You do not have permission to control the AI API."
	if(new_state && !is_owner(user))
		return "Only the API key owner can enable the AI API."
	enabled = !!new_state
	if(enabled)
		killed = FALSE
	else
		cancel_all("the AI API was disabled")
	var/message = "[key_name(user)] [enabled ? "enabled" : "disabled"] the AI API."
	log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, message)
	message_admins(message)
	return null

/**
 * The kill switch. Nothing is sent until the owner enables the API again, and all pending requests fail.
 * user_or_null is null for automatic kills (cost limit, bad key).
 */
/datum/controller/subsystem/ai_api/proc/kill(client/user_or_null, reason)
	if(IsAdminAdvancedProcCall())
		return
	if(user_or_null && !can_control(user_or_null))
		return
	killed = TRUE
	cancel_all("the AI API was shut off")
	var/who = user_or_null ? key_name(user_or_null) : "Automatic shutdown"
	var/message = "[who] shut off the AI API: [reason || "no reason given"]."
	log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, message)
	notify_owner_and_admins(span_danger("\[AI API] [html_encode(message)]"))

/// Sets the API key for this round only. Owner only. An empty key clears it. Returns null or an error string.
/datum/controller/subsystem/ai_api/proc/set_api_key(client/user, new_key)
	if(IsAdminAdvancedProcCall())
		return "Not permitted."
	if(!is_owner(user))
		return "Only the API key owner can set the key."
	new_key = istext(new_key) ? trim(new_key) : ""
	var/static/regex/key_regex = regex(@"^[!-~]*$")
	if(length(new_key) > AI_API_MAX_KEY_LENGTH || !key_regex.Find(new_key))
		return "That does not look like an API key."
	key_holder.set_key(new_key)
	var/message = "[key_name(user)] set the AI API key."
	log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, message)
	message_admins(message)
	return null
