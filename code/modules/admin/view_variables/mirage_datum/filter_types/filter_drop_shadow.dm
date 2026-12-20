/datum/mirage_type/filter/drop_shadow
	filter_type_string = "drop_shadow"
	var_names = list("x", "y", "size", "offset", "color")
	var/x
	var/y
	var/size
	var/offset
	var/color

/datum/mirage_type/filter/drop_shadow/read_var(datum/mirage_type/filter/drop_shadow/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(size)
		VV_MIRAGE_READ(offset)
		VV_MIRAGE_READ(color)
