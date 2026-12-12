GLOBAL_DATUM(ore_silo_default, /obj/machinery/ore_silo)
GLOBAL_LIST_EMPTY(ore_silo_station_candidates)
GLOBAL_LIST_EMPTY(silo_access_logs)

#define ORE_SILO_ID_TOGGLE_COOLDOWN (1 MINUTES)
#define ORE_SILO_BAN_TOGGLE_COOLDOWN (30 SECONDS)
#define ORE_SILO_ACCESS_DENIAL_COOLDOWN (30 SECONDS)
#define ORE_SILO_LOG_MERGE_WINDOW (30 SECONDS)
#define ORE_SILO_ANNOUNCE_BAN_NO_ACCESS (1<<0)
#define ORE_SILO_ANNOUNCE_BAN_QM_TARGET (1<<1)
#define ORE_SILO_ANNOUNCE_BAN_CONFIRMED (1<<2)
#define ORE_SILO_ANNOUNCE_UNBAN_CONFIRMED (1<<3)
#define ORE_SILO_ANNOUNCE_RESTRICT_NO_ACCESS (1<<4)
#define ORE_SILO_ANNOUNCE_RESTRICT_ENABLED (1<<5)
#define ORE_SILO_ANNOUNCE_RESTRICT_DISABLED (1<<6)

/obj/machinery/ore_silo
	name = "ore silo"
	desc = "An all-in-one bluespace storage and transmission system for the station's mineral distribution needs."
	icon = 'icons/obj/mining.dmi'
	icon_state = "silo"
	density = TRUE
	circuit = /obj/item/circuitboard/machine/ore_silo

	var/list/holds = list()
	var/list/datum/component/remote_materials/connected = list()
	var/log_page = 1
	/// Bank account IDs that are banned from using the silo
	var/list/banned_users = list()
	/// Tracks users who recently triggered an access-denial announcement.
	var/list/access_denial_cooldowns
	/// A successful toggle locks the target account's button for all viewers.
	var/list/ban_change_cooldowns
	/// Do we need an ID to use the ore silo?
	var/ID_required = FALSE
	/// The earliest you can toggle between modes
	var/ID_toggle_cooldown_until = 0
	var/obj/item/radio/access_radio
	/// Which announcements each radio channel gets from the silo.
	var/list/radio_channels = list(
		RADIO_CHANNEL_COMMON = NONE,
		RADIO_CHANNEL_COMMAND = NONE,
		RADIO_CHANNEL_SECURITY = NONE,
		RADIO_CHANNEL_SUPPLY = NONE,
	)

/obj/machinery/ore_silo/Initialize(mapload)
	. = ..()
	var/static/list/materials_list = list(
		/datum/material/iron,
		/datum/material/glass,
		/datum/material/copper,
		/datum/material/silver,
		/datum/material/gold,
		/datum/material/diamond,
		/datum/material/plasma,
		/datum/material/uranium,
		/datum/material/bananium,
		/datum/material/titanium,
		/datum/material/bluespace,
		/datum/material/plastic,
		)
	AddComponent(/datum/component/material_container, materials_list, INFINITY, MATCONTAINER_NO_INSERT, /obj/item/stack)
	if(is_station_level(z))
		GLOB.ore_silo_station_candidates += src // We check who are the silos we can make our new default
		if(!GLOB.ore_silo_default)
			claim_default_silo(mapload)

/obj/machinery/ore_silo/Destroy()
	GLOB.ore_silo_station_candidates -= src
	if (GLOB.ore_silo_default == src)
		GLOB.ore_silo_default = null
		for(var/obj/machinery/ore_silo/candidate as anything in GLOB.ore_silo_station_candidates)
			if(QDELETED(candidate) || !is_station_level(candidate.z))
				continue
			if(candidate.claim_default_silo())
				break

	for(var/C in connected)
		var/datum/component/remote_materials/mats = C
		mats.disconnect_from(src)

	connected = null

	var/datum/component/material_container/materials = GetComponent(/datum/component/material_container)
	materials.retrieve_all()
	QDEL_NULL(access_radio)

	return ..()

