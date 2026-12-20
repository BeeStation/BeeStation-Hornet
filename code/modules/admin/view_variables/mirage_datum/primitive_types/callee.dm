#ifndef OPENDREAM
GLOBAL_DATUM_INIT(mirage_callee, /datum/mirage_type/callee, new)
GLOBAL_PROTECT(mirage_callee)

/datum/mirage_type/callee
	var_names = list("name", "caller", "category", "file", "line")
	var/name
	var/caller
	var/category
	var/file
	var/line

/datum/mirage_type/callee/read_var(datum/mirage_type/callee/thing, var_name)
	try
		switch(var_name)
			VV_MIRAGE_READ(name)
			VV_MIRAGE_READ(caller)
			VV_MIRAGE_READ(category)
			VV_MIRAGE_READ(file)
			VV_MIRAGE_READ(line)
	catch
		// The frame may already have returned even though its ref still exists.
		return "(untrackable)"

/datum/mirage_type/callee/summary(thing)
	var/list/fields = list()
	for(var/field in get_var_names())
		var/value = read_var(thing, field)
		fields += "[field] = [html_encode("[value]")]"
	return "/callee ([fields.Join(", ")])"
#endif
