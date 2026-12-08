// Meteors probability of spawning during a given wave

//for normal meteor event
GLOBAL_LIST_INIT(meteors_normal, list(
	/obj/effect/meteor/dust = 3,
	/obj/effect/meteor/medium = 8,
	/obj/effect/meteor/big = 3,
	/obj/effect/meteor/flaming = 1,
	/obj/effect/meteor/irradiated = 3,
))

//for threatening meteor event
GLOBAL_LIST_INIT(meteors_threatening, list(
	/obj/effect/meteor/medium = 4,
	/obj/effect/meteor/big = 8,
	/obj/effect/meteor/flaming = 3,
	/obj/effect/meteor/irradiated = 3,
))

//for catastrophic meteor event
GLOBAL_LIST_INIT(meteors_catastrophic, list(
	/obj/effect/meteor/medium = 5,
	/obj/effect/meteor/big = 75,
	/obj/effect/meteor/flaming = 10,
	/obj/effect/meteor/irradiated = 10,
	/obj/effect/meteor/tunguska = 1,
))

//for meaty ore event
GLOBAL_LIST_INIT(meateors, list(
	/obj/effect/meteor/meaty = 5,
	/obj/effect/meteor/meaty/xeno = 1,
))

//for space dust event
GLOBAL_LIST_INIT(meteors_dust, list(
	/obj/effect/meteor/dust = 1,
))

GLOBAL_LIST_INIT(meteors_spooky, list(
	/obj/effect/meteor/pumpkin = 1,
))
