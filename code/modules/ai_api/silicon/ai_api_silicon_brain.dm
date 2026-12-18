/**
 * The brain that plays a station AI.
 *
 * The brain is attached to an AI mob that has no client. It hears through the hooks in
 * ai_api_silicon_hearing.dm, describes the AI's situation in ai_api_silicon_context.dm and acts through
 * the tools in the tools folder.
 */
/datum/ai_api_brain/ai

/// Absolute var path so the AI mob file does not need editing. The brain playing this AI, if any.
/mob/living/silicon/ai/var/datum/ai_api_brain/ai/ai_api_brain

/datum/ai_api_brain/ai/attach(mob/living/new_pawn)
	. = ..()
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(!istype(ai_pawn))
		return
	ai_pawn.ai_api_brain = src
	rename_pawn(ai_pawn)
	source_name = ai_pawn.real_name
	register_pawn_signals(ai_pawn)

/datum/ai_api_brain/ai/detach(reason)
	var/mob/living/silicon/ai/ai_pawn = pawn
	if(istype(ai_pawn))
		unregister_pawn_signals(ai_pawn)
		ai_pawn.ai_api_brain = null
	return ..()

/// Gives the AI the display name of the configured model.
/datum/ai_api_brain/ai/proc/rename_pawn(mob/living/silicon/ai/ai_pawn)
	var/new_name = SSai_api.get_model_display_name(SSai_api.model)
	ai_pawn.fully_replace_character_name(ai_pawn.real_name, new_name)

/// Starts listening for law changes and a player taking over.
/datum/ai_api_brain/ai/proc/register_pawn_signals(mob/living/silicon/ai/ai_pawn)
	RegisterSignal(ai_pawn, COMSIG_SILICON_LAWS_CHANGED, PROC_REF(on_laws_changed))
	RegisterSignal(ai_pawn, COMSIG_MOB_LOGIN, PROC_REF(on_pawn_login))

/// Stops listening to everything register_pawn_signals() listens to.
/datum/ai_api_brain/ai/proc/unregister_pawn_signals(mob/living/silicon/ai/ai_pawn)
	UnregisterSignal(ai_pawn, list(COMSIG_SILICON_LAWS_CHANGED, COMSIG_MOB_LOGIN))

/// Humans have priority: a player logging into the AI ends the API's control.
/datum/ai_api_brain/ai/proc/on_pawn_login(datum/source)
	SIGNAL_HANDLER
	detach("a player took control of the AI")


/// Tells the model the laws changed and records the new laws in the activity log.
/datum/ai_api_brain/ai/proc/on_laws_changed(datum/source, announce)
	SIGNAL_HANDLER
	queue_event(AI_API_EVENT_LAW_CHANGE, AI_API_SILICON_LAW_CHANGE_TEXT)
	SSai_api.log_activity(source_name, AI_API_ACTIVITY_LAW_CHANGE, get_laws_text())

/datum/ai_api_brain/ai/can_act()
	var/mob/living/silicon/ai/ai_pawn = pawn
	return istype(ai_pawn) && !QDELETED(ai_pawn) && ai_pawn.stat != DEAD && !ai_pawn.client

/datum/ai_api_brain/ai/get_system_prompt()
	var/base_prompt = ..()
	return trim("[base_prompt]\n\n[get_prompt_sections().Join("\n\n")]")

/// Returns the static parts of the system prompt, in order. Add a section by adding an entry here.
/datum/ai_api_brain/ai/proc/get_prompt_sections()
	return list(
		get_role_prompt(),
		get_policy_prompt(),
	)

/// Returns the role, behaviour and tool guidance text. Loaded once.
/datum/ai_api_brain/ai/proc/get_role_prompt()
	var/static/role_prompt
	if(!role_prompt)
		role_prompt = file2text(AI_API_SILICON_PROMPT_FILE)
	return role_prompt

/// Returns the silicon policy text. Loaded once.
/datum/ai_api_brain/ai/proc/get_policy_prompt()
	var/static/policy_prompt
	if(!policy_prompt)
		policy_prompt = file2text(AI_API_SILICON_POLICY_FILE)
	return policy_prompt

/datum/ai_api_brain/ai/get_tool_types()
	. = ..()
	. += list(
		/datum/ai_api_tool/silicon_speech/say_radio,
		/datum/ai_api_tool/silicon_speech/say_holopad,
		/datum/ai_api_tool/silicon_speech/announce,
		/datum/ai_api_tool/silicon_speech/state_laws,
	)
