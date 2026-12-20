#define VV_HTML_ENCODE(thing) ( sanitize ? html_encode(thing) : thing )

/// Render one row inside #vars. The window supplies the edit actions and target.
/// List rows use the absolute index for edits, even when displaying an associative key.
/proc/debug_variable(name, value, depth = 0, datum/owner, sanitize = TRUE, display_flags = NONE)
	var/list/owner_list
	var/index
	if(islist(owner) || (display_flags & VV_SPECIAL_LIST_ENTRY))
		owner_list = owner
		index = name
		if(!isnull(value))
			name = owner_list[index]
		else
			value = owner_list[index]

	var/special_list_secure_level = (istext(name) && isdatum(owner)) ? GLOB.vv_special_lists[name] : null
	var/is_read_only = (display_flags & VV_READ_ONLY) || (special_list_secure_level && special_list_secure_level <= VV_LIST_READ_ONLY)
	if(depth || !owner)
		. = "<li>"
	else if(is_read_only)
		. = "<li>(Disabled) "
	else
		var/edit_key = owner_list ? num2text(index, 12) : html_encode(url_encode(name))
		. = "<li data-v='[edit_key]'>(<a href=# data-a=0>E</a>) (<a href=# data-a=1>C</a>) (<a href=# data-a=2>[owner_list ? "-" : "M"]</a>) "

	var/name_part = (owner_list && isnum(name)) ? num2text(index, 12) : VV_HTML_ENCODE(name)
	if(depth || owner_list) //handling keys in assoc lists
		if(istype(name,/datum))
			name_part = "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(name)]'>[VV_HTML_ENCODE(name)] [REF(name)]</a>"
		else if(islist(name))
			var/list/list_value = name
			name_part = "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(name)]'> /list ([length(list_value)]) [REF(name)]</a>"

	var/item = _debug_variable_value(name, value, depth, owner, sanitize, display_flags)
	return "[.][name_part] = [item]</li>"

