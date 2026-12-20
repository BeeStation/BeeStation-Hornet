/// Both rendering and dispatch use this fixed allowlist. Never call a proc by a supplied name.
/proc/vv_quick_action(target_type, rights, label, tip, confirm = FALSE)
	return list("type" = target_type, "rights" = rights, "label" = label, "tip" = tip, "confirm" = confirm)

/proc/vv_quick_actions()
	// Display order after filtering by type and rights. Keep generic damage actions last.
	var/static/list/actions = list(
		VV_HK_CALLPROC = vv_quick_action(/datum, R_DEBUG, "Call Proc", "Choose a proc and arguments to run on this datum."),
		"icon" = vv_quick_action(/atom, R_VAREDIT | R_DEBUG, "Update Icon", "Refresh this atom's appearance."),

		"say" = vv_quick_action(/atom/movable, R_FUN | R_DEBUG, "Say", "Make this target speak a message."),
		"emote" = vv_quick_action(/mob/living, R_FUN | R_DEBUG, "Emote", "Make this mob perform a custom emote."),

		"revive" = vv_quick_action(/mob/living, R_ADMIN | R_DEBUG, "Aheal", "Fully heal and revive this mob (admin heal).", TRUE),
		"heart" = vv_quick_action(/mob/living/carbon/human, R_ADMIN, "Cure Heart", "Stop this human's heart attack."),
		"paralyze" = vv_quick_action(/mob/living, R_FUN | R_DEBUG, "Paralyze", "Paralyze this mob for a chosen number of seconds."),

		"laws" = vv_quick_action(/mob/living/silicon, R_ADMIN, "State Laws", "Make this silicon state its laws."),
		"lockdown" = vv_quick_action(/mob/living/silicon/robot, R_ADMIN, "Lockdown", "Toggle cyborg lockdown."),
		"power" = vv_quick_action(/mob/living/silicon/ai, R_ADMIN, "Restore Power", "End the AI's power restoration routine."),
		"core" = vv_quick_action(/mob/living/silicon/ai, R_ADMIN, "Core Return", "Return the AI's view to its core."),
		"emag" = vv_quick_action(/mob/living/silicon/robot, R_FUN | R_DEBUG, "Emag", "Toggle the cyborg's emagged state.", TRUE),
		"reset_model" = vv_quick_action(/mob/living/silicon/robot, R_FUN | R_DEBUG, "Reset Model", "Reset the cyborg's model.", TRUE),

		"transfer" = vv_quick_action(/datum/mind, R_SPAWN | R_DEBUG, "Transfer To…", "Move this mind and its key to another mob.", TRUE),
		"antags" = vv_quick_action(/datum/mind, R_FUN | R_DEBUG, "Clear Antags", "Remove all antagonist roles from this mind.", TRUE),

		"reset_fire" = vv_quick_action(/datum/controller/subsystem, R_DEBUG, "Reset Fire", "Recalculate the next fire time from now."),
		"postpone" = vv_quick_action(/datum/controller/subsystem, R_DEBUG, "Postpone", "Skip a chosen number of subsystem cycles."),

		"open" = vv_quick_action(/obj/machinery/door/airlock, R_ADMIN | R_DEBUG, "Open", "Open this airlock."),
		"close" = vv_quick_action(/obj/machinery/door/airlock, R_ADMIN | R_DEBUG, "Close", "Close this airlock."),
		"bolt" = vv_quick_action(/obj/machinery/door/airlock, R_ADMIN | R_DEBUG, "Bolt", "Raise or lower the airlock bolts."),
		"shock" = vv_quick_action(/obj/machinery/door/airlock, R_FUN | R_DEBUG, "Electrify", "Turn shocks off or electrify for 30 seconds or permanently.", TRUE),

		"breaker" = vv_quick_action(/obj/machinery/power/apc, R_DEBUG | R_ADMIN, "Breaker", "Toggle the APC's main breaker."),
		"fail" = vv_quick_action(/obj/machinery/power/apc, R_FUN | R_DEBUG, "Energy Fail", "Request a 30-second power failure in this area.", TRUE),
		"overload" = vv_quick_action(/obj/machinery/power/apc, R_FUN | R_DEBUG, "Overload", "Overload the area's lighting.", TRUE),
		"lights" = vv_quick_action(/obj/machinery/power/apc, R_FUN | R_DEBUG, "Break Lights", "Break the lights in this area.", TRUE),

		"restore" = vv_quick_action(/obj/machinery/power/smes, R_DEBUG | R_VAREDIT, "Restore", "Reclaim unused output from the power network."),

		"valve" = vv_quick_action(/obj/machinery/portable_atmospherics/canister, R_FUN | R_DEBUG, "Toggle Valve", "Open or close the canister valve."),
		"disconnect" = vv_quick_action(/obj/machinery/portable_atmospherics/canister, R_DEBUG | R_ADMIN, "Disconnect", "Disconnect the canister from its port."),
		"eject" = vv_quick_action(/obj/machinery/portable_atmospherics/canister, R_DEBUG | R_ADMIN, "Eject Tank", "Eject the canister's attached tank."),
		"rupture" = vv_quick_action(/obj/machinery/portable_atmospherics/canister, R_DEBUG | R_FUN, "Break", "Break the canister and release its gas.", TRUE),

		"calibrate" = vv_quick_action(/obj/item/xenoartifact, R_FUN | R_DEBUG, "Calibrate", "Calibrate the artifact."),
		"calcify" = vv_quick_action(/obj/item/xenoartifact, R_FUN | R_DEBUG, "Calcify", "Calcify the artifact, ignoring cooldown."),
		"trigger" = vv_quick_action(/obj/item/xenoartifact, R_FUN | R_DEBUG, "Trigger", "Force the artifact to activate.", TRUE),

		"arm" = vv_quick_action(/obj/item/grenade, R_FUN | R_DEBUG, "Arm 3s", "Arm the grenade with a three-second fuse.", TRUE),
		"prime" = vv_quick_action(/obj/item/grenade, R_FUN | R_DEBUG, "Prime", "Trigger the grenade immediately.", TRUE),

		"toggle" = vv_quick_action(/obj/structure/closet, R_ADMIN | R_DEBUG, "Open/Close", "Open or close this closet."),
		"lock" = vv_quick_action(/obj/structure/closet, R_ADMIN | R_DEBUG, "Lock", "Lock or unlock this closet."),
		"bust" = vv_quick_action(/obj/structure/closet, R_FUN | R_DEBUG, "Bust Open", "Force this closet open."),

		"repair" = vv_quick_action(/datum/wires, R_ADMIN | R_DEBUG, "Repair All", "Repair all cut wires."),
		"cut" = vv_quick_action(/datum/wires, R_FUN | R_DEBUG, "Cut All", "Cut all wires on this device.", TRUE),

		"evac" = vv_quick_action(/datum/controller/subsystem/shuttle, R_ADMIN, "Cancel Evac", "Recall the emergency shuttle if possible.", TRUE),
		"stop" = vv_quick_action(/obj/docking_port/mobile, R_ADMIN, "Stop", "Cancel this shuttle's current call."),

		"fix" = vv_quick_action(/obj/machinery, R_DEBUG | R_VAREDIT, "Fix", "Repair this machine."),
		"break" = vv_quick_action(/obj/machinery, R_FUN | R_DEBUG, "Break", "Break this machine.", TRUE),
		"ex" = vv_quick_action(/atom, R_FUN | R_DEBUG, "Ex", "Apply explosion damage at a chosen severity.", TRUE),
		"emp" = vv_quick_action(/atom, R_FUN | R_DEBUG, "EMP", "Apply an EMP at a chosen severity.", TRUE),
		"death" = vv_quick_action(/mob/living, R_FUN | R_DEBUG, "Death", "Kill this mob.", TRUE),
		"gib" = vv_quick_action(/mob/living, R_FUN | R_DEBUG, "Gib", "Tear this mob into gibs.", TRUE),
		"dust" = vv_quick_action(/mob/living, R_FUN | R_DEBUG, "Dust", "Reduce this mob to dust.", TRUE),
	)
	return actions

