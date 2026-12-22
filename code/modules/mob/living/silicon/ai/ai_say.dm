/mob/living/silicon/ai/say(
	message,
	bubble_type,
	list/spans = list(),
	sanitize = TRUE,
	datum/language/language,
	ignore_spam = FALSE,
	forced,
	filterproof = FALSE,
	message_range = 7,
	datum/saymode/saymode,
	list/message_mods = list(),
)
	if(istype(parent) && parent.stat != DEAD) //If there is a defined "parent" AI, it is actually an AI, and it is alive, anything the AI tries to say is said by the parent instead.
		return parent.say(arglist(args))
	return ..()

/mob/living/silicon/ai/compose_track_href(atom/movable/speaker, namepart)
	var/mob/M = speaker.GetSource()
	if(M)
		return "<a href='byond://?src=[REF(src)];track=[html_encode(namepart)]'>"
	return ""

/mob/living/silicon/ai/compose_job(atom/movable/speaker, message_language, raw_message, radio_freq)
	//Also includes the </a> for AI hrefs, for convenience.
	return "[radio_freq ? " (" + speaker.GetJob() + ")" : ""]" + "[speaker.GetSource() ? "</a>" : ""]"

/mob/living/silicon/ai/try_speak(message, ignore_spam = FALSE, forced = null, filterproof = FALSE)
	// AIs cannot speak if silent AI is on.
	// Unless forced is set, as that's probably stating laws or something.
	if(!forced && CONFIG_GET(flag/silent_ai))
		to_chat(src, span_danger("The ability for AIs to speak is currently disabled via server config."))
		return FALSE

	return ..()

/mob/living/silicon/ai/radio(message, list/message_mods = list(), list/spans, language)
	if(incapacitated)
		return FALSE
	if(!radio_enabled) //AI cannot speak if radio is disabled (via intellicard) or depowered.
		to_chat(src, span_danger("Your radio transmitter is offline!"))
		return FALSE
	..()

//For holopads only. Usable by AI.
/mob/living/silicon/ai/proc/holopad_talk(message, list/spans = list(), language, list/message_mods = list())
	message = trim(message)

	if (!message)
		return
	if(CHAT_FILTER_CHECK(message))
		to_chat(usr, span_warning("Your message contains forbidden words."))
		return

	// Only continue if there is a hologram and its master is the user.
	if(!istype(current_holopad) || !current_holopad.masters[src])
		to_chat(src, span_alert("No holopad connected."))
		return

	var/obj/effect/overlay/holo_pad_hologram/ai_holo = current_holopad.masters[src]
	var/turf/pad_turf = get_turf(current_holopad)
	var/pad_loc = pad_turf ? AREACOORD(pad_turf) : "(UNKNOWN)"

	log_sayverb_talk(message, message_mods, tag = "HOLOPAD in [pad_loc]")
	ai_holo.say(message, spans = spans, sanitize = FALSE, language = language, message_mods = message_mods, source = current_holopad)
	ai_holo.create_private_chat_message(
		message = message,
		message_language = language,
		hearers = list(src),
		includes_ghosts = FALSE
	) // ghosts already see this except for you...

	// duplication part from `game/say.dm` to make a language icon
	var/language_icon = ""
	var/datum/language/D = GLOB.language_datum_instances[language]
	if(istype(D) && D.display_icon(src))
		language_icon = "[D.get_icon()] "

	message = span_robot(apply_message_emphasis(generate_messagepart(message)))
	message = span_srtradioholocall("<b>\[Holocall\] [language_icon][span_name(real_name)]</b> [message]")
	to_chat(src, message)

	for(var/mob/dead/observer/each_ghost in GLOB.dead_mob_list)
		if(!each_ghost.client || !each_ghost.client.prefs.read_player_preference(/datum/preference/toggle/chat_ghostradio))
			continue
		var/follow_link = FOLLOW_LINK(each_ghost, eyeobj || ai_holo)
		to_chat(each_ghost, "[follow_link] [message]")