/obj/machinery/ore_silo/proc/claim_default_silo(mapload = FALSE)
	if(GLOB.ore_silo_default && GLOB.ore_silo_default != src)
		return FALSE
	GLOB.ore_silo_default = src
	if(mapload) // This is our "default" ore silo, it starts with ID requirements on
		ID_required = TRUE
	setup_access_radio()
	return TRUE

/obj/machinery/ore_silo/proc/setup_access_radio()
	if(access_radio)
		return
	access_radio = new(src)
	access_radio.subspace_transmission = TRUE
	access_radio.canhear_range = 0
	access_radio.set_listening(FALSE)
	access_radio.keyslot = new
	access_radio.keyslot.channels[RADIO_CHANNEL_COMMAND] = TRUE
	access_radio.keyslot.channels[RADIO_CHANNEL_SECURITY] = TRUE
	access_radio.keyslot.channels[RADIO_CHANNEL_SUPPLY] = TRUE
	access_radio.recalculateChannels()
	configure_default_announcements_policy()

/obj/machinery/ore_silo/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	for(var/datum/component/remote_materials/mats as anything in connected)
		if(!prob(35))
			continue
		switch(severity)
			if(EMP_HEAVY)
				mats.disconnect_from(src)
				connected -= mats
			if(EMP_LIGHT)
				var/atom/parent = mats.parent
				var/hold_key = "[get_area(parent)]/[mats.category]"
				holds[hold_key] = !holds[hold_key]
	SStgui.update_uis(src)

/obj/machinery/ore_silo/proc/remote_attackby(obj/machinery/M, mob/living/user, obj/item/stack/I, breakdown_flags=NONE)
	if(!can_user_access(user))
		return TRUE
	var/datum/component/material_container/materials = GetComponent(/datum/component/material_container)
	// stolen from /datum/component/material_container/proc/OnAttackBy
	if(user.combat_mode)
		return
	if(I.item_flags & ABSTRACT)
		return
	if(!istype(I) || (I.flags_1 & HOLOGRAM_1) || (I.item_flags & NO_MAT_REDEMPTION))
		to_chat(user, span_warning("[M] won't accept [I]!"))
		return
	var/item_mats = I.get_material_composition(breakdown_flags) & materials.materials
	if(!length(item_mats))
		to_chat(user, span_warning("[I] does not contain sufficient materials to be accepted by [M]."))
		return
	// assumes unlimited space...
	var/amount = I.amount
	// Nearly the same as lathes currently, we show the real amount of sheets instead of the raw amount
	for(var/datum/material/material as anything in item_mats)
		item_mats[material] /= amount
	materials.user_insert(I, user, breakdown_flags)
	silo_log(M, "deposited", amount, "sheets", item_mats, user)
	return TRUE

/obj/machinery/ore_silo/attackby(obj/item/W, mob/user, list/modifiers)
	if(default_deconstruction_screwdriver(user, icon_state, icon_state, W))
		SStgui.update_uis(src)
		return

	if(default_deconstruction_crowbar(W))
		return

	if(!powered())
		return ..()

	if(istype(W, /obj/item/storage/bag/sheetsnatcher))
		return deposit_sheet_snatcher(W, user)

	if(istype(W, /obj/item/stack))
		return remote_attackby(src, user, W)

	return ..()

/obj/machinery/ore_silo/proc/deposit_sheet_snatcher(obj/item/storage/bag/sheetsnatcher/snatcher, mob/living/user)
	if(!can_user_access(user) || user.combat_mode)
		return TRUE

	var/datum/component/material_container/materials = GetComponent(/datum/component/material_container)
	var/total_sheets = 0
	var/list/material_totals = list()
	for(var/obj/item/stack/sheet/sheet as anything in snatcher.contents.Copy())
		if(QDELETED(sheet) || sheet.loc != snatcher || sheet.amount <= 0)
			continue
		if(sheet.item_flags & (ABSTRACT | NO_MAT_REDEMPTION))
			continue

		var/sheet_count = sheet.amount
		var/list/sheet_materials = sheet.get_material_composition(NONE) & materials.materials
		if(!length(sheet_materials))
			continue
		if(!materials.insert_item(sheet, breakdown_flags = NONE))
			continue

		for(var/datum/material/material as anything in sheet_materials)
			material_totals[material] += sheet_materials[material]
		total_sheets += sheet_count
		qdel(sheet)

	if(!total_sheets)
		to_chat(user, span_warning("[snatcher] contains no acceptable sheets."))
		return TRUE
	for(var/datum/material/material as anything in material_totals)
		material_totals[material] /= total_sheets
	silo_log(src, "deposited", total_sheets, "sheets", material_totals, user)
	to_chat(user, span_notice("You deposit [total_sheets] sheets from [snatcher] into [src]."))
	return TRUE

