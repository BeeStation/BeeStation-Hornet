/// A mirage is a stateless pseudo-singleton for inspecting engine types without /datum vars.
/// Each read_var override types thing as its descriptor so thing.field compiles.
/// The subtype's field declarations (e.g. var/x) are never assigned.
/datum/mirage_type
	var/list/var_names

/datum/mirage_type/vv_edit_var(var_name, var_value)
	return FALSE

/datum/mirage_type/Destroy(force)
	if(!force)
		return QDEL_HINT_LETMELIVE
	return ..()

/datum/mirage_type/proc/get_var_names()
	return var_names

/datum/mirage_type/New()
	. = ..()
	if(var_names)
		var_names = sort_list(var_names)

/datum/mirage_type/proc/read_var(thing, var_name)
	return

/datum/mirage_type/proc/summary(thing)
	return html_encode("[thing]")

/datum/mirage_type/proc/render_value(thing, level)
	return span_value(summary(thing))

/datum/mirage_type/proc/header(thing)
	return list(summary(thing))

/datum/mirage_type/proc/dropdown(thing)
	return list()

/datum/mirage_type/proc/render_row(thing, var_name, level = 0)
	var/value
	try
		value = read_var(thing, var_name)
	catch
		return "<li>(Disabled) [html_encode(var_name)] = (untrackable)</li>"
	return debug_variable(var_name, value, level, thing, display_flags = VV_READ_ONLY)
