#define REMOTE_MODE_OFF "Off"
#define REMOTE_MODE_SELF "Local"
#define REMOTE_MODE_TARGET "Targeted"
#define REMOTE_MODE_AOE "Area"
#define REMOTE_MODE_RELAY "Relay"

/obj/item/nanite_remote
	name = "nanite remote control"
	desc = "A device that can remotely control active nanites through wireless signals."
	w_class = WEIGHT_CLASS_SMALL
	req_access = list(ACCESS_ROBOTICS)
	icon = 'icons/obj/device.dmi'
	icon_state = "nanite_remote"
	item_flags = NOBLUDGEON
	var/locked = FALSE //Can be locked, so it can be given to users with a set code and mode
	var/mode = REMOTE_MODE_OFF
	var/list/saved_settings = list()
	var/last_id = 0
	var/code = 0
	var/relay_code = 0
	var/current_program_name = "Program"
	var/silicon = FALSE // Sillicons cant use "local" targetting, it would be pointless

/obj/item/nanite_remote/examine(mob/user)
	. = ..()
	if(locked)
		. += span_notice("Alt-click to unlock.")

/obj/item/nanite_remote/click_alt(mob/user)
	if(!locked)
		return NONE
	if(!allowed(user))
		to_chat(user, span_warning("Access denied."))
		return CLICK_ACTION_BLOCKING
	to_chat(user, span_notice("You unlock [src]."))
	locked = FALSE
	update_icon()
	ui_update()
	return CLICK_ACTION_SUCCESS

/obj/item/nanite_remote/on_emag(mob/user)
	..()
	to_chat(user, span_warning("You override [src]'s ID lock."))
	if(locked)
		locked = FALSE
		update_icon()
		ui_update()

/obj/item/nanite_remote/update_icon()
	. = ..()
	cut_overlays()
	if(obj_flags & EMAGGED)
		add_overlay("nanite_remote_emagged")
	if(locked)
		add_overlay("nanite_remote_locked")

/obj/item/nanite_remote/afterattack(atom/target, mob/user, etc)
	switch(mode)
		if(REMOTE_MODE_OFF)
			return
		if(REMOTE_MODE_SELF)
			to_chat(user, span_notice("You activate [src], signaling the nanites in your bloodstream."))
			signal_mob(user, code, key_name(user))
		if(REMOTE_MODE_TARGET)
			if(isliving(target) && (get_dist(target, get_turf(src)) <= 7))
				to_chat(user, span_notice("You activate [src], signaling the nanites inside [target]."))
				signal_mob(target, code, key_name(user))
		if(REMOTE_MODE_AOE)
			to_chat(user, span_notice("You activate [src], signaling the nanites inside every host around you."))
			for(var/mob/living/L in hearers(7, user))
				signal_mob(L, code, key_name(user))
		if(REMOTE_MODE_RELAY)
			to_chat(user, span_notice("You activate [src], signaling all connected relay nanites."))
			signal_relay(code, relay_code, key_name(user))

/obj/item/nanite_remote/proc/signal_mob(mob/living/M, code, source)
	SEND_SIGNAL(M, COMSIG_NANITE_SIGNAL, code, source)

/obj/item/nanite_remote/proc/signal_relay(code, relay_code, source)
	for(var/X in SSnanites.nanite_relays)
		var/datum/nanite_program/relay/N = X
		N.relay_signal(code, relay_code, source)


/obj/item/nanite_remote/ui_state(mob/user)
	return GLOB.hands_state

/obj/item/nanite_remote/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NaniteRemote")
		ui.open()

/obj/item/nanite_remote/ui_data()
	var/list/data = list()
	data["code"] = code
	data["relay_code"] = relay_code
	data["mode"] = mode
	data["locked"] = locked
	data["saved_settings"] = saved_settings
	data["program_name"] = current_program_name
	data["silicon"] = silicon

	return data