/obj/machinery/ore_silo/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OreSilo", "Ore Silo")
		ui.set_autoupdate(TRUE)
		ui.open()

/obj/machinery/ore_silo/ui_state(mob/user)
	return GLOB.default_state

/obj/machinery/ore_silo/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/spritesheet_batched/sheetmaterials))

/obj/machinery/ore_silo/ui_data(mob/user)
	var/list/data = list()
	var/datum/component/material_container/materials = GetComponent(/datum/component/material_container)
	data["SHEET_MATERIAL_AMOUNT"] = MINERAL_MATERIAL_AMOUNT
	data["materials"] = materials.ui_data(user)
	data["machines"] = list()
	for(var/datum/component/remote_materials/remote as anything in connected)
		var/atom/parent = remote.parent
		var/hold_key = "[get_area(parent)]/[remote.category]"
		data["machines"] += list(list(
			"name" = parent.name,
			"icon" = parent.icon,
			"icon_state" = parent.icon_state,
			"on_hold" = !!holds[hold_key],
			"location" = get_area_name(parent, TRUE),
		))

	var/list/logs = GLOB.silo_access_logs[REF(src)]
	data["logs"] = list()
	for(var/datum/ore_silo_log/entry as anything in logs)
		var/list/material_lines = list()
		for(var/datum/material/material as anything in entry.materials)
			var/sheet_amount = round(entry.materials[material] / MINERAL_MATERIAL_AMOUNT, 0.01)
			material_lines += "[sheet_amount] [material.name] sheets"
		var/list/ban_keys = silo_user_ban_keys(entry.user_data)
		var/is_banned = FALSE
		for(var/ban_key as anything in ban_keys)
			if(ban_key in banned_users)
				is_banned = TRUE
				break
		var/ban_cooldown = 0
		if(length(ban_keys))
			ban_cooldown = ban_cooldown_remaining("[ban_keys[1]]")
		data["logs"] += list(list(
			"ref" = REF(entry),
			"raw_materials" = length(material_lines) ? material_lines.Join(", ") : "No material details",
			"machine_name" = entry.machine_name,
			"area_name" = entry.area_name,
			"action" = entry.action,
			"amount" = entry.amount,
			"time" = entry.timestamp,
			"noun" = entry.noun,
			"user_data" = list(
				"name" = entry.user_data?["name"] ? entry.user_data["name"] : "ID unreadable",
				"assignment" = entry.user_data?["job"] && entry.user_data["job"] != "ID unreadable" && entry.user_data["job"] != "ID_READ_FAILURE" ? entry.user_data["job"] : "",
				"can_be_banned" = !!(src == GLOB.ore_silo_default && length(ban_keys) && !entry.user_data?["chameleon"]),
				"banned" = is_banned,
				"ban_cooldown" = ban_cooldown,
			),
		))
	data["station_silo"] = (src == GLOB.ore_silo_default)
	data["ID_required"] = ID_required
	data["ID_toggle_cooldown"] = max(0, ID_toggle_cooldown_until - world.time)
	return data

