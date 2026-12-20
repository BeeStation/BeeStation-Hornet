GLOBAL_DATUM_INIT(mirage_appearance, /datum/mirage_type/appearance, new)
GLOBAL_PROTECT(mirage_appearance)

/// Appearances share the engine's image fields but cannot call image procs.
/datum/mirage_type/appearance
	var/alpha
	var/animate_movement
	var/appearance_flags
	var/blend_mode
	var/color
	var/contents
	var/density
	var/desc
	var/dir
	var/filters
	var/gender
	var/glide_size
	var/icon
	var/icon_state
	var/icon_w
	var/icon_z
	var/infra_luminosity
	var/invisibility
	var/layer
	var/loc
	var/luminosity
	var/maptext
	var/maptext_height
	var/maptext_width
	var/maptext_x
	var/maptext_y
	var/mouse_drag_pointer
	var/mouse_drop_pointer
	var/mouse_drop_zone
	var/mouse_opacity
	var/mouse_over_pointer
	var/name
	var/opacity
	var/list/overlays
	var/override
	var/pixel_step_size
	var/pixel_w
	var/pixel_x
	var/pixel_y
	var/pixel_z
	var/pixloc
	var/plane
	var/render_source
	var/render_target
	var/screen_loc
	var/suffix
	var/text
	var/transform
	var/list/underlays
	var/verbs
	var/vis_contents
	var/vis_flags
	var/visibility

/datum/mirage_type/appearance/New()
	// Preserve the image-derived field set across builds, including debug-only fields.
	var/image/sample = image(null, null)
	var_names = list("vis_flags")
	var/list/ignored = list(
		"appearance", "x", "y", "z", "weak_reference",
		"vars", "active_timers", "_listen_lookup", "datum_components", "_signal_procs",
		"status_traits", "gc_destroyed", "stat_tabs", "cooldowns", "datum_flags",
		"tgui_shared_states",
	)
	for(var/field in sample.vars)
		if(!(field in ignored))
			var_names |= field
	return ..()

/datum/mirage_type/appearance/read_var(datum/mirage_type/appearance/thing, var_name)
	switch(var_name)
		if("type")
			return "/appearance"
		VV_MIRAGE_READ(abstract_type)
		VV_MIRAGE_READ(alpha)
		VV_MIRAGE_READ(animate_movement)
		VV_MIRAGE_READ(appearance_flags)
		VV_MIRAGE_READ(blend_mode)
		VV_MIRAGE_READ(cached_ref)
		VV_MIRAGE_READ(color)
		VV_MIRAGE_READ(contents)
		VV_MIRAGE_READ(density)
		VV_MIRAGE_READ(desc)
		VV_MIRAGE_READ(dir)
		VV_MIRAGE_READ(filter_data)
		VV_MIRAGE_READ(filters)
		VV_MIRAGE_READ(gender)
		VV_MIRAGE_READ(glide_size)
		VV_MIRAGE_READ(harddel_deets_dumped)
		VV_MIRAGE_READ(icon)
		VV_MIRAGE_READ(icon_state)
		VV_MIRAGE_READ(icon_w)
		VV_MIRAGE_READ(icon_z)
		VV_MIRAGE_READ(infra_luminosity)
		VV_MIRAGE_READ(invisibility)
		VV_MIRAGE_READ(layer)
		VV_MIRAGE_READ(layout_prefs_used)
		VV_MIRAGE_READ(loc)
		VV_MIRAGE_READ(luminosity)
		VV_MIRAGE_READ(maptext)
		VV_MIRAGE_READ(maptext_height)
		VV_MIRAGE_READ(maptext_width)
		VV_MIRAGE_READ(maptext_x)
		VV_MIRAGE_READ(maptext_y)
		VV_MIRAGE_READ(mouse_drag_pointer)
		VV_MIRAGE_READ(mouse_drop_pointer)
		VV_MIRAGE_READ(mouse_drop_zone)
		VV_MIRAGE_READ(mouse_opacity)
		VV_MIRAGE_READ(mouse_over_pointer)
		VV_MIRAGE_READ(name)
		VV_MIRAGE_READ(opacity)
		VV_MIRAGE_READ(open_uis)
		VV_MIRAGE_READ(overlays)
		VV_MIRAGE_READ(override)
		VV_MIRAGE_READ(parent_type)
		VV_MIRAGE_READ(pixel_step_size)
		VV_MIRAGE_READ(pixel_w)
		VV_MIRAGE_READ(pixel_x)
		VV_MIRAGE_READ(pixel_y)
		VV_MIRAGE_READ(pixel_z)
		VV_MIRAGE_READ(pixloc)
		VV_MIRAGE_READ(plane)
		VV_MIRAGE_READ(render_source)
		VV_MIRAGE_READ(render_target)
		VV_MIRAGE_READ(screen_loc)
		VV_MIRAGE_READ(sorted_verbs)
		VV_MIRAGE_READ(suffix)
		VV_MIRAGE_READ(tag)
		VV_MIRAGE_READ(text)
		VV_MIRAGE_READ(transform)
		VV_MIRAGE_READ(underlays)
		VV_MIRAGE_READ(verbs)
		VV_MIRAGE_READ(vis_contents)
		VV_MIRAGE_READ(vis_flags)
		VV_MIRAGE_READ(visibility)
#ifdef REFERENCE_TRACKING
		VV_MIRAGE_READ(last_find_references)
		VV_MIRAGE_READ(references_to_clear)
#ifdef REFERENCE_TRACKING_DEBUG
		VV_MIRAGE_READ(found_refs)
#endif
#endif
#ifdef DATUMVAR_DEBUGGING_MODE
		VV_MIRAGE_READ(cached_vars)
#endif
	return "(untrackable)"

/datum/mirage_type/appearance/header(image/thing)
	var/icon_name = replacetext("[thing.icon || "null"]", "icons/obj", "")
	. = list("<b>[html_encode(icon_name)]</b><br/>")
	if(thing.icon)
		. += thing.icon_state ? "\"[html_encode(thing.icon_state)]\"" : "(icon_state = null)"

/image/vv_get_header()
	return GLOB.mirage_appearance?.header(src) || ..()

/datum/mirage_type/appearance/summary(image/thing)
	var/list/parts = splittext("[thing.icon]", "/")
	var/file_name = thing.icon && length(parts) ? parts[length(parts)] : "null"
	return html_encode(thing.icon_state ? "[file_name]:[thing.icon_state]" : file_name)

/datum/mirage_type/appearance/render_value(thing, level)
	var/value_ref = REF(thing)
	return "<a href='byond://?_src_=vars;[HrefToken()];Vars=[value_ref]'>/appearance ([span_value(summary(thing))]) [value_ref]</a>"

/datum/mirage_type/appearance/dropdown(image/thing)
	. = list()
	VV_DROPDOWN_OPTION_APPEARANCE(thing, "", "---")
	VV_DROPDOWN_OPTION_APPEARANCE(thing, VV_HK_EXPOSE, "Show VV To Player")
