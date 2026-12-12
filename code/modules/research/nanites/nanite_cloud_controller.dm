/obj/machinery/computer/nanite_cloud_controller
	name = "nanite cloud backup controller"
	desc = "Programs nanite disks, downloads researched programs, and stores and controls nanite cloud backups."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "nanite_cloud_controller"
	circuit = /obj/item/circuitboard/computer/nanite_cloud_controller
	interaction_flags_click = ALLOW_SILICON_REACH

	//these muthafuckas arent supposed to smooth
	base_icon_state = null
	smoothing_flags = NONE
	smoothing_groups = null
	canSmoothWith = null

	var/obj/item/disk/nanite_program/disk
	var/datum/nanite_program/program
	var/list/datum/nanite_cloud_backup/cloud_backups = list()
	var/current_view = 0 //0 is the main menu, any other number is the page of the backup with that ID
	var/datum/techweb/linked_techweb

/obj/machinery/computer/nanite_cloud_controller/LateInitialize()
	. = ..()
	CONNECT_TO_RND_SERVER_ROUNDSTART(linked_techweb, src)

/obj/machinery/computer/nanite_cloud_controller/Destroy()
	QDEL_LIST(cloud_backups) //rip backups
	eject()
	return ..()

/obj/machinery/computer/nanite_cloud_controller/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/disk/nanite_program))
		var/obj/item/disk/nanite_program/N = I
		if (user.transferItemToLoc(N, src))
			to_chat(user, span_notice("You insert [N] into [src]."))
			playsound(src, 'sound/machines/terminal/terminal_insert_disc.ogg', 50, FALSE)
			if(disk)
				eject(user)
			disk = N
			ui_update()
	else
		..()

/obj/machinery/computer/nanite_cloud_controller/click_alt(mob/user)
	if(!disk)
		return NONE
	to_chat(user, span_notice("You take out [disk] from [src]."))
	eject(user)
	return CLICK_ACTION_SUCCESS

/obj/machinery/computer/nanite_cloud_controller/proc/eject(mob/living/user)
	if(!disk)
		return
	if(!istype(user) || !Adjacent(user) ||!user.put_in_active_hand(disk))
		disk.forceMove(drop_location())
	disk = null
	ui_update()

/obj/machinery/computer/nanite_cloud_controller/proc/get_backup(cloud_id)
	for(var/I in cloud_backups)
		var/datum/nanite_cloud_backup/backup = I
		if(backup.cloud_id == cloud_id)
			return backup

/obj/machinery/computer/nanite_cloud_controller/proc/generate_backup(cloud_id, mob/user)
	if(SSnanites.get_cloud_backup(cloud_id, TRUE))
		to_chat(user, span_warning("Cloud ID already registered."))
		return

	var/datum/nanite_cloud_backup/backup = new(src)
	var/datum/component/nanites/cloud_copy = backup.AddComponent(/datum/component/nanites)
	cloud_copy.cloud_id = cloud_id
	backup.cloud_id = cloud_id
	backup.nanites = cloud_copy
	user.investigate_log("created a new nanite cloud backup with id #[cloud_id]", INVESTIGATE_NANITES)
	balloon_alert(user, "created backup")
	ui_update()

/obj/machinery/computer/nanite_cloud_controller/ui_state(mob/user)
	return GLOB.default_state

/obj/machinery/computer/nanite_cloud_controller/ui_interact(mob/user, datum/tgui/ui)
	. = ..()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NaniteCloudControl", "Nanite Programming & Cloud Control")
		ui.open()