/obj/machinery/ore_silo/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui ? ui.user : usr
	if(isobserver(user))
		return TRUE
	switch(action)
		if("remove")
			var/index = text2num(params["id"])
			if(!index || index < 1 || index > length(connected))
				return TRUE
			var/datum/component/remote_materials/remote = connected[index]
			if(!remote)
				return TRUE
			remote.disconnect_from(src)
			connected -= remote
			SStgui.update_uis(src)
			return TRUE
		if("hold")
			var/index = text2num(params["id"])
			if(!index || index < 1 || index > length(connected))
				return TRUE
			var/datum/component/remote_materials/remote = connected[index]
			if(!remote)
				return TRUE
			var/atom/parent = remote.parent
			var/hold_key = "[get_area(parent)]/[remote.category]"
			holds[hold_key] = !holds[hold_key]
			SStgui.update_uis(src)
			return TRUE
		if("eject")
			if(!can_user_access(user))
				return TRUE
			var/datum/material/material = locate(params["ref"])
			var/amount = text2num(params["amount"])
			if(!istype(material) || amount <= 0)
				return TRUE
			var/datum/component/material_container/materials = GetComponent(/datum/component/material_container)
			var/count = materials.retrieve_sheets(amount, material, drop_location())
			if(count)
				var/list/material_list = list()
				material_list[material] = MINERAL_MATERIAL_AMOUNT
				silo_log(src, "ejected", -count, "sheets", material_list, user)
			SStgui.update_uis(src)
			return TRUE
		if("toggle_ban")
			if(src != GLOB.ore_silo_default)
				return TRUE
			return toggle_user_ban(user, params["entry"])
		if("toggle_restrict")
			if(src != GLOB.ore_silo_default)
				return TRUE
			if(!user_has_qm_access(user) && !(obj_flags & EMAGGED))
				to_chat(user, span_warning("You need Quartermaster access to change the ID requirement."))
				announce_access_denial(user, ORE_SILO_ANNOUNCE_RESTRICT_NO_ACCESS, "ACCESS ENFORCEMENT FAILURE: [user] attempted to change the ore silo ID requirement without Quartermaster access.")
				return TRUE
			if(world.time < ID_toggle_cooldown_until)
				SStgui.update_uis(src)
				return TRUE
			ID_required = !ID_required
			ID_toggle_cooldown_until = world.time + ORE_SILO_ID_TOGGLE_COOLDOWN
			var/announcement = ID_required ? ORE_SILO_ANNOUNCE_RESTRICT_ENABLED : ORE_SILO_ANNOUNCE_RESTRICT_DISABLED
			announce_access(announcement, "[user] [ID_required ? "enabled" : "disabled"] the ore silo's ID requirement.")
			SStgui.update_uis(src)
			return TRUE
	return FALSE

/obj/machinery/ore_silo/proc/ban_cooldown_remaining(account_key)
	var/change_until = ban_change_cooldowns?[account_key] || 0
	return max(0, change_until - world.time)

/obj/machinery/ore_silo/proc/announce_access_denial(mob/user, action, message)
	var/user_ref = REF(user)
	if(world.time < (access_denial_cooldowns?[user_ref] || 0))
		return
	LAZYSET(access_denial_cooldowns, user_ref, world.time + ORE_SILO_ACCESS_DENIAL_COOLDOWN)
	announce_access(action, message)

/obj/machinery/ore_silo/proc/toggle_user_ban(mob/user, entry_ref)
	var/list/datum/ore_silo_log/logs = GLOB.silo_access_logs[REF(src)]
	var/datum/ore_silo_log/target_entry = locate(entry_ref) in logs
	var/list/target_user_data = target_entry?.user_data
	var/list/ban_keys = silo_user_ban_keys(target_user_data)
	if(!length(ban_keys) || target_user_data["chameleon"])
		return TRUE
	var/account_key = "[ban_keys[1]]"
	if(ban_cooldown_remaining(account_key))
		to_chat(user, span_warning("Wait before changing this account's ore silo access again."))
		SStgui.update_uis(src)
		return TRUE
	if(!(obj_flags & EMAGGED) && (issilicon(user) || !user_has_qm_access(user)))
		to_chat(user, span_warning("You need Quartermaster access to change silo bans."))
		announce_access_denial(user, ORE_SILO_ANNOUNCE_BAN_NO_ACCESS, "ACCESS ENFORCEMENT FAILURE: [user] attempted to change ore silo access bans without Quartermaster access.")
		return TRUE
	var/list/target_accesses = target_user_data["accesses"]
	var/list/silo_accesses = user_accesses(user)
	if(!(obj_flags & EMAGGED) && target_accesses && (ACCESS_QM in target_accesses) && !(ACCESS_CAPTAIN in silo_accesses))
		to_chat(user, span_warning("Only the Captain can ban a Quartermaster from the ore silo."))
		announce_access_denial(user, ORE_SILO_ANNOUNCE_BAN_QM_TARGET, "ACCESS ENFORCEMENT FAILURE: [user] attempted to ban a Quartermaster from the ore silo.")
		return TRUE
	var/is_banned = FALSE
	for(var/ban_key as anything in ban_keys)
		if(ban_key in banned_users)
			is_banned = TRUE
			break
	if(is_banned)
		for(var/ban_key as anything in ban_keys)
			banned_users -= ban_key
		announce_access(ORE_SILO_ANNOUNCE_UNBAN_CONFIRMED, "[user] unbanned [target_user_data["name"]] from the ore silo.")
	else
		for(var/ban_key as anything in ban_keys)
			banned_users |= ban_key
		announce_access(ORE_SILO_ANNOUNCE_BAN_CONFIRMED, "[user] banned [target_user_data["name"]] from the ore silo.")
	LAZYSET(ban_change_cooldowns, account_key, world.time + ORE_SILO_BAN_TOGGLE_COOLDOWN)
	SStgui.update_uis(src)
	return TRUE