/datum/proc/vv_quick_matches(action, list/spec)
	if(!spec || !istype(src, spec["type"]))
		return FALSE
	// Emergency recall must go through cancelEvac() and its canRecall() check.
	if(action == "stop" && istype(src, /obj/docking_port/mobile/emergency))
		return FALSE
	// atom_break() on a canister also releases its gas. Require the specific Break action.
	if(action == "break" && istype(src, /obj/machinery/portable_atmospherics/canister))
		return FALSE
	if(spec["type"] == /obj/item/xenoartifact && !GetComponent(/datum/component/xenoartifact))
		return FALSE
	return TRUE

/datum/proc/vv_quick_label(action, list/spec)
	switch(action)
		if("lockdown")
			var/mob/living/silicon/robot/robot = src
			return robot.lockcharge ? "Unlock" : "Lockdown"
		if("bolt")
			var/obj/machinery/door/airlock/airlock = src
			return airlock.locked ? "Unbolt" : "Bolt"
		if("lock")
			var/obj/structure/closet/closet = src
			return closet.locked ? "Unlock" : "Lock"
	return spec["label"]

/// The action mask is any-of. Transferring a key also requires variable editing.
/proc/vv_quick_allowed(action, list/spec, rights)
	return (rights & spec["rights"]) && (action != "transfer" || (rights & R_VAREDIT))

