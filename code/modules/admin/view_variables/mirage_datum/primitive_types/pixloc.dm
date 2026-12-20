#ifndef OPENDREAM
GLOBAL_DATUM_INIT(mirage_pixloc, /datum/mirage_type/pixloc, new)
GLOBAL_PROTECT(mirage_pixloc)

/datum/mirage_type/pixloc
	var_names = list("x", "y", "z")
	var/x
	var/y
	var/z

/datum/mirage_type/pixloc/read_var(datum/mirage_type/pixloc/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(z)

/datum/mirage_type/pixloc/summary(thing)
	return "/pixloc [..()]"
#endif