REGISTER_BUFFER_HANDLER(/obj/machinery/ore_silo)

DEFINE_BUFFER_HANDLER(/obj/machinery/ore_silo)
	if (TRY_STORE_IN_BUFFER(buffer_parent, src))
		to_chat(user, span_notice("You log [src] in the [buffer_parent]'s buffer."))
		return COMPONENT_BUFFER_RECEIVED
	return NONE

/obj/machinery/ore_silo/proc/can_user_access(mob/user)
	if(src != GLOB.ore_silo_default || !ID_required || (obj_flags & EMAGGED) || issilicon(user))
		return TRUE
	var/mob/living/carbon/human/human_user = ishuman(user) ? user : null
	var/obj/item/card/id/id_card = human_user?.get_idcard(hand_first = FALSE)
	if(!id_card)
		to_chat(user, span_warning("The ore silo requires a worn ID card with a bank account."))
		return FALSE
	if(istype(id_card, /obj/item/card/id/syndicate))
		return TRUE
	var/list/id_user_data = list(
		"account_id" = id_card.registered_account?.account_id,
	)
	var/list/ban_keys = silo_user_ban_keys(id_user_data)
	for(var/ban_key as anything in ban_keys)
		if(ban_key in banned_users)
			to_chat(user, span_warning("Your ID is banned from using this ore silo."))
			return FALSE
	if(ACCESS_QM in id_card.GetAccess())
		return TRUE
	if(isnull(id_card.registered_account?.account_id))
		to_chat(user, span_warning("The ore silo requires an ID card with a registered bank account."))
		return FALSE
	return TRUE

/obj/machinery/ore_silo/proc/user_has_qm_access(mob/user)
	if(issilicon(user))
		return FALSE
	var/mob/living/carbon/human/human_user = ishuman(user) ? user : null
	var/obj/item/card/id/id_card = human_user?.get_idcard(hand_first = FALSE)
	var/list/accesses = id_card ? id_card.GetAccess() : list()
	return ACCESS_QM in accesses

/obj/machinery/ore_silo/proc/user_accesses(mob/user)
	var/mob/living/carbon/human/human_user = ishuman(user) ? user : null
	var/obj/item/card/id/id_card = human_user?.get_idcard(hand_first = FALSE)
	return id_card?.GetAccess()