// Make sure that the code compiles with AI_VOX undefined
#ifdef AI_VOX
#define VOX_DELAY 600
/mob/living/silicon/ai/verb/announcement_help()

	set name = "Announcement Help"
	set desc = "Display a list of vocal words to announce to the crew."
	set category = "AI Commands"

	if(incapacitated)
		return

	var/dat = {"
	<font class='bad'>WARNING:</font> Misuse of the announcement system will get you job banned.<BR><BR>
	Here is a list of words you can type into the 'Announcement' button to create sentences to vocally announce to everyone on the same level at you.<BR>
	<UL><LI>You can also click on the word to PREVIEW it.</LI>
	<LI>You can only say 30 words for every announcement.</LI>
	<LI>Do not use punctuation as you would normally, if you want a pause you can use the full stop and comma characters by separating them with spaces, like so: 'Alpha . Test , Bravo'.</LI>
	<LI>Numbers are in word format, e.g. eight, sixty, etc </LI>
	<LI>Sound effects begin with 'sound' before the actual word, e.g. soundcensor. They're all at the top of the list.</LI>
	<LI>Use Ctrl+F to see if a word exists in the list.</LI></UL><HR>
	"}

	var/index = 0
	for(var/word in GLOB.vox_sounds)
		index++
		dat += "<A href='byond://?src=[REF(src)];say_word=[word]'>[capitalize(word)]</A>"
		if(index != GLOB.vox_sounds.len)
			dat += " / "

	var/datum/browser/popup = new(src, "announce_help", "Announcement Help", 500, 400)
	popup.set_content(dat)
	popup.open()


/mob/living/silicon/ai/proc/announcement()
	var/static/announcing_vox = 0 // Stores the time of the last announcement
	if(announcing_vox > world.time)
		to_chat(src, span_notice("Please wait [DisplayTimeText(announcing_vox - world.time)]."))
		return

	var/message = capped_input(src, "WARNING: Misuse of this verb can result in you being job banned. More help is available in 'Announcement Help'", "Announcement", src.last_announcement)

	last_announcement = message

	if(!message || announcing_vox > world.time)
		return

	if(incapacitated)
		return

	if(control_disabled)
		to_chat(src, span_warning("Wireless interface disabled, unable to interact with announcement PA."))
		return

	var/list/words = splittext(trim(message), " ")
	var/list/incorrect_words = list()

	if(words.len > 30)
		words.len = 30

	for(var/word in words)
		word = LOWER_TEXT(trim(word))
		if(!word)
			words -= word
			continue
		if(!GLOB.vox_sounds[word])
			incorrect_words += word

	if(incorrect_words.len)
		to_chat(src, span_notice("These words are not available on the announcement system: [html_encode(english_list(incorrect_words))]."))
		return

	announcing_vox = world.time + VOX_DELAY

	// Anything past the 30th word was never checked
	message = words.Join(" ")

	log_message("made a vocal announcement with the following message: [message].", LOG_GAME)
	log_talk(message, LOG_SAY, tag = "VOX Announcement")
	message_admins("[key_name(src)] made a vocal announcement with the following message: [message].")

	var/turf/ai_turf = get_turf(src)
	for(var/word in words)
		play_vox_word(word, ai_turf)

/proc/play_vox_word(word, turf/ai_turf, mob/only_listener)
	word = LOWER_TEXT(word)

	var/sound_file = GLOB.vox_sounds[word]
	if(isnull(sound_file))
		return FALSE

	// If there is no single listener, broadcast to everyone in the same z-level
	if(!only_listener)
		for(var/mob/player_mob as anything in GLOB.player_list)
			if(!player_mob.can_hear())
				continue

			var/turf/player_turf = get_turf(player_mob)
			if(!is_valid_z_level(ai_turf, player_turf))
				continue

			player_mob.client?.sound_channel_initial_volumes[CHANNEL_VOX] = 100

			var/pref_volume = player_mob.client?.prefs.read_player_preference(/datum/preference/numeric/volume/sound_ai_vox_volume)
			var/sound/voice = sound(sound_file, wait = TRUE, channel = CHANNEL_VOX, volume = pref_volume)
			voice.status = SOUND_STREAM
			SEND_SOUND(player_mob, voice)
	else
		only_listener.client?.sound_channel_initial_volumes[CHANNEL_VOX] = 100

		var/pref_volume = only_listener.client?.prefs.read_player_preference(/datum/preference/numeric/volume/sound_ai_vox_volume)
		var/sound/voice = sound(sound_file, wait = TRUE, channel = CHANNEL_VOX, volume = pref_volume)
		voice.status = SOUND_STREAM
		SEND_SOUND(only_listener, voice)

	return TRUE

#undef VOX_DELAY
#endif