/obj/item/nanite_remote/ui_act(action, params)
	. = ..()
	if(.)
		return
	switch(action)
		if("set_code")
			if(locked)
				return
			var/new_code = text2num(params["code"])
			if(!isnull(new_code))
				new_code = clamp(round(new_code, 1),0,9999)
				code = new_code
			. = TRUE
		if("set_relay_code")
			if(locked)
				return
			var/new_code = text2num(params["code"])
			if(!isnull(new_code))
				new_code = clamp(round(new_code, 1),0,9999)
				relay_code = new_code
			. = TRUE
		if("update_name")
			current_program_name = params["name"]
			. = TRUE
		if("save")
			if(locked)
				return
			var/new_save = list()
			new_save["id"] = last_id + 1
			last_id++
			new_save["name"] = current_program_name
			new_save["code"] = code
			new_save["mode"] = mode
			new_save["relay_code"] = relay_code

			saved_settings += list(new_save)
			. = TRUE
		if("load")
			var/code_id = params["save_id"]
			var/list/setting
			for(var/list/X in saved_settings)
				if(X["id"] == text2num(code_id))
					setting = X
					break
			if(setting)
				code = setting["code"]
				mode = setting["mode"]
				relay_code = setting["relay_code"]
			. = TRUE
		if("remove_save")
			if(locked)
				return
			var/code_id = params["save_id"]
			for(var/list/setting in saved_settings)
				if(setting["id"] == text2num(code_id))
					saved_settings -= list(setting)
					break
			. = TRUE
		if("select_mode")
			if(locked)
				return
			if(silicon && params["mode"] == REMOTE_MODE_SELF)
				return
			mode = params["mode"]
			. = TRUE
		if("lock")
			if(!(obj_flags & EMAGGED) && !silicon)
				locked = TRUE
				update_icon()
			. = TRUE

/obj/item/nanite_remote/cyborg
	name = "cyborg nanite remote"
	desc = "An integrated nanite remote that can signal nanites in crew."
	silicon = TRUE
	req_access = null

/datum/action/innate/internal_nanite_menu
	name = "Nanite Remote Settings"
	desc = "Configure the AI's nanite remote."
	button_icon = 'icons/obj/device.dmi'
	button_icon_state = "nanite_remote"
	var/datum/action/innate/ai/ranged/internal_nanite_remote/remote

/datum/action/innate/internal_nanite_menu/New(datum/action/innate/ai/ranged/internal_nanite_remote/remote_action)
	. = ..()
	remote = remote_action

/datum/action/innate/internal_nanite_menu/on_activate(mob/user, atom/target, trigger_flags)
	remote.ui_interact(owner)
	return TRUE

/datum/action/innate/ai/ranged/internal_nanite_remote
	name = "Nanite Remote"
	desc = "Remotely trigger nanite signals in crew."
	ranged_mousepointer = 'icons/effects/mouse_pointers/override_machine_target.dmi'
	toggleable = FALSE
	var/mode = REMOTE_MODE_OFF
	var/code = 0
	var/relay_code = 0
	var/list/saved_settings = list()
	var/last_save_id = 0
	var/current_program_name = "Program"

/datum/action/innate/ai/ranged/internal_nanite_remote/ui_state(mob/user)
	return GLOB.always_state

/datum/action/innate/ai/ranged/internal_nanite_remote/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NaniteRemote", "Nanite Remote Settings")
		ui.open()

/datum/action/innate/ai/ranged/internal_nanite_remote/ui_data(mob/user)
	return list(
		"code" = code,
		"relay_code" = relay_code,
		"mode" = mode,
		"locked" = FALSE,
		"saved_settings" = saved_settings,
		"program_name" = current_program_name,
		"AI" = TRUE,
	)

/datum/action/innate/ai/ranged/internal_nanite_remote/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(!isAI(usr))
		return
	switch(action)
		if("AItoggle")
			trigger()
			. = TRUE
		if("set_code")
			code = clamp(round(text2num(params["code"]), 1), 0, 9999)
			. = TRUE
		if("set_relay_code")
			relay_code = clamp(round(text2num(params["code"]), 1), 0, 9999)
			. = TRUE
		if("update_name")
			current_program_name = params["name"]
			. = TRUE
		if("save")
			var/list/new_save = list(
				"id" = last_save_id + 1,
				"name" = current_program_name,
				"code" = code,
				"mode" = mode,
				"relay_code" = relay_code,
			)
			last_save_id++
			saved_settings += list(new_save)
			. = TRUE
		if("load")
			var/list/loaded_setting
			for(var/list/setting_entry in saved_settings)
				if(setting_entry["id"] == text2num(params["save_id"]))
					loaded_setting = setting_entry
					break
			if(loaded_setting)
				current_program_name = loaded_setting["name"]
				code = loaded_setting["code"]
				mode = loaded_setting["mode"]
				relay_code = loaded_setting["relay_code"]
			. = TRUE
		if("remove_save")
			for(var/list/setting_entry in saved_settings)
				if(setting_entry["id"] == text2num(params["save_id"]))
					saved_settings -= list(setting_entry)
					break
			. = TRUE
		if("select_mode")
			if(params["mode"] != REMOTE_MODE_SELF)
				mode = params["mode"]
			. = TRUE

