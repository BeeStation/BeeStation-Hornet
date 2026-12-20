/datum/mirage_type/filter/displacement_map
	filter_type_string = "displace"
	var_names = list("x", "y", "size", "icon", "render_source", "flags")
	var/x
	var/y
	var/size
	var/icon
	var/render_source
	var/flags

/datum/mirage_type/filter/displacement_map/read_var(datum/mirage_type/filter/displacement_map/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(size)
		VV_MIRAGE_READ(icon)
		VV_MIRAGE_READ(render_source)
		VV_MIRAGE_READ(flags)
