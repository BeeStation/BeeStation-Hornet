/obj/effect/falling_meteor
	name = "falling meteor"
	desc = "..."
	alpha = 0
	layer = METEOR_LAYER
	var/obj/effect/meteor/contained_meteor
	var/obj/effect/meteor_shadow/shadow
	var/falltime = 2 SECONDS
	var/prefalltime = 8 SECONDS

CREATION_TEST_IGNORE_SUBTYPES(/obj/effect/falling_meteor)

/obj/effect/falling_meteor/Initialize(mapload, meteor_type = /obj/effect/meteor/big)
	. = ..()
	contained_meteor = new meteor_type(src)
	RegisterSignal(contained_meteor, COMSIG_QDELETING, PROC_REF(on_meteor_deleted))
	name = contained_meteor.name
	desc = contained_meteor.desc
	icon = contained_meteor.icon
	icon_state = contained_meteor.icon_state

	var/matrix/M = matrix(3, 3, MATRIX_SCALE)
	M.Translate(-1.5 * ICON_SIZE_X, -1.5 * ICON_SIZE_Y + (ICON_SIZE_Y * 7))
	transform = M
	INVOKE_ASYNC(src, PROC_REF(fall_animation))

/obj/effect/falling_meteor/Destroy(force)
	if(contained_meteor)
		UnregisterSignal(contained_meteor, COMSIG_QDELETING)
		QDEL_NULL(contained_meteor)
	QDEL_NULL(shadow)
	return ..()

/obj/effect/falling_meteor/proc/fall_animation()
	//Create a dummy effect
	shadow = new(get_turf(src))
	shadow.icon = icon
	shadow.icon_state = icon_state
	animate(shadow, time = (prefalltime + falltime), transform = matrix(), alpha = 127)
	sleep(prefalltime)
	animate(src, 0.5 SECONDS, alpha = 255)
	animate(src, falltime, transform = matrix(), flags = ANIMATION_PARALLEL)
	sleep(falltime)
	if (isopenspace(loc))
		fall_below()

	//Trigger multiple simulated bumps (Z levels are much more expensive to travel)
	contained_meteor.forceMove(loc)
	contained_meteor.hits -= rand(4, 10)
	contained_meteor.Bump(loc)
	if (QDELETED(contained_meteor))
		return

	//Fall down and repeat if possible
	if (!fall_below())
		qdel(src)
		return

/obj/effect/falling_meteor/proc/fall_below()
	var/turf/current = loc
	if (!istype(current))
		return FALSE
	var/turf/below = GET_TURF_BELOW(current)
	//Move down a layer and fall again
	if (!isnull(below))
		forceMove(below)
		fall_animation()
		return TRUE
	return FALSE

/obj/effect/falling_meteor/proc/on_meteor_deleted(datum/source)
	SIGNAL_HANDLER
	UnregisterSignal(contained_meteor, COMSIG_QDELETING)
	contained_meteor = null
	qdel(src)

/obj/effect/meteor_shadow
	name = "shadow"
	desc = "What the hell? Is something falling out the sky???"
	alpha = 0
	layer = METEOR_SHADOW_LAYER

/obj/effect/meteor_shadow/Initialize(mapload)
	. = ..()
	color = list(0, 0, 0, 0, 0, 0, 0, 0, 0)
	var/matrix/M = matrix(3, 3, MATRIX_SCALE)
	M.Translate(-1.5 * ICON_SIZE_X, -1.5 * ICON_SIZE_Y)
	transform = M
