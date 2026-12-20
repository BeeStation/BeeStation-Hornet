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

	// The primitive's fields are read-only, but its owner can still replace it.
	var/item = _debug_variable_value(name, value, depth, owner, sanitize, display_flags)
	if(!istext(item) && istype(item, /datum/mirage_type))
		var/datum/mirage_type/descriptor = item
		item = descriptor.render_value(value, depth)

	if((display_flags & VV_PREVIEWS) && (istext(value) || (isfile(value) && !isicon(value))))
		var/path = "[value]"
		var/action = vv_preview_kind(path)
		if(action == VV_HK_PLAY_SOUND && fexists(path))
			item += " <span data-s='[path]'><a class='vv-btn' data-tip='play' href=#>Play</a> <a class='vv-btn' data-tip='silence' href=#>Stop</a></span>"
		else if(action == VV_HK_VIEW_FILE && check_rights(vv_log_preview_rights(path), FALSE) && fexists(path))
			item += " <a class='vv-btn' data-tip='log' href='byond://?_src_=vars;[HrefToken()];[action]=[url_encode(path)]'>View</a>"

	var/special_list_secure_level = (istext(name) && isdatum(owner)) ? GLOB.vv_special_lists[name] : null
	var/is_read_only = (display_flags & VV_READ_ONLY) || (special_list_secure_level && special_list_secure_level <= VV_LIST_READ_ONLY)
	if(depth || !owner)
		. = "<li>"
	else if(is_read_only)
		. = "<li>(Disabled) "
	else
		var/edit_key = owner_list ? num2text(index, 12) : html_encode(url_encode(name))
		. = "<li data-v='[edit_key]'>(<a href=# data-a=0>E</a>) (<a href=# data-a=1>C</a>) (<a href=# data-a=2>[owner_list ? "-" : "M"]</a>) "

	if((display_flags & VV_TRANSFORM_CONTROLS) && !is_read_only && !depth && isatom(owner) && name == "transform")
		item += vv_transform_controls(owner)
	if((display_flags & VV_APPEARANCE_EDITORS) && !depth && isatom(owner))
		switch(name)
			if("filters", "filter_data")
				item += "<br><a class='vv-btn' data-tip='filters' href='byond://[VV_HREF_TARGET_INTERNAL(owner, VV_HK_EDIT_FILTERS)]'>Filteriffic</a>"
			if("color")
				if(!is_read_only && (iscolortext(value) || (islist(value) && length(value) == 20)))
					item += "<br><a class='vv-btn' data-tip='color' href='byond://[VV_HREF_TARGET_INTERNAL(owner, VV_HK_EDIT_COLOR_MATRIX)]'>Color Editor</a>"

	var/name_part = (owner_list && isnum(name)) ? num2text(index, 12) : VV_HTML_ENCODE(name)
	if(depth || owner_list) //handling keys in assoc lists
		if(istype(name,/datum))
			name_part = "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(name)]'>[VV_HTML_ENCODE(name)] [REF(name)]</a>"
		else if(islist(name))
			var/list/list_value = name
			name_part = "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(name)]'> /list ([length(list_value)]) [REF(name)]</a>"

	return "[.][name_part] = [item]</li>"