/obj/machinery/computer/nanite_cloud_controller/ui_data()
	var/list/data = list()

	data["has_disk"] = !!disk
	data["has_backup"] = disk && length(disk.backup)
	var/datum/nanite_program/P = program
	if(P)
		data["has_program"] = TRUE

		var/list/disk_data = list()

		disk_data["name"] = P.name
		disk_data["desc"] = P.desc
		disk_data["use_rate"] = P.use_rate
		disk_data["can_trigger"] = P.can_trigger
		disk_data["trigger_cost"] = P.trigger_cost
		disk_data["trigger_cooldown"] = P.trigger_cooldown / 10

		disk_data["activated"] = P.activated
		disk_data["activation_code"] = P.activation_code
		disk_data["deactivation_code"] = P.deactivation_code
		disk_data["kill_code"] = P.kill_code
		disk_data["trigger_code"] = P.trigger_code
		disk_data["timer_restart"] = P.timer_restart / 10
		disk_data["timer_shutdown"] = P.timer_shutdown / 10
		disk_data["timer_trigger"] = P.timer_trigger / 10
		disk_data["timer_trigger_delay"] = P.timer_trigger_delay / 10

		var/list/extra_settings = P.get_extra_settings_frontend()
		disk_data["extra_settings"] = extra_settings
		if(LAZYLEN(extra_settings))
			disk_data["has_extra_settings"] = TRUE
		if(istype(P, /datum/nanite_program/sensor))
			var/datum/nanite_program/sensor/sensor = P
			if(sensor.can_rule)
				disk_data["can_rule"] = TRUE

		data["disk"] = disk_data
	else
		data["has_program"] = FALSE

	data["current_view"] = current_view
	if(current_view)
		var/datum/nanite_cloud_backup/backup = get_backup(current_view)
		if(backup)
			var/datum/component/nanites/nanites = backup.nanites
			data["cloud_backup"] = TRUE
			var/list/cloud_programs = list()
			var/id = 1
			for(var/datum/nanite_program/cloud_program_datum in nanites.programs)
				var/list/cloud_program = list()
				cloud_program["name"] = cloud_program_datum.name
				cloud_program["desc"] = cloud_program_datum.desc
				cloud_program["id"] = id
				cloud_program["use_rate"] = cloud_program_datum.use_rate
				cloud_program["can_trigger"] = cloud_program_datum.can_trigger
				cloud_program["trigger_cost"] = cloud_program_datum.trigger_cost
				cloud_program["trigger_cooldown"] = cloud_program_datum.trigger_cooldown / 10
				cloud_program["activated"] = cloud_program_datum.activated
				cloud_program["timer_restart"] = cloud_program_datum.timer_restart / 10
				cloud_program["timer_shutdown"] = cloud_program_datum.timer_shutdown / 10
				cloud_program["timer_trigger"] = cloud_program_datum.timer_trigger / 10
				cloud_program["timer_trigger_delay"] = cloud_program_datum.timer_trigger_delay / 10

				cloud_program["activation_code"] = cloud_program_datum.activation_code
				cloud_program["deactivation_code"] = cloud_program_datum.deactivation_code
				cloud_program["kill_code"] = cloud_program_datum.kill_code
				cloud_program["trigger_code"] = cloud_program_datum.trigger_code

				var/list/rules = list()
				var/rule_id = 1
				for(var/datum/nanite_rule/nanite_rule as anything in cloud_program_datum.rules)
					rules += list(list(
						"display" = nanite_rule.display(),
						"program_id" = id,
						"id" = rule_id,
						"combinable" = nanite_rule.combinable,
					))
					rule_id++

				cloud_program["rules"] = rules
				if(LAZYLEN(rules))
					cloud_program["has_rules"] = TRUE

				var/list/extra_settings = cloud_program_datum.get_extra_settings_frontend()
				cloud_program["extra_settings"] = extra_settings
				if(LAZYLEN(extra_settings))
					cloud_program["has_extra_settings"] = TRUE
				id++
				cloud_programs += list(cloud_program)
			data["cloud_programs"] = cloud_programs
	else
		var/list/backup_list = list()
		for(var/datum/nanite_cloud_backup/backup as anything in cloud_backups)
			backup_list += backup.cloud_id
		data["cloud_backups"] = backup_list
	return data

/obj/machinery/computer/nanite_cloud_controller/ui_static_data(mob/user)
	var/list/data = list("programs" = list(), "program_categories" = list())
	var/list/categories = list()
	if(!linked_techweb)
		return data
	for(var/design_path in linked_techweb.researched_designs)
		if(!ispath(design_path, /datum/design/nanites))
			continue
		var/datum/design/nanites/design = SSresearch.techweb_designs[design_path]
		data["programs"] += list(list(
			"path" = design.type,
			"name" = design.name,
			"desc" = design.desc,
		))
		var/category = design.category[1] || "Other"
		categories[category] ||= list()
		categories[category] += list(list(
			"path" = design.type,
			"name" = design.name,
			"desc" = design.desc,
		))
	data["program_categories"] = categories
	return data

