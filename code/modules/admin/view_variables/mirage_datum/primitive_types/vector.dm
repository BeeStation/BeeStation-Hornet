#ifndef OPENDREAM
GLOBAL_DATUM_INIT(mirage_vector, /datum/mirage_type/vector, new)
GLOBAL_PROTECT(mirage_vector)

/datum/mirage_type/vector
	var_names = list("x", "y", "z")
	var/x
	var/y
	var/z

/datum/mirage_type/vector/read_var(datum/mirage_type/vector/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(z)

/datum/mirage_type/vector/summary(thing)
	return "/vector [..()]"
#endif