/// Return HTML for ordinary values or a shared descriptor for a read-only primitive.
/proc/_debug_variable_value(name, datum/value, level, datum/owner, sanitize, display_flags)
	var/value_ref = REF(value)
	. = "<font color='red'>DISPLAY_ERROR:</font> ([value_ref])"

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
		var/file_label = html_encode("[value]")
		#ifdef VARSICON
		var/md5_id = "tmp.[md5("[value]")].[md5(value_ref)]"
		var/rname = "[md5_id].png"
		usr << browse_rsc(value, rname)
		return "/dmi_file ([span_value("'[file_label]'")]) <img class=icon src=\"[rname]\">"
		#else
		return "/dmi_file ([span_value("'[file_label]'")])"
		#endif
	if(is_icondatum(value))
		var/icon/icon_value = value
		var/buttons = (display_flags & VV_READ_ONLY) ? "" : "[icon_value.write_vv_button()]</br>"
		return "[icon_value]</br>[buttons][span_value_top("[icon_value.get_vv_data()]")]"

	if(isappearance(value))
		return GLOB.mirage_appearance || "/appearance"

	if(isimage(value))
		var/image/image = value
		return "<a href='byond://?_src_=vars;[HrefToken()];Vars=[value_ref]'>[image.type] ([span_value(GLOB.mirage_appearance?.summary(image))]) [value_ref]</a>"

	if(isfile(value))
		return span_value("'[html_encode("[value]")]'")

	if(isdatum(value))
		var/datum/datum_value = value
		return datum_value.debug_variable_value(name, level, owner, sanitize, display_flags)

	var/special_list_secure_level = (istext(name) && isdatum(owner)) ? GLOB.vv_special_lists[name] : null
	var/islist = islist(value) || special_list_secure_level
	if(islist)
		var/list/list_value = value

		var/is_filter_list = GET_TYPEID(value_ref) == GLOB.refid_filter && hascall(value, "Cut")
		var/list_type = \
			is_filter_list ? "/filters\[parent\]" \
			: special_list_secure_level ? "/special_list" \
			: /list

		// Hyperlink to open a /list window.
		var/a_open = null
		var/a_close = null

		// some '/list' instance is dangerous to open.
		var/can_open_list_window = !is_filter_list && special_list_secure_level != VV_LIST_PROTECTED && !isappearance(owner)
		// A raw list link would reopen nested values without the read-only restriction.
		if(display_flags & VV_READ_ONLY)
			can_open_list_window = FALSE
		if(can_open_list_window)
			var/href_reference_string = \
				special_list_secure_level \
				? "dmlist_origin_ref=[REF(owner)];dmlist_varname=[name]" \
				: "Vars=[value_ref]"
			a_open = "<a href='byond://?_src_=vars;[HrefToken()];[href_reference_string]'>"
			a_close = "</a>"

		if(name == "color" && length(list_value) == 20)
			var/grid = vv_color_matrix(list_value)
			if(grid)
				return "[a_open]Color Matrix (4×5)[a_close] [grid]"
		if(istype(owner, /datum/atom_hud) && (name == "hud_atoms" || name == "hud_users") && can_open_list_window)
			return "[a_open][list_type] ([length(list_value)])[a_close] [vv_hud_levels(list_value)]"

		var/should_fold_list_items = (display_flags & VV_ALWAYS_CONTRACT_LIST) || length(list_value) > VV_BIG_SIZED_LIST_THRESHOLD
		if(!length(list_value) || level >= VV_MAX_NESTED_LIST_DEPTH || (can_open_list_window && should_fold_list_items))
			return "[a_open][list_type] ([length(list_value)])[a_close]"
		else
			var/flag = display_flags & (VV_READ_ONLY | VV_ADMIN_LINKS | VV_PREVIEWS)
			if(is_filter_list || (special_list_secure_level && special_list_secure_level <= VV_LIST_READ_ONLY))
				flag |= VV_READ_ONLY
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

	// Only unmatched engine values need ref-based detection.
	if(!isnum(value) && !ispath(value))
		if(isfilter(value))
			var/datum/mirage_type/filter/descriptor = GLOB.mirage_filters[value.type]
			return descriptor ? descriptor : "/filter/[html_encode(value.type)]"
#ifndef OPENDREAM
		if(isvector(value))
			return GLOB.mirage_vector
		if(ispixloc(value))
			return GLOB.mirage_pixloc
		if(iscallee(value))
			return GLOB.mirage_callee
#endif

	return span_value("[VV_HTML_ENCODE(value)]")

/datum/proc/debug_variable_value(name, level, datum/owner, sanitize, display_flags)
	if("[src]" != "[type]") // If we have a name var, let's use it.
		return "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(src)]'>[src] [type] [REF(src)]</a>"
	else
		return "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(src)]'>[type] [REF(src)]</a>"

/client/debug_variable_value(name, level, datum/owner, sanitize, display_flags)
	. = ..()
	if((display_flags & VV_ADMIN_LINKS) && mob)
		. += vv_player_panel_link(mob)

