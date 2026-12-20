/datum/mirage_type/filter/alpha_mask
	filter_type_string = "alpha"
	var_names = list("x", "y", "icon", "render_source", "flags")
	var/x
	var/y
	var/icon
	var/render_source
	var/flags

/datum/mirage_type/filter/alpha_mask/read_var(datum/mirage_type/filter/alpha_mask/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(icon)
		VV_MIRAGE_READ(render_source)
		VV_MIRAGE_READ(flags)