/proc/vv_summary_quick(datum/target, rights)
	if(!rights || QDELETED(target))
		return ""
	var/list/actions = vv_quick_actions()
	var/list/links = list()
	var/list/tips = list()
	var/url = "byond://?_src_=vars;[HrefToken()];[VV_HK_TARGET]=[REF(target)];[VV_HK_SUMMARY_QUICK]="
	for(var/action in actions)
		var/list/spec = actions[action]
		if(!vv_quick_allowed(action, spec, rights) || !target.vv_quick_matches(action, spec))
			continue
		tips[action] = spec["tip"]
		links += "<a class='vv-btn' data-q='[action]' href='[url][action]'>[target.vv_quick_label(action, spec)]</a>"
	if(!length(links))
		return ""
	return "<li id='vv-quick' data-tips='[html_encode(json_encode(tips))]'>Quick: [links.Join(" ")]</li>"

/// view_var_Topic has already checked the current holder and CheckAdminHref.
/datum/proc/vv_do_quick(action)
	if(!istext(action))
		return
	var/list/actions = vv_quick_actions()
	var/list/spec = actions[action]
	if(QDELETED(src) || !vv_quick_matches(action, spec) || !vv_quick_allowed(action, spec, usr?.client?.holder?.rank?.rights))
		return
	if(action == VV_HK_CALLPROC)
		// The debug verb collects arguments and logs the actual call.
		usr.client.callproc_datum(src)
		return

	var/value
	var/message
	var/mob/destination
	var/displaced_key
	var/detail = ""
	var/list/options
	switch(action)
		if("say", "emote")
			message = tgui_input_text(usr, "What should [src] [action]?", "VV summary", max_length = MAX_MESSAGE_LEN)
			if(!message)
				return
			detail = ": [vv_summary_text(message)]"
		if("ex")
			options = list("Devastate" = EXPLODE_DEVASTATE, "Heavy" = EXPLODE_HEAVY, "Light" = EXPLODE_LIGHT)
		if("emp")
			options = list("Heavy" = EMP_HEAVY, "Light" = EMP_LIGHT)
		if("shock")
			options = list("Off (0)" = MACHINE_NOT_ELECTRIFIED, "30s" = 30, "Permanent (-1)" = MACHINE_ELECTRIFIED_PERMANENT)
		if("paralyze", "postpone")
			var/paralyze = action == "paralyze"
			var/unit = paralyze ? "seconds" : "cycles"
			value = tgui_input_number(usr, "How many [unit]?", spec["label"], paralyze ? 5 : 1, min_value = 1)
			if(!IS_FINITE(value) || value < 1 || value != round(value))
				return
			detail = " for [value] [unit]"
		if("transfer")
			destination = input(usr, "Choose a mob to receive this mind.", "Transfer mind") as null|mob in GLOB.mob_list
			if(QDELETED(destination))
				return
			detail = " to [destination] ([REF(destination)])"
			displaced_key = destination.client?.key || destination.key
			if(displaced_key)
				detail += "\nWARNING: This will displace [displaced_key]."

	if(options)
		var/choice = tgui_input_list(usr, "Choose a setting for [src].", spec["label"], options)
		if(!(choice in options))
			return
		value = options[choice]
		detail = " ([choice])"
	if(spec["confirm"])
		if(QDELETED(src) || !usr?.client?.holder)
			return
		if(!vv_confirm("[spec["tip"]]\nTarget: [src] ([REF(src)])[detail]", spec["label"]))
			return

	// Prompts can sleep. Revalidate the target, component, destination and permissions.
	if(QDELETED(src) || !vv_quick_allowed(action, spec, usr?.client?.holder?.rank?.rights) || !vv_quick_matches(action, spec))
		return
	if(action == "transfer" && (QDELETED(destination) || !(destination in GLOB.mob_list) || displaced_key != (destination.client?.key || destination.key)))
		return
	if(action == "say" || action == "emote")
		log_admin("[key_name(usr)] forced [key_name(src)] to [action][detail]")
		message_admins(span_adminnotice("[key_name_admin(usr)] forced [key_name_admin(src)] to [action][detail]"))
	else
		var/audit = "used VV [spec["label"]] on [src] ([REF(src)])[detail]"
		log_admin("[key_name(usr)] [audit]")
		if(spec["confirm"] || (spec["rights"] & R_FUN))
			message_admins(span_adminnotice("[key_name_admin(usr)] [audit]"))
	switch(action)
		if("say")
			var/atom/movable/speaker = src
			speaker.say(html_decode(message), forced = "admin speech")
		if("icon")
			var/atom/subject = src
			subject.update_appearance()
		if("ex")
			var/atom/subject = src
			subject.ex_act(value)
		if("emp")
			var/atom/subject = src
			subject.emp_act(value)
		if("emote")
			var/mob/living/living = src
			living.emote("me", EMOTE_AUDIBLE, html_encode(html_decode(message)), intentional = TRUE)
		if("revive")
			var/mob/living/living = src
			living.revive(ADMIN_HEAL_ALL)
		if("paralyze")
			var/mob/living/living = src
			living.Paralyze(value SECONDS)
		if("death")
			var/mob/living/living = src
			living.death()
		if("gib")
			var/mob/living/living = src
			living.gib()
		if("dust")
			var/mob/living/living = src
			living.dust()
		if("laws")
			var/mob/living/silicon/silicon = src
			silicon.statelaws()
		if("lockdown")
			var/mob/living/silicon/robot/robot = src
			robot.SetLockdown(!robot.lockcharge)
		if("emag")
			var/mob/living/silicon/robot/robot = src
			robot.SetEmagged(!robot.emagged)
		if("reset_model")
			var/mob/living/silicon/robot/robot = src
			robot.ResetModel()
		if("power")
			var/mob/living/silicon/ai/ai = src
			ai.ai_restore_power()
		if("core")
			var/mob/living/silicon/ai/ai = src
			ai.corereturn()
		if("heart")
			var/mob/living/carbon/human/human = src
			human.set_heartattack(FALSE)
		if("antags")
			var/datum/mind/mind = src
			mind.remove_all_antag_datums()
		if("transfer")
			var/datum/mind/mind = src
			mind.transfer_to(destination, TRUE)
		if("reset_fire")
			var/datum/controller/subsystem/subsystem = src
			subsystem.update_nextfire(TRUE)
		if("postpone")
			var/datum/controller/subsystem/subsystem = src
			subsystem.postpone(value)
		if("evac")
			var/datum/controller/subsystem/shuttle/shuttle = src
			shuttle.cancelEvac(usr)
		if("stop")
			var/obj/docking_port/mobile/mobile = src
			mobile.cancel()
		if("break")
			var/obj/machinery/machine = src
			machine.atom_break()
		if("fix")
			var/obj/machinery/machine = src
			machine.atom_fix()
		if("open")
			var/obj/machinery/door/airlock/airlock = src
			airlock.open()
		if("close")
			var/obj/machinery/door/airlock/airlock = src
			airlock.close()
		if("bolt")
			var/obj/machinery/door/airlock/airlock = src
			airlock.set_bolt(!airlock.locked)
		if("shock")
			var/obj/machinery/door/airlock/airlock = src
			airlock.set_electrified(value, usr)
		if("breaker")
			var/obj/machinery/power/apc/apc = src
			apc.toggle_breaker(usr)
		if("fail")
			var/obj/machinery/power/apc/apc = src
			apc.energy_fail(30 SECONDS)
		if("overload")
			var/obj/machinery/power/apc/apc = src
			apc.overload_lighting()
		if("lights")
			var/obj/machinery/power/apc/apc = src
			apc.break_lights()
		if("restore")
			var/obj/machinery/power/smes/smes = src
			smes.restore()
		if("valve")
			var/obj/machinery/portable_atmospherics/canister/canister = src
			canister.toggle_valve(usr, FALSE)
		if("rupture")
			var/obj/machinery/portable_atmospherics/canister/canister = src
			canister.canister_break()
		if("eject")
			var/obj/machinery/portable_atmospherics/canister/canister = src
			canister.eject_tank(usr, FALSE)
		if("disconnect")
			var/obj/machinery/portable_atmospherics/canister/canister = src
			canister.disconnect()
		if("trigger", "calibrate", "calcify")
			var/datum/component/xenoartifact/component = GetComponent(/datum/component/xenoartifact)
			switch(action)
				if("trigger")
					component?.trigger(TRUE)
				if("calibrate")
					component?.calibrate()
				if("calcify")
					component?.calcify(TRUE)
		if("prime")
			var/obj/item/grenade/grenade = src
			grenade.prime()
		if("arm")
			var/obj/item/grenade/grenade = src
			grenade.preprime(null, 3 SECONDS, msg = FALSE)
		if("toggle")
			var/obj/structure/closet/closet = src
			closet.toggle(usr)
		if("lock")
			var/obj/structure/closet/closet = src
			if(closet.locked)
				closet.unlock()
			else
				closet.lock()
		if("bust")
			var/obj/structure/closet/closet = src
			closet.bust_open()
		if("repair")
			var/datum/wires/wires = src
			wires.repair()
		if("cut")
			var/datum/wires/wires = src
			wires.cut_all(usr)