// This is split into a seperate proc mostly to make errors that happen not break things too much
/proc/_debug_variable_value(name, datum/value, level, datum/owner, sanitize, display_flags)
	. = "<font color='red'>DISPLAY_ERROR:</font> ([value] [REF(value)])" // Make sure this line can never runtime

	if(isnull(value))
		return span_value("null")

	if(iscolortext(value))
		var/colortext = value // linter blames using 'datum/value' from parameter
		return span_value("\"[colortext]\" <span class='colorbox' style='background-color:[("#" == colortext[1]) ? "" : "#"][colortext];'>_________</span>")

	if(istext(value))
		return span_value("\"[VV_HTML_ENCODE(value)]\"")

	if(isnum(value) && istext(name) && GLOB.bitfields[name])
		var/list/matching_bitflags = get_matching_bitflags(name, value)

		if(!isnull(matching_bitflags))
			if(length(matching_bitflags))
				return "[VV_HTML_ENCODE(matching_bitflags.Join(", "))]"
			return "NONE"

	// Warning - isicon(value) is misleading
	// 		isicon('some.dmi') => returns TRUE
	// 		isicon(/icon[0xINSTANCE]) => returns TRUE
	// So, You have no idea what it exactly is!!!!!
	if(is_icondmi(value))
		#ifdef VARSICON
		var/md5_id = "tmp.[md5("[value]")].[md5(REF(value))]"
		var/rname = "[md5_id].png"
		usr << browse_rsc(value, rname)
		return "/dmi_file ([span_value("'[value]'")]) <img class=icon src=\"[rname]\">"
		#else
		return "/dmi_file ([span_value("'[value]'")])"
		#endif
	if(is_icondatum(value))
		var/icon/icon_value = value
		return "[icon_value]</br>[icon_value.write_vv_button()]</br>[span_value_top("[icon_value.get_vv_data()]")]"

	if(isappearance(value)) // Reminder: Do not replace this into /image/debug_variable_value() proc. /appearance can't do that.
		return "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(value)]'>/appearance ([span_value("[get_appearance_vv_summary_name(value)]")]) [REF(value)]</a>"

	if(isimage(value))
		var/image/image = value
		return "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(value)]'>[image.type] ([span_value("[get_appearance_vv_summary_name(image)]")]) [REF(value)]</a>"

	// fun fact: there are two types of /filters. `/filters(/filters(), /filters(), ...)`
	// isfilter() doesn't know if it's a parent filter(that has [/filters]s inside of itself), or a child filter
	var/isfilter = isfilter(value)
	var/is_child_filter = isfilter && !isdatum(owner) && !isappearance(owner) // 'child_filter' means each /filters in /atom.filters
	if(is_child_filter)
		return "/filters\[child\] ([span_value("[value.type]")])"

	if(isfile(value))
		return span_value("'[value]'")

	if(isdatum(value))
		var/datum/datum_value = value
		return datum_value.debug_variable_value(name, level, owner, sanitize, display_flags)

	var/special_list_secure_level = (istext(name) && isdatum(owner)) ? GLOB.vv_special_lists[name] : null
	var/islist = islist(value) || special_list_secure_level
	if(islist)
		var/list/list_value = value

		var/list_type = \
			isfilter ? "/filters\[parent\]" \
			: special_list_secure_level ? "/special_list" \
			: /list

		// Hyperlink to open a /list window.
		var/a_open = null
		var/a_close = null

		// some '/list' instance is dangerous to open.
		var/can_open_list_window = !( (special_list_secure_level == VV_LIST_PROTECTED) || isappearance(owner) )
		if(can_open_list_window)
			var/href_reference_string = \
				special_list_secure_level \
				? "dmlist_origin_ref=[REF(owner)];dmlist_varname=[name]" \
				: "Vars=[REF(value)]"
			a_open = "<a href='byond://?_src_=vars;[HrefToken()];[href_reference_string]'>"
			a_close = "</a>"

		var/should_fold_list_items = (display_flags & VV_ALWAYS_CONTRACT_LIST) || length(list_value) > VV_BIG_SIZED_LIST_THRESHOLD
		if(level >= VV_MAX_NESTED_LIST_DEPTH || (can_open_list_window && should_fold_list_items))
			return "[a_open][list_type] ([length(list_value)])[a_close]"
		else
			var/flag = (special_list_secure_level && (special_list_secure_level <= VV_LIST_READ_ONLY)) ? VV_READ_ONLY : null
			var/list/items = list()
			var/is_normal_list = IS_NORMAL_LIST(list_value)
			for (var/i in 1 to length(list_value))
				var/key = list_value[i]
				var/val
				if (is_normal_list && !isnum(key))
					val = list_value[key]
				if (isnull(val)) // we still want to display non-null false values, such as 0 or ""
					val = key
					key = i

				items += debug_variable(key, val, level + 1, sanitize = sanitize, display_flags = flag)

			return "[a_open][list_type] ([length(list_value)])[a_close]<ul>[items.Join()]</ul>"

	return span_value("[VV_HTML_ENCODE(value)]")

/datum/proc/debug_variable_value(name, level, datum/owner, sanitize, display_flags)
	if("[src]" != "[type]") // If we have a name var, let's use it.
		return "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(src)]'>[src] [type] [REF(src)]</a>"
	else
		return "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(src)]'>[type] [REF(src)]</a>"

/datum/weakref/debug_variable_value(name, level, datum/owner, sanitize, display_flags)
	. = ..()
	return "[.] <a href='byond://?_src_=vars;[HrefToken()];Vars=[reference]'>(Resolve)</a>"

/matrix/debug_variable_value(name, level, datum/owner, sanitize, display_flags)
	return {"<span class='value'>
			<table class='matrixbrak'><tbody><tr><td class='lbrak'>&nbsp;</td><td>
			<table class='matrix'>
			<tbody>
				<tr><td>[a]</td><td>[d]</td><td>0</td></tr>
				<tr><td>[b]</td><td>[e]</td><td>0</td></tr>
				<tr><td>[c]</td><td>[f]</td><td>1</td></tr>
			</tbody>
			</table></td><td class='rbrak'>&nbsp;</td></tr></tbody></table></span>"} //TODO link to modify_transform wrapper for all matrices

#undef VV_HTML_ENCODE
