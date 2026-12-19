/**
 * Roundstart spawning of the Claude-controlled AI, and the latejoin block that goes with it.
 *
 * While the AI API is active the station AI is Claude's. If no player took the AI job at roundstart, the AI is
 * created here, at an AI core landmark, with a Claude brain attached. Nobody can latejoin as AI while the API is
 * active, so a player cannot be given an AI core that Claude is playing.
 *
 * The decisions are separate pure procs so that they can be tested without a round.
 */

/// Returns TRUE if the AI should be created at roundstart for Claude to play.
/proc/ai_api_should_spawn_roundstart_ai(api_active, ai_job_allowed, ai_exists, has_spawn_point)
	return api_active && ai_job_allowed && !ai_exists && has_spawn_point

/// Returns TRUE if players may not latejoin as AI, because Claude plays it while the API is active.
/proc/ai_api_blocks_ai_latejoin(api_active)
	return api_active

/// Returns TRUE if the AI job is available in this round's configuration.
/proc/ai_api_ai_job_allowed()
	var/datum/job/ai_job = SSjob.get_job(JOB_NAME_AI)
	return ai_job?.config_check()

/// Returns TRUE if any AI exists, whoever plays it.
/proc/ai_api_ai_exists()
	for(var/mob/living/silicon/ai/ai as anything in GLOB.ai_list)
		if(!QDELETED(ai))
			return TRUE
	return FALSE

/// Returns the AI core landmark to spawn at, preferring the primary one that is unused, and marks it used. Null if the map has none.
/proc/ai_api_pick_ai_landmark()
	var/list/primary_landmarks = list()
	var/list/other_landmarks = list()
	for(var/obj/effect/landmark/start/ai/landmark in GLOB.landmarks_list)
		if(landmark.used)
			continue
		if(landmark.primary_ai)
			primary_landmarks += landmark
		else
			other_landmarks += landmark
	var/list/candidates = length(primary_landmarks) ? primary_landmarks : other_landmarks
	if(!length(candidates))
		return null
	var/obj/effect/landmark/start/ai/chosen = pick(candidates)
	chosen.used = TRUE
	return chosen

/// Returns TRUE if an unused AI core landmark exists, without using it.
/proc/ai_api_has_ai_landmark()
	for(var/obj/effect/landmark/start/ai/landmark in GLOB.landmarks_list)
		if(!landmark.used)
			return TRUE
	return FALSE

/**
 * Creates the station AI at roundstart and gives it to Claude, if nobody took the AI job.
 *
 * Called from the ticker after the players are spawned and before the latejoin AI cores are placed, so the used
 * landmark does not get a latejoin core.
 */
/proc/ai_api_spawn_roundstart_ai()
	if(!ai_api_should_spawn_roundstart_ai(SSai_api.is_active(), ai_api_ai_job_allowed(), ai_api_ai_exists(), ai_api_has_ai_landmark()))
		return null
	var/obj/effect/landmark/start/ai/landmark = ai_api_pick_ai_landmark()
	if(!landmark)
		return null
	// The AI only checks that it is given a mob to take its player from. Nobody is inside, so use a throwaway mob.
	var/mob/camera/placeholder = new
	var/mob/living/silicon/ai/ai = new(get_turf(landmark), null, placeholder)
	qdel(placeholder)
	if(QDELETED(ai))
		return null
	var/datum/ai_api_brain/ai/brain = ai_api_new_claude_ai_brain() // Both minds: the front desk, which makes its planner.
	brain.attach(ai)
	ai_api_finish_roundstart_ai(ai)
	return ai

/// Takes the AI job slot, connects the roundstart cyborgs to the AI and tells the logs and admins.
/proc/ai_api_finish_roundstart_ai(mob/living/silicon/ai/ai)
	var/datum/job/ai_job = SSjob.get_job(JOB_NAME_AI)
	if(ai_job)
		ai_job.current_positions++
	for(var/mob/living/silicon/robot/roundstart_borg as anything in GLOB.cyborg_list)
		if(!roundstart_borg.connected_ai)
			roundstart_borg.try_connect_to_ai()
	var/message = "No player took the AI job, so [ai.real_name] was spawned at roundstart and is played through the AI API."
	SSai_api.log_activity(AI_API_ACTIVITY_SOURCE_SYSTEM, AI_API_ACTIVITY_CONTROL, message)
	message_admins("[message] [ADMIN_JMP(ai)]")