/obj/machinery/ore_silo/proc/configure_default_announcements_policy()
	var/all_actions = ORE_SILO_ANNOUNCE_BAN_NO_ACCESS | ORE_SILO_ANNOUNCE_BAN_QM_TARGET | ORE_SILO_ANNOUNCE_BAN_CONFIRMED | ORE_SILO_ANNOUNCE_UNBAN_CONFIRMED | ORE_SILO_ANNOUNCE_RESTRICT_NO_ACCESS | ORE_SILO_ANNOUNCE_RESTRICT_ENABLED | ORE_SILO_ANNOUNCE_RESTRICT_DISABLED
	// Keep Common clear of access enforcement notices.
	radio_channels[RADIO_CHANNEL_COMMON] = NONE
	// Command gets the full audit trail.
	radio_channels[RADIO_CHANNEL_COMMAND] = all_actions
	// Security gets denied attempts, bans, and restriction changes.
	radio_channels[RADIO_CHANNEL_SECURITY] = ORE_SILO_ANNOUNCE_BAN_NO_ACCESS | ORE_SILO_ANNOUNCE_BAN_QM_TARGET | ORE_SILO_ANNOUNCE_BAN_CONFIRMED | ORE_SILO_ANNOUNCE_UNBAN_CONFIRMED | ORE_SILO_ANNOUNCE_RESTRICT_NO_ACCESS | ORE_SILO_ANNOUNCE_RESTRICT_ENABLED | ORE_SILO_ANNOUNCE_RESTRICT_DISABLED
	// Supply gets changes to silo access and restriction settings.
	radio_channels[RADIO_CHANNEL_SUPPLY] = ORE_SILO_ANNOUNCE_BAN_CONFIRMED | ORE_SILO_ANNOUNCE_UNBAN_CONFIRMED | ORE_SILO_ANNOUNCE_RESTRICT_ENABLED | ORE_SILO_ANNOUNCE_RESTRICT_DISABLED

/obj/machinery/ore_silo/proc/announce_access(action, message)
	if((obj_flags & EMAGGED) || !access_radio)
		return
	for(var/channel in radio_channels)
		if(!(action & radio_channels[channel]))
			continue
		var/announcement_delay = 1 SECONDS * radio_channels.Find(channel)
		addtimer(CALLBACK(access_radio, TYPE_PROC_REF(/obj/item, talk_into), src, message, channel), announcement_delay)

/obj/machinery/ore_silo/proc/silo_user_data(mob/user)
	if(!user)
		return list("name" = "Automated Action", "job" = "", "automated" = TRUE)
	var/list/data = list("name" = "ID unreadable", "job" = "")
	if(user)
		data["actor_ref"] = WEAKREF(user)
	if(issilicon(user))
		data["name"] = user.name
		data["job"] = "Silicon"
		data["silicon"] = TRUE
		return data
	if(!ishuman(user))
		return data
	var/mob/living/carbon/human/human_user = user
	var/obj/item/card/id/id_card = human_user.get_idcard(hand_first = FALSE)
	if(!id_card)
		return data
	data["name"] = id_card.registered_name || id_card.name
	data["job"] = id_card.get_assignment() || "Unknown"
	data["account_id"] = id_card.registered_account?.account_id
	data["accesses"] = id_card.GetAccess()?.Copy()
	data["chameleon"] = istype(id_card, /obj/item/card/id/syndicate)
	return data

/obj/machinery/ore_silo/proc/silo_user_ban_keys(list/user_data)
	var/list/ban_keys = list()
	var/account_id = user_data?["account_id"]
	if(isnum(account_id) && account_id)
		ban_keys += account_id
	return ban_keys

/obj/machinery/ore_silo/proc/silo_log(obj/machinery/M, action, amount, noun, list/mats, mob/user, list/user_data_override)
	if (!istype(M) || !islist(mats) || !length(mats))
		return
	var/list/user_data = user_data_override ? user_data_override : silo_user_data(user)
	var/datum/ore_silo_log/entry = new(M, action, amount, noun, mats, user_data)

	var/list/datum/ore_silo_log/logs = GLOB.silo_access_logs[REF(src)]
	if(!LAZYLEN(logs))
		GLOB.silo_access_logs[REF(src)] = logs = list(entry)
	else
		var/datum/ore_silo_log/matched_entry
		for(var/datum/ore_silo_log/existing_entry as anything in logs)
			if(world.time - existing_entry.last_action_time > ORE_SILO_LOG_MERGE_WINDOW)
				break
			if(existing_entry.merge(entry))
				matched_entry = existing_entry
				break
		if(matched_entry)
			logs -= matched_entry
			logs.Insert(1, matched_entry)
			qdel(entry)
		else
			logs.Insert(1, entry)

	SStgui.update_uis(src)
	z_flick("silo_active", src)