/obj/machinery/computer/nanite_cloud_controller/ui_act(action, params)
	. = ..()
	if(.)
		return

	switch(action)
		if("eject")
			eject(usr)
			. = TRUE
		if("download")
			if(!linked_techweb)
				return
			var/design_path = text2path(params["program_path"])
			if(!ispath(design_path, /datum/design/nanites) || !linked_techweb.researched_designs[design_path])
				return
			var/datum/design/nanites/downloaded = SSresearch.techweb_designs[design_path]
			QDEL_NULL(program)
			program = new downloaded.program_type
			playsound(src, 'sound/machines/terminal/terminal_prompt.ogg', 25, FALSE)
			. = TRUE
		if("clear")
			if(!program)
				return
			QDEL_NULL(program)
			. = TRUE
		if("toggle_active")
			if(program)
				program.activated = !program.activated
				. = TRUE
		if("set_code")
			if(program)
				var/new_code = clamp(round(text2num(params["code"]), 1), 0, 9999)
				switch(params["target_code"])
					if("activation")
						program.activation_code = new_code
					if("deactivation")
						program.deactivation_code = new_code
					if("kill")
						program.kill_code = new_code
					if("trigger")
						program.trigger_code = new_code
				. = TRUE
		if("set_extra_setting")
			if(program)
				program.set_extra_setting(params["target_setting"], params["value"])
				. = TRUE
		if("set_delay")
			if(program)
				var/delay = clamp(round(text2num(params["delay"]), 1), 0, 3600) * 10
				switch(params["target_delay"])
					if("restart")
						program.timer_restart = delay
					if("shutdown")
						program.timer_shutdown = delay
					if("trigger")
						program.timer_trigger = delay
					if("trigger_delay")
						program.timer_trigger_delay = delay
				. = TRUE
		if("store_backup")
			var/backup_id = text2num(params["backup_id"]) || current_view
			if(!disk || !backup_id)
				return
			var/datum/nanite_cloud_backup/backup = get_backup(backup_id)
			if(backup)
				QDEL_LIST(disk.backup)
				for(var/datum/nanite_program/program_to_copy in backup.nanites.programs)
					disk.backup += program_to_copy.copy()
				balloon_alert(usr, "saved cloud to disk")
				. = TRUE
		if("load_backup")
			var/backup_id = text2num(params["backup_id"]) || current_view
			if(!disk || !length(disk.backup) || !backup_id)
				return
			var/datum/nanite_cloud_backup/backup = get_backup(backup_id)
			if(backup)
				for(var/datum/nanite_program/existing_program in backup.nanites.programs)
					qdel(existing_program)
				for(var/datum/nanite_program/program_to_copy in disk.backup)
					backup.nanites.add_program(null, program_to_copy.copy())
				balloon_alert(usr, "loaded disk backup")
				. = TRUE
		if("set_view")
			current_view = text2num(params["view"])
			. = TRUE
		if("create_backup")
			var/cloud_id = text2num(params["value"])
			if(!isnull(cloud_id))
				playsound(src, 'sound/machines/terminal/terminal_prompt.ogg', 50, FALSE)
				cloud_id = clamp(round(cloud_id, 1),1,100)
				generate_backup(cloud_id, usr)
				. = TRUE
		if("delete_backup")
			var/datum/nanite_cloud_backup/backup = get_backup(current_view)
			if(backup)
				playsound(src, 'sound/machines/terminal/terminal_prompt.ogg', 50, FALSE)
				qdel(backup)
				usr.investigate_log(" deleted the nanite cloud backup #[current_view]", INVESTIGATE_NANITES)
				balloon_alert(usr, "deleted backup")
				. = TRUE
		if("upload_program")
			if(program)
				var/datum/nanite_cloud_backup/backup = get_backup(current_view)
				if(backup)
					playsound(src, 'sound/machines/terminal/terminal_prompt.ogg', 50, FALSE)
					var/datum/component/nanites/nanites = backup.nanites
					nanites.add_program(null, program.copy())
					usr.investigate_log(" uploaded program [program.name] to cloud #[current_view]", INVESTIGATE_NANITES)
					balloon_alert(usr, "uploaded program")
					. = TRUE
		if("remove_program")
			var/datum/nanite_cloud_backup/backup = get_backup(current_view)
			if(backup)
				playsound(src, 'sound/machines/terminal/terminal_prompt.ogg', 50, FALSE)
				var/datum/component/nanites/nanites = backup.nanites
				var/datum/nanite_program/P = nanites.programs[text2num(params["program_id"])]
				usr.investigate_log(" deleted program [P.name] from cloud #[current_view]", INVESTIGATE_NANITES)
				balloon_alert(usr, "removed program")
				qdel(P)
				. = TRUE
		if("add_rule")
			if(program && istype(program, /datum/nanite_program/sensor))
				var/datum/nanite_program/sensor/rule_template = program
				if(!rule_template.can_rule)
					return
				var/datum/nanite_cloud_backup/backup = get_backup(current_view)
				if(backup)
					playsound(src, 'sound/machines/terminal/terminal_prompt.ogg', 50, 0)
					var/datum/component/nanites/nanites = backup.nanites
					var/datum/nanite_program/P = nanites.programs[text2num(params["program_id"])]
					var/datum/nanite_rule/rule = rule_template.make_rule(P)
					balloon_alert(usr, "added rule")

					usr.investigate_log(" added rule [rule.display()] to program [P.name] in cloud #[current_view]", INVESTIGATE_NANITES)
					. = TRUE
		if("remove_rule")
			var/datum/nanite_cloud_backup/backup = get_backup(current_view)
			if(backup)
				playsound(src, 'sound/machines/terminal/terminal_prompt.ogg', 50, 0)
				var/datum/component/nanites/nanites = backup.nanites
				var/datum/nanite_program/P = nanites.programs[text2num(params["program_id"])]
				var/rule_id = text2num(params["rule_id"])
				if(!P || !rule_id || rule_id < 1 || rule_id > length(P.rules))
					return
				var/datum/nanite_rule/rule = P.rules[rule_id]
				if(!rule)
					return
				rule.remove()
				balloon_alert(usr, "removed rule")

				usr.investigate_log(" removed rule [rule.display()] from program [P.name] in cloud #[current_view]", INVESTIGATE_NANITES)
				. = TRUE
		if("combine_rules")
			var/datum/nanite_cloud_backup/backup = get_backup(current_view)
			if(backup)
				playsound(src, 'sound/machines/terminal/terminal_prompt.ogg', 50, 0)
				var/datum/component/nanites/nanites = backup.nanites
				var/datum/nanite_program/program = nanites.programs[text2num(params["program_id"])]
				if(!program)
					return
				if(!islist(params["rule_ids"]))
					return
				if(length(params["rule_ids"]) <= 1)
					to_chat(usr, span_warning("Warning: you need to combine at least 2 rules."))
					balloon_alert(usr, "not enough rules to combine")
					return
				if(length(params["rule_ids"]) > 5)
					to_chat(usr, span_warning("Warning: cannot combine more than 5 rules."))
					balloon_alert(usr, "too many rules to combine")
					return
				var/list/datum/nanite_rule/rules_to_copy = list()
				var/list/rule_displays = list()
				for(var/rule_id in params["rule_ids"])
					var/numeric_rule_id = text2num(rule_id)
					if(!numeric_rule_id || numeric_rule_id < 1 || numeric_rule_id > length(program.rules))
						continue
					var/datum/nanite_rule/rule = program.rules[numeric_rule_id]
					if(!rule)
						continue
					if(!rule.combinable)
						balloon_alert(usr, "rules cannot be combined")
						to_chat(usr, span_warning("Warning: rule '[rule.display()]' cannot be combined."))
						return
					rule_displays += rule.display()
					rules_to_copy += rule
				if(!length(rules_to_copy))
					balloon_alert(usr, "no rules to combine")
					to_chat(usr, span_warning("Warning: no rules to combine!"))
					return
				var/list/datum/nanite_rule/copied_rules = list()
				for(var/R in rules_to_copy)
					var/datum/nanite_rule/rule = R
					var/datum/nanite_rule/copied_rule = rule.copy_to(null, FALSE)
					copied_rule.program = program
					copied_rules += copied_rule
				var/datum/nanite_rule/combined/combined_rule = new(program, TRUE, copied_rules, params["op"])
				for(var/datum/nanite_rule/rule_to_remove as anything in rules_to_copy)
					program.rules -= rule_to_remove
					rule_to_remove.program = null
					qdel(rule_to_remove)
				balloon_alert(usr, "rules combined")
				investigate_log("[key_name(usr)] combined rules [english_list(rule_displays)] from program [program.name] in cloud #[current_view]", INVESTIGATE_NANITES)
				. = TRUE

/datum/nanite_cloud_backup
	var/cloud_id = 0
	var/datum/component/nanites/nanites
	var/obj/machinery/computer/nanite_cloud_controller/storage

/datum/nanite_cloud_backup/New(obj/machinery/computer/nanite_cloud_controller/_storage)
	storage = _storage
	storage.cloud_backups += src
	SSnanites.cloud_backups += src

/datum/nanite_cloud_backup/Destroy()
	storage.cloud_backups -= src
	SSnanites.cloud_backups -= src
	return ..()
