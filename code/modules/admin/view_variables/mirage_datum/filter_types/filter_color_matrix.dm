/datum/mirage_type/filter/color_matrix
	filter_type_string = "color"
	var_names = list("color", "space")
	var/color
	var/space

/datum/mirage_type/filter/color_matrix/read_var(datum/mirage_type/filter/color_matrix/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(color)
		VV_MIRAGE_READ(space)