/datum/action/innate/ai/ranged/internal_nanite_remote/InterceptClickOn(mob/living/clicker, params, atom/target)
	if(!is_available())
		unset_click_ability(clicker, refund_cooldown = FALSE)
		return FALSE
	if(!target)
		return FALSE
	if(mode == REMOTE_MODE_TARGET && !isliving(target))
		to_chat(clicker, span_warning("The nanite remote can only target living mobs."))
		return TRUE

	var/activation_successful = on_activate(clicker, target, 0)
	if(activation_successful)
		start_cooldown()
		unset_click_ability(clicker, refund_cooldown = FALSE)
		clicker.next_click = world.time + click_cd_override
	return TRUE

/datum/action/innate/ai/ranged/internal_nanite_remote/on_activate(mob/user, atom/target, trigger_flags)
	. = ..()
	switch(mode)
		if(REMOTE_MODE_TARGET)
			if(!isliving(target))
				return FALSE
			var/mob/living/living_target = target
			SEND_SIGNAL(living_target, COMSIG_NANITE_SIGNAL, code, key_name(user))
		if(REMOTE_MODE_AOE)
			for(var/mob/living/host in view(target, 7))
				SEND_SIGNAL(host, COMSIG_NANITE_SIGNAL, code, key_name(user))
		if(REMOTE_MODE_RELAY)
			for(var/relay_entry in SSnanites.nanite_relays)
				var/datum/nanite_program/relay/relay = relay_entry
				relay.relay_signal(code, relay_code, key_name(user))
		else
			return FALSE
	to_chat(user, span_notice("You signal the nanites remotely."))
	return TRUE

/obj/item/nanite_remote/comm
	name = "nanite communication remote"
	desc = "A device that can send text messages to specific programs."
	var/comm_message = ""

/obj/item/nanite_remote/comm/afterattack(atom/target, mob/user, etc)
	switch(mode)
		if(REMOTE_MODE_OFF)
			return
		if(REMOTE_MODE_SELF)
			to_chat(user, span_notice("You activate [src], signaling the nanites in your bloodstream."))
			signal_mob(user, code, comm_message)
		if(REMOTE_MODE_TARGET)
			if(isliving(target) && (get_dist(target, get_turf(src)) <= 7))
				to_chat(user, span_notice("You activate [src], signaling the nanites inside [target]."))
				signal_mob(target, code, comm_message, key_name(user))
		if(REMOTE_MODE_AOE)
			to_chat(user, span_notice("You activate [src], signaling the nanites inside every host around you."))
			for(var/mob/living/L in hearers(7, user))
				signal_mob(L, code, comm_message, key_name(user))
		if(REMOTE_MODE_RELAY)
			to_chat(user, span_notice("You activate [src], signaling all connected relay nanites."))
			signal_relay(code, relay_code, comm_message, key_name(user))

/obj/item/nanite_remote/comm/signal_mob(mob/living/M, code, source)
	SEND_SIGNAL(M, COMSIG_NANITE_COMM_SIGNAL, code, comm_message)

/obj/item/nanite_remote/comm/signal_relay(code, relay_code, source)
	for(var/X in SSnanites.nanite_relays)
		var/datum/nanite_program/relay/N = X
		N.relay_comm_signal(code, relay_code, comm_message)

/obj/item/nanite_remote/comm/ui_data()
	var/list/data = list()
	data["comms"] = TRUE
	data["code"] = code
	data["relay_code"] = relay_code
	data["message"] = comm_message
	data["mode"] = mode
	data["locked"] = locked
	data["saved_settings"] = saved_settings
	data["program_name"] = current_program_name

	return data

/obj/item/nanite_remote/comm/ui_act(action, params)
	. = ..()
	if(.)
		return
	switch(action)
		if("set_message")
			if(locked)
				return
			var/new_message = trim(html_encode(params["value"]))
			if(!new_message)
				return
			if(CHAT_FILTER_CHECK(new_message))
				to_chat(usr, span_warning("Your message contains forbidden words."))
				var/logmsg = "attempted to set a forbidden nanite cloud message with contents: \"[new_message]\". The message was filtered and blocked."
				log_admin_private("[key_name(usr)] [logmsg]")
				message_admins("[ADMIN_LOOKUPFLW(usr)] [logmsg]")
				return
			log_game("[key_name(usr)] set the nanite cloud message to: \"[new_message]\"")
			comm_message = new_message
			. = TRUE

#undef REMOTE_MODE_OFF
#undef REMOTE_MODE_SELF
#undef REMOTE_MODE_TARGET
#undef REMOTE_MODE_AOE
#undef REMOTE_MODE_RELAY
