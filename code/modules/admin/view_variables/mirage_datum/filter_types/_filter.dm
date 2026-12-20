GLOBAL_LIST_INIT(mirage_filters, build_mirage_filters())
GLOBAL_PROTECT(mirage_filters)

/proc/build_mirage_filters()
	var/list/descriptors = list()
	for(var/path in subtypesof(/datum/mirage_type/filter))
		var/datum/mirage_type/filter/descriptor = new path
		descriptors[descriptor.filter_type_string] = descriptor
	return descriptors

/datum/mirage_type/filter
	var/filter_type_string

/datum/mirage_type/filter/summary(thing)
	return "/filter/[html_encode(filter_type_string)]"

/datum/mirage_type/filter/render_value(thing, level)
	. = summary(thing)
	if(level >= VV_MAX_NESTED_LIST_DEPTH)
		return
	var/list/rows = list()
	for(var/param in get_var_names())
		rows += render_row(thing, param, level + 1)
	return "[.]<ul>[rows.Join()]</ul>"
