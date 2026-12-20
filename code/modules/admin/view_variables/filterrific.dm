/datum/filter_editor
	var/atom/target

/datum/filter_editor/New(atom/target)
	src.target = target

/datum/filter_editor/ui_state(mob/user)
	return ADMIN_STATE(R_ADMIN | R_DEBUG)

/datum/filter_editor/proc/can_edit(mob/user)
	return !QDELETED(target) && check_rights_for(user?.client, R_VAREDIT) && check_rights_for(user.client, R_ADMIN | R_DEBUG)

/datum/filter_editor/ui_status(mob/user, datum/ui_state/state)
	if(!can_edit(user))
		return UI_CLOSE
	return ..()

/datum/filter_editor/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Filteriffic")
		ui.open()

/datum/filter_editor/ui_static_data(mob/user)
	var/list/data = list()
	data["filter_info"] = GLOB.master_filter_info
	return data

/datum/filter_editor/ui_data()
	var/list/data = list()
	data["target_name"] = target.name
	var/list/filters = target.filter_data?.Copy()
	for(var/filter_name in filters)
		var/list/entry = filters[filter_name]
		if(entry["type"] == "bloom" && entry["threshold"] && isnull(entry["alpha"]))
			// BYOND takes alpha from the threshold color unless it is explicitly overridden.
			var/datum/mirage_type/filter/bloom/glow = target.get_filter(filter_name)
			filters[filter_name] = entry.Copy()
			filters[filter_name]["alpha"] = glow?.alpha
	data["target_filter_data"] = filters
	return data

/datum/filter_editor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !can_edit(usr))
		return

	var/filter_name = params["name"]
	var/list/current
	if(action != "mass_apply")
		if(!istext(filter_name) || !length(trim(filter_name)))
			return FALSE
		current = target.filter_data?[filter_name]
		if(!current && action != "add_filter")
			return FALSE

	switch(action)
		if("add_filter")
			var/filter_type = params["type"]
			if(!istext(filter_type) || !GLOB.master_filter_info[filter_type] || !IS_FINITE(params["priority"]))
				return FALSE
			while(target.filter_data?[filter_name])
				filter_name = "[filter_name]-dupe"
			target.add_filter(filter_name, params["priority"], list("type" = filter_type))
		if("remove_filter")
			target.remove_filter(filter_name)
		if("rename_filter")
			var/new_name = params["new_name"]
			if(!istext(new_name) || !length(trim(new_name)) || target.filter_data[new_name])
				return FALSE
			target.filter_data -= filter_name
			target.filter_data[new_name] = current
			target.update_filters()
		if("change_priority")
			if(!IS_FINITE(params["new_priority"]))
				return FALSE
			target.change_filter_priority(filter_name, params["new_priority"])
		if("transition_filter_value", "modify_filter_value")
			var/list/changes = params["new_data"]
			if(!islist(changes) || length(changes) != 1)
				return FALSE
			var/field = changes[1]
			if(!istext(field) || !set_filter_value(filter_name, field, changes[field], action == "transition_filter_value"))
				return FALSE
		if("modify_color_value")
			var/field = params["field"]
			if(field != "color" && !(field == "threshold" && current["type"] == "bloom"))
				return FALSE
			var/new_color = tgui_color_picker(usr, "Pick new filter color", "Filteriffic Colors!")
			if(!new_color || !can_edit(usr) || target.filter_data?[filter_name] != current)
				return FALSE
			if(!set_filter_value(filter_name, field, new_color, TRUE))
				return FALSE
		if("modify_icon_value")
			if(!GLOB.master_filter_info[current["type"]]?["defaults"]?["icon"])
				return FALSE
			var/icon/new_icon = input("Pick icon:", "Icon") as null|icon
			if(!new_icon || !can_edit(usr) || target.filter_data?[filter_name] != current)
				return FALSE
			target.modify_filter(filter_name, list("icon" = new_icon))
		if("mass_apply")
			if(!check_rights_for(usr.client, R_FUN) || !istext(params["path"]))
				return FALSE
			var/target_path = text2path(params["path"])
			if(!ispath(target_path, /atom))
				return FALSE
			var/list/filters_to_copy = target.filters.Copy()
			var/list/filter_data_to_copy = deep_copy_list(target.filter_data)
			var/count = 0
			for(var/atom/thing as anything in world.contents)
				if(istype(thing, target_path))
					thing.filters = filters_to_copy
					thing.filter_data = deep_copy_list(filter_data_to_copy)
					count++
				CHECK_TICK
			message_admins("[key_name_admin(usr)] applied filters to [count] instances of [target_path].")
			log_admin("[key_name(usr)] applied filters to [count] instances of [target_path].")
			return TRUE
		else
			return FALSE

	log_admin("[key_name(usr)] used Filteriffic on [target] ([target.type]): [action] [filter_name] [json_encode(params)]")
	return TRUE

/// Accept only fields exposed by this filter. Keep priority and type out of user-supplied changes.
/datum/filter_editor/proc/set_filter_value(filter_name, field, value, transition = FALSE)
	var/list/current = target.filter_data?[filter_name]
	var/filter_type = current?["type"]
	if(!istext(filter_type))
		return FALSE
	var/list/defaults = GLOB.master_filter_info[filter_type]?["defaults"]
	if(!defaults || !(field in defaults))
		return FALSE

	var/is_threshold = filter_type == "bloom" && field == "threshold"
	switch(field)
		if("icon", "transform", "blend_mode")
			return FALSE
		if("color")
			if(islist(value))
				if(length(value) != 20 || !(filter_type in list("color", "layer", "rays")))
					return FALSE
				for(var/component in value)
					if(!IS_FINITE(component))
						return FALSE
			else if(!iscolortext(value))
				return FALSE
		if("render_source")
			if(!istext(value))
				return FALSE
		if("space")
			if(!(value in list(FILTER_COLOR_RGB, FILTER_COLOR_HSV, FILTER_COLOR_HSL, FILTER_COLOR_HCY)))
				return FALSE
		else
			if(is_threshold)
				if(!iscolortext(value))
					return FALSE
			else if(!IS_FINITE(value))
				return FALSE

	// A threshold sets bloom alpha too. Apply any explicit alpha after the threshold.
	var/is_default = value == defaults[field] || (islist(value) && compare_list(value, defaults[field]))
	if(field == "alpha" && current["threshold"])
		is_default = FALSE
	if(transition && !is_default && !is_threshold)
		var/list/changes = list()
		changes[field] = value
		target.transition_filter(filter_name, changes, 4)
		return TRUE

	var/list/updated = current.Copy()
	if(is_default)
		updated -= field
	else
		updated[field] = value
	if(is_threshold && !isnull(current["alpha"]))
		updated -= "alpha"
		updated["alpha"] = current["alpha"]
	target.modify_filter(filter_name, updated, overwrite = TRUE)
	return TRUE