/proc/vv_player_panel_link(mob/target)
	return " <a class='vv-btn' data-tip='pp' href='byond://?_src_=holder;[HrefToken()];adminplayeropts=[REF(target)]'>PP</a>"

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
			</table></td><td class='rbrak'>&nbsp;</td></tr></tbody></table>
			<span class='matrix-readout'>[vv_readout()]</span></span>"}

/matrix/proc/vv_readout()
	if(a == 1 && e == 1 && !b && !c && !d && !f)
		return "IDENTITY"
	var/determinant = a * e - b * d
	var/sx = sqrt(a * a + d * d) * (determinant < 0 ? -1 : 1)
	var/sy = sqrt(b * b + e * e)
	var/angle = sx ? arctan(a / sx, -d / sx) : (sy ? arctan(e / sy, b / sy) : 0)
	var/tags = determinant < 0 ? " FLIPPED" : (!determinant ? " SINGULAR" : "")
	if(abs(a * b + d * e) > 0.00001 * abs(sx * sy))
		tags += " SHEARED"
	return "scale [round(sx, 0.001)]×[round(sy, 0.001)] rot [round(angle, 0.1)]° shift ([c], [f])[tags]"

/proc/vv_transform_controls(atom/target)
	var/static/list/buttons = list("rot_ccw" = "90°↺", "rot_cw" = "90°↻", "scale_up" = "×2", "scale_down" = "×0.5", "scale_custom" = "×N", "rotate_custom" = "Rotate N°", "flip_x" = "⇄ Flip X", "flip_y" = "⇅ Flip Y", "reset" = "Reset")
	var/list/links = list()
	for(var/action in buttons)
		links += "<a class='vv-btn' data-tip='[action]' href='byond://?_src_=vars;[HrefToken()];[VV_HK_TARGET]=[REF(target)];[VV_HK_QUICK_TRANSFORM]=[action]'>[buttons[action]]</a>"
	links += "<a class='vv-btn' data-tip='tester' href='byond://[VV_HREF_TARGET_INTERNAL(target, VV_HK_TEST_MATRIXES)]'>Tester</a>"
	return "<br>[links.Join(" ")]"

/// The same exact, case-sensitive allowlist applies at render time and on click.
/proc/vv_preview_kind(path)
	if(!istext(path))
		return
	var/static/regex/log_path = regex(@"^data/logs/[A-Za-z0-9._/-]+\.(log|txt|json|html)$")
	var/static/regex/audio_path = regex(@"^sound/[A-Za-z0-9._/-]+\.(ogg|wav|mp3|mid)$")
	var/regex/pattern
	if(findtextEx(path, "data/logs/", 1, 11) == 1)
		pattern = log_path
	else if(findtextEx(path, "sound/", 1, 7) == 1)
		pattern = audio_path
	else
		return
	if(findtextEx(path, "..") || !pattern.Find(path) || pattern.match != path)
		return
	return pattern == log_path ? VV_HK_VIEW_FILE : VV_HK_PLAY_SOUND

/// Round directories are stored without a trailing slash. Match a complete directory.
/proc/vv_log_preview_rights(path)
	if(GLOB.log_directory && findtextEx(path, "[GLOB.log_directory]/") == 1)
		return R_ADMIN | R_DEBUG
	return R_SERVER

/// BYOND stores five RGBA tuples, the last being the additive offset.
/proc/vv_color_matrix(list/values)
	var/list/cells = list()
	for(var/i in 1 to 20)
		var/component = values[i]
		if(!IS_FINITE(component))
			return
		cells += "<span>[component]</span>"
	return "<span class='value vv-color-matrix'>[cells.Join()]</span>"

/proc/vv_hud_levels(list/levels)
	var/list/rows = list()
	var/total = 0
	for(var/z_index in 1 to length(levels))
		var/datum/space_level/level
		if(z_index <= length(SSmapping?.z_list))
			level = SSmapping.z_list[z_index]
		var/list/entries = levels[z_index]
		var/label = "z=[z_index] ([html_encode(level?.name || "Unknown")])"
		if(islist(entries))
			total += length(entries)
			label = "<a href='byond://?_src_=vars;[HrefToken()];Vars=[REF(entries)]'>[label] \[[length(entries)]\]</a>"
		rows += "<li>[label]</li>"
	return "Total: [total]<ul>[rows.Join()]</ul>"

#undef VV_HTML_ENCODE
