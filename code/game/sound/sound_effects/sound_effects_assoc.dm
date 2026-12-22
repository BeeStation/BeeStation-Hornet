/// subtype that accepts weighted lists
/datum/sound_effect/assoc
	abstract_type = /datum/sound_effect/assoc

/datum/sound_effect/assoc/return_sfx()
	return pick_weight(file_paths)

/datum/sound_effect/assoc/cat_meow
	file_paths = list(
		'sound/mobs/non-humanoids/cat/cat_meow1.ogg' = 28,
		'sound/mobs/non-humanoids/cat/cat_meow2.ogg' = 28,
		'sound/mobs/non-humanoids/cat/cat_meow3.ogg' = 28,
		'sound/mobs/non-humanoids/cat/mggaow.ogg' = 15,
		'sound/mobs/non-humanoids/cat/oranges_meow1.ogg' = 1,
	)