/obj/machinery/ore_silo/examine(mob/user)
	. = ..()
	. += span_notice("[src] can be linked to techfabs, circuit printers and protolathes with a multitool.")

/obj/machinery/ore_silo/on_object_saved(depth = 0)
	if(depth >= 10)
		return ""
	var/dat
	var/datum/component/material_container/material_holder = GetComponent(/datum/component/material_container)
	for(var/each in material_holder.materials)
		var/amount = material_holder.materials[each] / MINERAL_MATERIAL_AMOUNT
		var/datum/material/material_datum = each
		while(amount > 0)
			var/amount_in_stack = max(1, min(50, amount))
			amount -= amount_in_stack
			dat += "[dat ? ",\n" : ""][material_datum.sheet_type]{\n\tamount = [amount_in_stack]\n\t}"
	return dat

/datum/ore_silo_log
	var/name  // for VV
	var/formatted  // for display

	var/timestamp
	var/machine_name
	var/area_name
	var/action
	var/noun
	var/amount
	var/last_action_time
	var/list/materials
	var/list/user_data

/datum/ore_silo_log/New(obj/machinery/M, _action, _amount, _noun, list/mats=list(), list/_user_data)
	timestamp = station_time_timestamp()
	machine_name = M.name
	area_name = get_area_name(M, TRUE)
	action = _action
	amount = _amount
	last_action_time = world.time
	noun = _noun
	materials = mats.Copy()
	user_data = _user_data
	for(var/each in materials)
		materials[each] *= abs(_amount)
	format()

/datum/ore_silo_log/proc/merge(datum/ore_silo_log/other)
	if (other == src || action != other.action || noun != other.noun)
		return FALSE
	if (world.time - last_action_time > ORE_SILO_LOG_MERGE_WINDOW)
		return FALSE
	if (machine_name != other.machine_name || area_name != other.area_name)
		return FALSE
	if(isnull(user_data?["account_id"]))
		if(!user_data?["actor_ref"] || user_data["actor_ref"] != other.user_data?["actor_ref"])
			return FALSE
	if(user_data?["account_id"] != other.user_data?["account_id"] || user_data?["name"] != other.user_data?["name"])
		return FALSE

	timestamp = other.timestamp
	last_action_time = world.time
	amount += other.amount
	for(var/each in other.materials)
		materials[each] += other.materials[each]
	format()
	return TRUE

/datum/ore_silo_log/proc/format()
	name = "[machine_name]: [action] [amount]x [noun]"

	var/display_name = html_encode(user_data?["name"] || "ID unreadable")
	var/display_job = html_encode(user_data?["job"] || "")
	var/display_user = length(display_job) ? "[display_name] ([display_job])" : display_name
	var/list/msg = list("([timestamp]) <b>[machine_name]</b> in [area_name]<br>[action] [abs(amount)]x [noun]<br>By: [display_user]<br>")
	var/sep = ""
	for(var/key in materials)
		var/datum/material/M = key
		var/val = round(materials[key]) / MINERAL_MATERIAL_AMOUNT
		msg += sep
		sep = ", "
		msg += "[amount < 0 ? "-" : "+"][val] [M.name]"
	formatted = msg.Join()

#undef ORE_SILO_ID_TOGGLE_COOLDOWN
#undef ORE_SILO_BAN_TOGGLE_COOLDOWN
#undef ORE_SILO_ACCESS_DENIAL_COOLDOWN
#undef ORE_SILO_LOG_MERGE_WINDOW
#undef ORE_SILO_ANNOUNCE_BAN_NO_ACCESS
#undef ORE_SILO_ANNOUNCE_BAN_QM_TARGET
#undef ORE_SILO_ANNOUNCE_BAN_CONFIRMED
#undef ORE_SILO_ANNOUNCE_UNBAN_CONFIRMED
#undef ORE_SILO_ANNOUNCE_RESTRICT_NO_ACCESS
#undef ORE_SILO_ANNOUNCE_RESTRICT_ENABLED
#undef ORE_SILO_ANNOUNCE_RESTRICT_DISABLED
