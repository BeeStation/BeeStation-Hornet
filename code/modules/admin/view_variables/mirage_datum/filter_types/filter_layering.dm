/datum/mirage_type/filter/layering
	filter_type_string = "layer"
	var_names = list("x", "y", "icon", "render_source", "flags", "color", "transform", "blend_mode")
	var/x
	var/y
	var/icon
	var/render_source
	var/flags
	var/color
	var/transform
	var/blend_mode

/datum/mirage_type/filter/layering/read_var(datum/mirage_type/filter/layering/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(icon)
		VV_MIRAGE_READ(render_source)
		VV_MIRAGE_READ(flags)
		VV_MIRAGE_READ(color)
		VV_MIRAGE_READ(transform)
		VV_MIRAGE_READ(blend_mode)
