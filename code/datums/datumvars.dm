/datum/proc/CanProcCall(procname)
	return TRUE

/datum/proc/can_vv_get(var_name)
	return TRUE

/// Called when a var is edited with the new value to change to
/datum/proc/vv_edit_var(var_name, var_value)
	if(var_name == NAMEOF(src, vars) || var_name == NAMEOF(src, filter_data))
		return FALSE
	vars[var_name] = var_value
	datum_flags |= DF_VAR_EDITED
	return TRUE

/// Unlike engine special lists, filter_data and its children can be located by raw ref.
/datum/proc/vv_display_value(var_name)
	if(var_name == NAMEOF(src, filter_data))
		return deep_copy_list(filter_data)
	return vars[var_name]

/datum/proc/vv_get_var(var_name, display_flags = NONE)
	switch(var_name)
		if (NAMEOF(src, vars))
			return debug_variable(var_name, list(), 0, src)
	// Engine pseudo-vars (notably image.pixloc) can be enumerated but unreadable.
	var/value
	try
		value = vv_display_value(var_name)
	catch
		return "<li>(Disabled) [html_encode(var_name)] = (untrackable)</li>"
	return debug_variable(var_name, value, 0, src, display_flags = display_flags)

/datum/proc/can_vv_mark()
	return TRUE

/**
 * Gets all the dropdown options in the vv menu.
 * When overriding, make sure to call . = ..() first and appent to the result, that way parent items are always at the top and child items are further down.
 * Add seperators by doing VV_DROPDOWN_OPTION("", "---")
 */
/datum/proc/vv_get_dropdown()
	SHOULD_CALL_PARENT(TRUE)
	. = list()
	VV_DROPDOWN_OPTION("", "---")
	VV_DROPDOWN_OPTION(VV_HK_CALLPROC, "Call Proc")
	VV_DROPDOWN_OPTION(VV_HK_MARK, "Mark Object")
	VV_DROPDOWN_OPTION(VV_HK_TAG, "Tag Datum")
	VV_DROPDOWN_OPTION(VV_HK_DELETE, "Delete")
	VV_DROPDOWN_OPTION(VV_HK_EXPOSE, "Show VV To Player")
	VV_DROPDOWN_OPTION(VV_HK_ADDCOMPONENT, "Add Component/Element")
	VV_DROPDOWN_OPTION(VV_HK_MODIFY_TRAITS, "Modify Traits")

/**
 * This proc is only called if everything topic-wise is verified. The only verifications that should happen here is things like permission checks!
 * href_list is a reference, modifying it in these procs WILL change the rest of the proc in topic.dm of admin/view_variables!
 * This proc is for "high level" actions like admin heal/set species/etc/etc. The low level debugging things should go in admin/view_variables/topic_basic.dm incase this runtimes.
 */
/datum/proc/vv_do_topic(list/href_list)
	if(!usr || !usr.client || !usr.client.holder || !check_rights(NONE))
		return FALSE			//This is VV, not to be called by anything else.
	if(href_list[VV_HK_SUMMARY_QUICK])
		vv_do_quick(href_list[VV_HK_SUMMARY_QUICK])
		return FALSE
	if(href_list[VV_HK_SUMMARY_EDIT])
		vv_edit_summary(href_list[VV_HK_SUMMARY_EDIT], href_list["summary_ref"], href_list["summary_gas"], href_list["wire_color"])
		return FALSE
	return TRUE

/datum/proc/vv_get_header()
	. = list()
	if(("name" in vars) && !isatom(src))
		. += "<b>[vars["name"]]</b><br>"

/datum/proc/on_reagent_change(changetype)
	return
