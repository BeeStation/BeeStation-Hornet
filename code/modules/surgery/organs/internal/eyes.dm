/obj/item/organ/eyes
	name = BODY_ZONE_PRECISE_EYES
	icon_state = "eyeballs"
	desc = "I see you!"
	visual = TRUE
	zone = BODY_ZONE_PRECISE_EYES
	slot = ORGAN_SLOT_EYES
	gender = PLURAL

	healing_factor = STANDARD_ORGAN_HEALING
	decay_factor = STANDARD_ORGAN_DECAY
	maxHealth = 0.5 * STANDARD_ORGAN_THRESHOLD //half the normal health max since we go blind at 30, a permanent blindness at 50 therefore makes sense unless medicine is administered
	high_threshold = 0.3 * STANDARD_ORGAN_THRESHOLD //threshold at 30
	low_threshold = 0.2 * STANDARD_ORGAN_THRESHOLD //threshold at 20

	low_threshold_passed = span_info("Distant objects become somewhat less tangible.")
	high_threshold_passed = span_info("Everything starts to look a lot less clear.")
	now_failing = span_warning("Darkness envelopes you, as your eyes go blind!")
	now_fixed = span_info("Color and shapes are once again perceivable.")
	high_threshold_cleared = span_info("Your vision functions passably once more.")
	low_threshold_cleared = span_info("Your vision is cleared of any ailment.")

	/// Sight flags this eye pair imparts on its user.
	var/sight_flags = NONE
	/// changes how the eyes overlay is applied, makes it apply over the lighting layer
	var/overlay_ignore_lighting = FALSE
	/// How much innate tint these eyes have
	var/tint = 0
	/// How much innare flash protection these eyes have, usually paired with tint
	var/flash_protect = FLASH_PROTECTION_NONE
	/// What level of invisibility these eyes can see
	var/see_invisible = SEE_INVISIBLE_LIVING
	/// How much darkness to cut out of your view (basically, night vision)
	var/lighting_cutoff = null
	/// List of color cutoffs from eyes, or null if not applicable
	var/list/color_cutoffs = null

	var/eye_color_left = null // set to a hex code to override a mob's left eye color
	var/eye_color_right = null // set to a hex code to override a mob's right eye color
	/// The icon file of that eyes as its applied to the mob
	var/eye_icon = 'icons/mob/human/human_eyes.dmi'
	/// The icon state of that eyes as its applied to the mob
	var/eye_icon_state = "eyes"
	/// Do these eyes have blinking animations
	var/blink_animation = TRUE
	/// Do these eyes have iris overlays
	var/iris_overlays = TRUE
	/// Should our blinking be synchronized or can separate eyes have (slightly) separate blinking times
	var/synchronized_blinking = TRUE
	// A pair of abstract eyelid objects (yes, really) used to animate blinking
	var/obj/effect/abstract/eyelid_effect/eyelid_left
	var/obj/effect/abstract/eyelid_effect/eyelid_right

	/// Glasses cannot be worn over these eyes. Currently unused
	var/no_glasses = FALSE
	/// indication that the eyes are undergoing some negative effect
	var/damaged = FALSE

/obj/item/organ/eyes/Initialize(mapload)
	. = ..()
	if (blink_animation)
		eyelid_left = new(src, eye_icon, "[eye_icon_state]_l")
		eyelid_right = new(src, eye_icon, "[eye_icon_state]_r")

/obj/item/organ/eyes/Destroy()
	QDEL_NULL(eyelid_left)
	QDEL_NULL(eyelid_right)
	return ..()

/obj/item/organ/eyes/on_mob_insert(mob/living/carbon/receiver, special, movement_flags)
	. = ..()

	receiver.cure_blind(NO_EYES)
	apply_damaged_eye_effects()
	// Ensures that non-player mobs get their eye colors assigned, as players get them from prefs
	if (ishuman(receiver))
		var/mob/living/carbon/human/as_human = receiver
		if (!eye_color_left)
			eye_color_left = as_human.eye_color_left
		if (!eye_color_right)
			eye_color_right = as_human.eye_color_right
	refresh(receiver, call_update = TRUE)

/// Refreshes the visuals of the eyes
/// If call_update is TRUE, we also will call udpate_body
/obj/item/organ/eyes/proc/refresh(mob/living/carbon/eye_owner = owner, call_update = TRUE)
	if(isnull(eye_owner))
		return
	if(HAS_TRAIT(eye_owner, TRAIT_NIGHT_VISION_WEAK) && !lighting_cutoff)
		lighting_cutoff = LIGHTING_CUTOFF_REAL_LOW

	eye_owner.update_sight()
	eye_owner.update_tint()

	if(!ishuman(eye_owner))
		return

	var/mob/living/carbon/human/affected_human = eye_owner
	if(eye_color_left)
		affected_human.add_eye_color_left(eye_color_left, EYE_COLOR_ORGAN_PRIORITY, update_body = FALSE)
	if(eye_color_right)
		affected_human.add_eye_color_right(eye_color_right, EYE_COLOR_ORGAN_PRIORITY, update_body = FALSE)
	if(call_update)
		affected_human.update_eyes()

/obj/item/organ/eyes/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	organ_owner.vis_contents -= eyelid_left
	organ_owner.vis_contents -= eyelid_right

	if(ishuman(organ_owner))
		var/mob/living/carbon/human/human_owner = organ_owner
		human_owner.remove_eye_color(EYE_COLOR_ORGAN_PRIORITY, update_body = FALSE)
		if(!special)
			human_owner.update_eyes(refresh = FALSE)

	// Cure blindness from eye damage
	organ_owner.cure_blind(EYE_DAMAGE)
	organ_owner.cure_nearsighted(EYE_DAMAGE)
	// Eye blind and temp blind go to, even if this is a bit of cheesy way to clear blindness
	organ_owner.remove_status_effect(/datum/status_effect/eye_blur)
	organ_owner.remove_status_effect(/datum/status_effect/temporary_blindness)
	// Then become blind anyways (if not special)
	if(!special)
		organ_owner.become_blind(NO_EYES)

	organ_owner.update_tint()
	organ_owner.update_sight()

/obj/item/organ/eyes/on_bodypart_insert(obj/item/bodypart/limb)
	. = ..()
	if(ishuman(limb.owner))
		limb.owner.update_eyes(refresh = FALSE)
	else
		limb.update_icon_dropped()

/obj/item/organ/eyes/on_bodypart_remove(obj/item/bodypart/limb, movement_flags)
	. = ..()
	update_appearance()
	if(ishuman(limb.owner))
		limb.owner.update_eyes(refresh = FALSE)
	else
		limb.update_icon_dropped()

#define OFFSET_X 1
#define OFFSET_Y 2

/// This proc generates a list of overlays that the eye displays on the given head
/obj/item/organ/eyes/proc/generate_body_overlay(obj/item/bodypart/head/my_head)
	if(!eye_icon_state || isnull(my_head))
		return list()

	var/eye_dir = my_head.owner ? null : SOUTH
	var/mutable_appearance/eye_left = mutable_appearance(eye_icon, "[eye_icon_state]_l", CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER))
	var/mutable_appearance/eye_right = mutable_appearance(eye_icon, "[eye_icon_state]_r", CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER))
	eye_left.dir = eye_dir
	eye_right.dir = eye_dir

	var/list/overlays = list(eye_left, eye_right)

	if(my_head.owner && !(my_head.owner.obscured_slots & HIDEEYES))
		overlays += get_emissive_overlays(eye_left, eye_right)

	if(my_head.head_flags & HEAD_EYECOLOR)
		eye_right.color = my_head.owner?.get_right_eye_color() || eye_color_right
		eye_left.color = my_head.owner?.get_left_eye_color() || eye_color_left
		var/list/eyelids = get_eyelid_overlays(eye_left, eye_right, my_head)
		if (LAZYLEN(eyelids))
			overlays += eyelids

	if(my_head.worn_face_offset)
		for (var/mutable_appearance/overlay as anything in overlays)
			my_head.worn_face_offset.apply_offset(overlay)

	return overlays

///Returns the two emissive overlays built for the left and right eyes, in order.
/obj/item/organ/eyes/proc/get_emissive_overlays(mutable_appearance/eye_left, mutable_appearance/eye_right)
	var/list/return_list = list()

	if(overlay_ignore_lighting)
		return_list += emissive_appearance(eye_left.icon, eye_left.icon_state, CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER), alpha = eye_left.alpha)
		return_list += emissive_appearance(eye_right.icon, eye_right.icon_state, CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER), alpha = eye_right.alpha)
	else
		return_list += emissive_blocker(eye_left.icon, eye_left.icon_state, CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER), alpha = eye_left.alpha)
		return_list += emissive_blocker(eye_right.icon, eye_right.icon_state, CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER), alpha = eye_right.alpha)

	return return_list

/obj/item/organ/eyes/update_overlays()
	. = ..()
	if (iris_overlays && eye_color_left && eye_color_right)
		var/mutable_appearance/left_iris = mutable_appearance(icon, "[icon_state]_iris_l")
		var/mutable_appearance/right_iris = mutable_appearance(icon, "[icon_state]_iris_r")
		var/list/color_left = rgb2num(eye_color_left, COLORSPACE_HSL)
		var/list/color_right = rgb2num(eye_color_right, COLORSPACE_HSL)
		// Ugly as sin? Indeed it is! But otherwise eyeballs turn out to be super dark, and this way even lighter colors are mostly preserved
		if (color_left[3])
			color_left[3] /= sqrt(color_left[3] * 0.01)
		if (color_right[3])
			color_right[3] /= sqrt(color_right[3] * 0.01)
		left_iris.color = rgb(color_left[1], color_left[2], color_left[3], space = COLORSPACE_HSL)
		right_iris.color = rgb(color_right[1], color_right[2], color_right[3], space = COLORSPACE_HSL)
		. += left_iris
		. += right_iris

#undef OFFSET_X
#undef OFFSET_Y

//Gotta reset the eye color, because that persists
/obj/item/organ/eyes/enter_wardrobe()
	. = ..()
	eye_color_left = initial(eye_color_left)
	eye_color_right = initial(eye_color_right)

/obj/item/organ/eyes/apply_organ_damage(damage_amount, maximum = maxHealth, required_organ_flag)
	. = ..()
	if(!owner)
		return FALSE
	apply_damaged_eye_effects()

/// Applies effects to our owner based on how damaged our eyes are
/obj/item/organ/eyes/proc/apply_damaged_eye_effects()
	// we're in healthy threshold, either try to heal (if damaged) or do nothing
	if(damage <= low_threshold)
		if(damaged)
			damaged = FALSE
			// clear nearsightedness from damage
			owner.cure_nearsighted(EYE_DAMAGE)
			// if we're still nearsighted, reset its severity
			// this is kinda icky, ideally we'd track severity to source but that's way more complex
			var/datum/status_effect/grouped/nearsighted/nearsightedness = owner.is_nearsighted()
			nearsightedness?.set_nearsighted_severity(1)
			// and cure blindness from damage
			owner.cure_blind(EYE_DAMAGE)
		return

	//various degrees of "oh fuck my eyes", from "point a laser at your eye" to "staring at the Sun" intensities
	// 50 - blind
	// 49-31 - nearsighted (2 severity)
	// 30-20 - nearsighted (1 severity)
	if(organ_flags & ORGAN_FAILING)
		// become blind from damage
		owner.become_blind(EYE_DAMAGE)

	else
		// become nearsighted from damage
		owner.become_nearsighted(EYE_DAMAGE)
		// update the severity of our nearsightedness based on our eye damage
		var/datum/status_effect/grouped/nearsighted/nearsightedness = owner.is_nearsighted()
		nearsightedness.set_nearsighted_severity(damage > high_threshold ? 2 : 1)

	damaged = TRUE

#define BASE_BLINKING_DELAY 5 SECONDS
#define RAND_BLINKING_DELAY 1 SECONDS
#define BLINK_DURATION 0.15 SECONDS
#define BLINK_LOOPS 5

/// Modifies eye overlays to also act as eyelids, both for blinking and for when you're knocked out cold
/obj/item/organ/eyes/proc/get_eyelid_overlays(mutable_appearance/eye_left, mutable_appearance/eye_right, obj/item/bodypart/head/my_head)
	var/mob/living/carbon/human/parent = my_head.owner
	// Robotic eyes or colorless heads don't get the privelege of having eyelids
	if (isnull(parent) || IS_ROBOTIC_ORGAN(src) || !my_head.draw_color || HAS_TRAIT(parent, TRAIT_NO_EYELIDS))
		return

	var/list/base_color = rgb2num(my_head.draw_color, COLORSPACE_HSL)
	base_color[2] *= 0.85
	base_color[3] *= 0.85
	var/eyelid_color = rgb(base_color[1], base_color[2], base_color[3], (length(base_color) >= 4 ? base_color[4] : null), COLORSPACE_HSL)
	// If we're knocked out, just color the eyes
	if (!parent.appears_alive() || HAS_TRAIT(parent, TRAIT_KNOCKEDOUT))
		eye_right.color = eyelid_color
		eye_left.color = eyelid_color
		return

	if (!blink_animation || HAS_TRAIT(parent, TRAIT_PREVENT_BLINKING))
		return

	eyelid_left.color = eyelid_color
	eyelid_right.color = eyelid_color
	eyelid_left.render_target = "*[REF(parent)]_eyelid_left"
	eyelid_right.render_target = "*[REF(parent)]_eyelid_right"
	parent.vis_contents += eyelid_left
	parent.vis_contents += eyelid_right
	animate_eyelids(parent)

	var/mutable_appearance/left_eyelid_overlay = mutable_appearance(layer = CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER))
	var/mutable_appearance/right_eyelid_overlay = mutable_appearance(layer = CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER))
	left_eyelid_overlay.render_source = "*[REF(parent)]_eyelid_left"
	right_eyelid_overlay.render_source = "*[REF(parent)]_eyelid_right"
	return list(left_eyelid_overlay, right_eyelid_overlay)

/// Animates one eyelid at a time, thanks BYOND and thanks animation chains
/obj/item/organ/eyes/proc/animate_eyelid(obj/effect/abstract/eyelid_effect/eyelid, mob/living/carbon/human/parent, sync_blinking = TRUE, list/anim_times = null)
	. = list()
	var/prevent_loops = HAS_TRAIT(parent, TRAIT_PREVENT_BLINK_LOOPS)
	animate(eyelid, alpha = 0, time = 0, loop = (prevent_loops ? 0 : -1))

	var/wait_time = rand(BASE_BLINKING_DELAY - RAND_BLINKING_DELAY, BASE_BLINKING_DELAY + RAND_BLINKING_DELAY)
	if (anim_times)
		if (sync_blinking)
			wait_time = anim_times[1]
		else
			wait_time = rand(max(BASE_BLINKING_DELAY - RAND_BLINKING_DELAY, anim_times[1] - RAND_BLINKING_DELAY), anim_times[1])

	animate(time = wait_time)
	. += wait_time

	var/cycles = (prevent_loops ? 1 : BLINK_LOOPS)
	for (var/i in 1 to cycles)
		if (anim_times)
			if (sync_blinking)
				wait_time = anim_times[i + 1]
			else
				wait_time = rand(max(BASE_BLINKING_DELAY - RAND_BLINKING_DELAY, anim_times[i + 1] - RAND_BLINKING_DELAY), anim_times[i + 1])
		else
			wait_time = rand(BASE_BLINKING_DELAY - RAND_BLINKING_DELAY, BASE_BLINKING_DELAY + RAND_BLINKING_DELAY)
		. += wait_time
		if (anim_times && !sync_blinking)
			// Make sure that we're somewhat in sync with the other eye
			var/offset_time = anim_times[i + 1] - wait_time
			if(offset_time) // For some reason having time == 0 in this case breaks animate
				animate(time = offset_time)
		animate(alpha = 255, time = 0)
		animate(time = BLINK_DURATION)
		if (i != cycles)
			animate(alpha = 0, time = 0)
			animate(time = wait_time)

/obj/item/organ/eyes/proc/blink(duration = BLINK_DURATION, restart_animation = TRUE)
	if(!blink_animation || !owner)
		return
	var/left_delayed = prob(50)
	// Storing blink delay so mistimed blinks of lizards don't get cut short
	var/sync_blinking = synchronized_blinking && (owner.getOrganLoss(ORGAN_SLOT_BRAIN) < BRAIN_DAMAGE_ASYNC_BLINKING)
	var/blink_delay = sync_blinking ? 0 : rand(0, RAND_BLINKING_DELAY)
	animate(eyelid_left, alpha = 0, time = 0)
	if (!sync_blinking && left_delayed)
		animate(time = blink_delay)
	animate(alpha = 255, time = 0)
	animate(time = duration)
	animate(alpha = 0, time = 0)
	animate(eyelid_right, alpha = 0, time = 0)
	if (!sync_blinking && !left_delayed)
		animate(time = blink_delay)
	animate(alpha = 255, time = 0)
	animate(time = duration)
	animate(alpha = 0, time = 0)
	if (restart_animation)
		addtimer(CALLBACK(src, PROC_REF(animate_eyelids), owner), blink_delay + duration)

/obj/item/organ/eyes/proc/animate_eyelids(mob/living/carbon/human/parent)
	if(!blink_animation)
		return
	var/sync_blinking = synchronized_blinking && (parent.getOrganLoss(ORGAN_SLOT_BRAIN) < BRAIN_DAMAGE_ASYNC_BLINKING)
	// Randomize order for unsynched animations
	if (sync_blinking || prob(50))
		var/list/anim_times = animate_eyelid(eyelid_left, parent, sync_blinking)
		animate_eyelid(eyelid_right, parent, sync_blinking, anim_times)
	else
		var/list/anim_times = animate_eyelid(eyelid_right, parent, sync_blinking)
		animate_eyelid(eyelid_left, parent, sync_blinking, anim_times)

/obj/effect/abstract/eyelid_effect
	name = "eyelid"
	layer = CALCULATE_MOB_OVERLAY_LAYER(EYES_LAYER)
	vis_flags = VIS_INHERIT_DIR | VIS_INHERIT_PLANE | VIS_INHERIT_ID

/obj/effect/abstract/eyelid_effect/Initialize(mapload, new_icon, new_state)
	. = ..()
	icon = new_icon
	icon_state = new_state

#undef BASE_BLINKING_DELAY
#undef RAND_BLINKING_DELAY
#undef BLINK_DURATION
#undef BLINK_LOOPS

/obj/item/organ/eyes/feel_for_damage(self_aware)
	// Eye damage has visual effects, so we don't really need to "feel" it when self-examining
	return ""

#define NIGHTVISION_LIGHT_OFF 0
#define NIGHTVISION_LIGHT_LOW 1
#define NIGHTVISION_LIGHT_MID 2
#define NIGHTVISION_LIGHT_HIG 3

/obj/item/organ/eyes/night_vision
	actions_types = list(/datum/action/item_action/organ_action/use)

	// These lists are used as the color cutoff for the eye
	// They need to be filled out for subtypes
	var/list/low_light_cutoff
	var/list/medium_light_cutoff
	var/list/high_light_cutoff
	var/light_level = NIGHTVISION_LIGHT_OFF

/obj/item/organ/eyes/night_vision/Initialize(mapload)
	. = ..()
#ifdef UNIT_TESTS
	if(type != /obj/item/organ/eyes/night_vision && (length(low_light_cutoff) != 3 || length(medium_light_cutoff) != 3 || length(high_light_cutoff) != 3))
		stack_trace("[type] did not have fully filled out color cutoff lists")
#endif
	color_cutoffs = low_light_cutoff?.Copy()
	light_level = NIGHTVISION_LIGHT_LOW

/obj/item/organ/eyes/night_vision/ui_action_click()
	sight_flags = initial(sight_flags)
	switch(light_level)
		if (NIGHTVISION_LIGHT_OFF)
			color_cutoffs = low_light_cutoff?.Copy()
			light_level = NIGHTVISION_LIGHT_LOW
		if (NIGHTVISION_LIGHT_LOW)
			color_cutoffs = medium_light_cutoff?.Copy()
			light_level = NIGHTVISION_LIGHT_MID
		if (NIGHTVISION_LIGHT_MID)
			color_cutoffs = high_light_cutoff?.Copy()
			light_level = NIGHTVISION_LIGHT_HIG
		else
			color_cutoffs = null
			light_level = NIGHTVISION_LIGHT_OFF
	owner.update_sight()

#undef NIGHTVISION_LIGHT_OFF
#undef NIGHTVISION_LIGHT_LOW
#undef NIGHTVISION_LIGHT_MID
#undef NIGHTVISION_LIGHT_HIG

/obj/item/organ/eyes/zombie
	name = "undead eyes"
	desc = "Somewhat counterintuitively, these half-rotten eyes actually have superior vision to those of a living human."
	color_cutoffs = list(25, 35, 5)

/obj/item/organ/eyes/alien
	name = "alien eyes"
	desc = "It turned out they had them after all!"
	sight_flags = SEE_MOBS
	color_cutoffs = list(25, 5, 42)

///Robotic

/obj/item/organ/eyes/robotic
	name = "robotic eyes"
	desc = "A very basic set of optical sensors with no extra vision modes or functions."
	icon_state = "cybernetic_eyeballs"
	iris_overlays = FALSE
	organ_flags = ORGAN_ROBOTIC

/obj/item/organ/eyes/robotic/emp_act(severity)
	. = ..()
	if((. & EMP_PROTECT_SELF) || !owner)
		return
	if(prob(30/severity))
		to_chat(owner, span_warning("Static obfuscates your vision!"))
		owner.flash_act(visual = 1)

/obj/item/organ/eyes/robotic/xray
	name = "\improper X-ray eyes"
	desc = "These cybernetic eyes will give you X-ray vision. Blinking is futile."
	eye_color_left = COLOR_BLACK
	eye_color_right = COLOR_BLACK
	sight_flags = SEE_MOBS | SEE_OBJS | SEE_TURFS
	flash_protect = FLASH_PROTECTION_SENSITIVE
	organ_traits = list(TRAIT_XRAY_VISION)

/obj/item/organ/eyes/robotic/xray/syndicate
	desc = "These cybernetic eyes will give you X-ray vision. Blinking is futile. On closer look, they have been modified to protect from sudden bright flashes."
	flash_protect = FLASH_PROTECTION_NONE

/obj/item/organ/eyes/robotic/thermals
	name = "thermal eyes"
	desc = "These cybernetic eye implants will give you thermal vision. Vertical slit pupil included."
	eye_color_left = "#ce2525"
	eye_color_right = "#ce2525"
	// We're gonna downshift green and blue a bit so darkness looks yellow
	color_cutoffs = list(25, 8, 5)
	sight_flags = SEE_MOBS
	flash_protect = FLASH_PROTECTION_SENSITIVE

/obj/item/organ/eyes/robotic/flashlight
	name = "flashlight eyes"
	desc = "It's two flashlights rigged together with some wire. Why would you put these in someone's head?"
	eye_color_left = "#fee5a3"
	eye_color_right = "#fee5a3"
	icon = 'icons/obj/lighting.dmi'
	icon_state = "flashlight_eyes"
	flash_protect = FLASH_PROTECTION_WELDER
	tint = INFINITY
	var/obj/item/flashlight/eyelight/eye

/obj/item/organ/eyes/robotic/flashlight/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/empprotection, EMP_PROTECT_ALL)

/obj/item/organ/eyes/robotic/flashlight/on_mob_insert(mob/living/carbon/victim)
	. = ..()
	if(!eye)
		eye = new /obj/item/flashlight/eyelight()
	eye.set_light_on(TRUE)
	eye.forceMove(victim)
	eye.update_brightness(victim)
	victim.become_blind("flashlight_eyes")

/obj/item/organ/eyes/robotic/flashlight/on_mob_remove(mob/living/carbon/victim)
	. = ..()
	eye.set_light_on(FALSE)
	eye.update_brightness(victim)
	eye.forceMove(src)
	victim.cure_blind("flashlight_eyes")

// Welding shield implant
/obj/item/organ/eyes/robotic/shield
	name = "shielded robotic eyes"
	desc = "These reactive micro-shields will protect you from welders and flashes without obscuring your vision."
	flash_protect = FLASH_PROTECTION_WELDER

/obj/item/organ/eyes/robotic/shield/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/empprotection, EMP_PROTECT_ALL)

#define MATCH_LIGHT_COLOR 1
#define USE_CUSTOM_COLOR 0
#define UPDATE_LIGHT 0
#define UPDATE_EYES_LEFT 1
#define UPDATE_EYES_RIGHT 2

/obj/item/organ/eyes/robotic/glow
	name = "High Luminosity Eyes"
	desc = "Special glowing eyes, used by snowflakes who want to be special."
	eye_color_left = COLOR_BLACK
	eye_color_right = COLOR_BLACK
	actions_types = list(/datum/action/item_action/organ_action/use, /datum/action/item_action/organ_action/toggle)
	var/max_light_beam_distance = 5
	var/obj/item/flashlight/eyelight/glow/eye
	/// base icon state for eye overlays
	var/base_eye_state = "eyes_glow_gs"
	/// Whether or not to match the eye color to the light or use a custom selection
	var/eye_color_mode = USE_CUSTOM_COLOR
	/// The selected color for the light beam itself
	var/light_color_string = COLOR_WHITE
	/// The custom selected eye color for the left eye. Defaults to the mob's natural eye color
	var/left_eye_color_string
	/// The custom selected eye color for the right eye. Defaults to the mob's natural eye color
	var/right_eye_color_string

/obj/item/organ/eyes/robotic/glow/Initialize(mapload)
	. = ..()
	eye = new /obj/item/flashlight/eyelight/glow

/obj/item/organ/eyes/robotic/glow/Destroy()
	. = ..()
	deactivate(close_ui = TRUE)
	QDEL_NULL(eye)

/obj/item/organ/eyes/robotic/glow/emp_act()
	. = ..()
	if(!eye.light_on || . & EMP_PROTECT_SELF)
		return
	deactivate(close_ui = TRUE)

/obj/item/organ/eyes/robotic/glow/on_mob_insert(mob/living/carbon/eye_recipient, special = FALSE, movement_flags)
	. = ..()
	left_eye_color_string = eye_color_left
	right_eye_color_string = eye_color_right
	update_mob_eye_color(eye_recipient)
	deactivate(close_ui = TRUE)
	eye.forceMove(eye_recipient)

/obj/item/organ/eyes/robotic/glow/on_mob_remove(mob/living/carbon/eye_owner)
	deactivate(eye_owner, close_ui = TRUE)
	if(!QDELETED(eye))
		eye.forceMove(src)
	return ..()

/obj/item/organ/eyes/robotic/glow/ui_status(mob/user)
	if(!QDELETED(owner))
		if(owner == user)
			return min(
				ui_status_user_is_abled(user, src),
				ui_status_only_living(user),
			)
		else
			return UI_CLOSE
	return ..()

/obj/item/organ/eyes/robotic/glow/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HighLuminosityEyesMenu")
		ui.open()

/obj/item/organ/eyes/robotic/glow/ui_data(mob/user)
	var/list/data = list()

	data["eyeColor"] = list(
		mode = eye_color_mode,
		hasOwner = !!owner,
		left = left_eye_color_string,
		right = right_eye_color_string,
	)
	data["lightColor"] = light_color_string
	data["range"] = eye.light_range

	return data

/obj/item/organ/eyes/robotic/glow/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(.)
		return

	switch(action)
		if("set_range")
			var/new_range = params["new_range"]
			set_beam_range(new_range)
			return TRUE
		if("pick_color")
			var/new_color = tgui_color_picker(
				usr,
				"Choose eye color color:",
				"High Luminosity Eyes Menu",
				light_color_string
			)
			if(new_color)
				var/to_update = params["to_update"]
				set_beam_color(new_color, to_update)
				return TRUE
		if("enter_color")
			var/new_color = LOWER_TEXT(params["new_color"])
			var/to_update = params["to_update"]
			set_beam_color(new_color, to_update, sanitize = TRUE)
			return TRUE
		if("random_color")
			var/to_update = params["to_update"]
			randomize_color(to_update)
			return TRUE
		if("toggle_eye_color")
			toggle_eye_color_mode()
			return TRUE

/obj/item/organ/eyes/robotic/glow/ui_action_click(mob/user, action)
	if(istype(action, /datum/action/item_action/organ_action/toggle))
		toggle_active()
	else if(istype(action, /datum/action/item_action/organ_action/use))
		ui_interact(user)

/**
 * Activates the light
 *
 * Turns on the attached flashlight object, updates the mob overlay to be added.
 */
/obj/item/organ/eyes/robotic/glow/proc/activate()
	if(eye.light_range)
		eye.set_light_on(TRUE)
	else
		eye.light_on = TRUE // at range 0 we are just going to make the eyes glow emissively, no light overlay
	update_mob_eye_color()


/**
 * Deactivates the light
 *
 * Turns off the attached flashlight object, closes UIs, updates the mob overlay to be removed.
 * Arguments:
 * * mob/living/carbon/eye_owner - the mob who the eyes belong to
 * * close_ui - whether or not to close the ui
 */
/obj/item/organ/eyes/robotic/glow/proc/deactivate(mob/living/carbon/eye_owner = owner, close_ui = FALSE)
	if(close_ui)
		SStgui.close_uis(src)
	eye.set_light_on(FALSE)
	update_mob_eye_color(eye_owner)

/**
 * Randomizes the light color
 *
 * Picks a random color and sets the beam color to that
 * Arguments:
 * * to_update - whether we are setting the color for the light beam itself, or the individual eyes
 */
/obj/item/organ/eyes/robotic/glow/proc/randomize_color(to_update = UPDATE_LIGHT)
	var/new_color = "#"
	for(var/i in 1 to 3)
		new_color += num2hex(rand(0, 255), 2)
	set_beam_color(new_color, to_update)

/**
 * Setter function for the light's range
 *
 * Sets the light range of the attached flashlight object
 * Includes some 'unique' logic to accomodate for some quirks of the lighting system
 * Arguments:
 * * new_range - the new range to set
 */
/obj/item/organ/eyes/robotic/glow/proc/set_beam_range(new_range)
	var/old_light_range = eye.light_range
	if(old_light_range == 0 && new_range > 0 && eye.light_on) // turn bring back the light overlay if we were previously at 0 (aka emissive eyes only)
		eye.light_on = FALSE // this is stupid, but this has to be FALSE for set_light_on() to work.
		eye.set_light_on(TRUE)
	eye.set_light_range(clamp(new_range, 0, max_light_beam_distance))

/**
 * Setter function for the light's color
 *
 * Sets the light color of the attached flashlight object. Sets the eye color vars of this eye organ as well and then updates the mob's eye color.
 * Arguments:
 * * newcolor - the new color hex string to set
 * * to_update - whether we are setting the color for the light beam itself, or the individual eyes
 * * sanitize - whether the hex string should be sanitized
 */
/obj/item/organ/eyes/robotic/glow/proc/set_beam_color(newcolor, to_update = UPDATE_LIGHT, sanitize = FALSE)
	var/newcolor_string
	if(sanitize)
		newcolor_string = sanitize_hexcolor(newcolor)
	else
		newcolor_string = newcolor
	switch(to_update)
		if(UPDATE_LIGHT)
			light_color_string = newcolor_string
			eye.set_light_color(newcolor_string)
		if(UPDATE_EYES_LEFT)
			left_eye_color_string = newcolor_string
		if(UPDATE_EYES_RIGHT)
			right_eye_color_string = newcolor_string

	update_mob_eye_color()

/**
 * Toggle the attached flashlight object on or off
 */
/obj/item/organ/eyes/robotic/glow/proc/toggle_active()
	if(eye.light_on)
		deactivate()
	else
		activate()

/**
 * Toggles for the eye color mode
 *
 * Toggles the eye color mode on or off and then calls an update on the mob's eye color
 */
/obj/item/organ/eyes/robotic/glow/proc/toggle_eye_color_mode()
	eye_color_mode = !eye_color_mode
	update_mob_eye_color()

/**
 * Updates the mob eye color
 *
 * Updates the eye color to reflect on the mob's body if it's possible to do so
 * Arguments:
 * * mob/living/carbon/eye_owner - the mob to update the eye color appearance of
 */
/obj/item/organ/eyes/robotic/glow/proc/update_mob_eye_color(mob/living/carbon/eye_owner = owner)
	switch(eye_color_mode)
		if(MATCH_LIGHT_COLOR)
			eye_color_left = light_color_string
			eye_color_right = light_color_string
		if(USE_CUSTOM_COLOR)
			eye_color_left = left_eye_color_string
			eye_color_right = right_eye_color_string

	if(QDELETED(eye_owner) || !ishuman(eye_owner)) //Other carbon mobs don't have eye color.
		return

	if(!eye.light_on)
		eye_icon_state = initial(eye_icon_state)
		overlay_ignore_lighting = FALSE
	else
		overlay_ignore_lighting = TRUE
		eye_icon_state = base_eye_state

	var/obj/item/bodypart/head/head = eye_owner.get_bodypart(BODY_ZONE_HEAD) //if we have eyes we definently have a head anyway
	var/previous_flags = head.head_flags
	head.head_flags = previous_flags | HEAD_EYECOLOR
	var/mob/living/carbon/human/human_owner = eye_owner
	human_owner.update_eyes()
	head.head_flags = previous_flags

#undef MATCH_LIGHT_COLOR
#undef USE_CUSTOM_COLOR
#undef UPDATE_LIGHT
#undef UPDATE_EYES_LEFT
#undef UPDATE_EYES_RIGHT


/obj/item/organ/eyes/moth
	name = "moth eyes"
	desc = "These eyes seem to have increased sensitivity to bright light, with a small improvement to low light vision."
	eye_icon = 'icons/mob/human/species/moth/eyes.dmi'
	eye_icon_state = "eyes"
	icon_state = "eyeballs-moth"
	blink_animation = FALSE
	iris_overlays = FALSE
	lighting_cutoff = LIGHTING_CUTOFF_REAL_LOW
	flash_protect = FLASH_PROTECTION_SENSITIVE

/obj/item/organ/eyes/moth/domestic
	name = "domestic moth eyes"
	desc = "A mutation of natural moth eyes present in more gregarious specimens."
	eye_icon_state = "motheyes"

/obj/item/organ/eyes/jelly
	name = "jelly eyes"
	desc = "These eyes are made of a soft jelly. Unlike all other eyes, though, there are three of them."
	eye_icon_state = "jelleyes"
	icon_state = "eyeballs-jelly"
	blink_animation = FALSE
	iris_overlays = FALSE

/obj/item/organ/eyes/snail
	name = "snail eyes"
	desc = "These eyes seem to have a large range, but might be cumbersome with glasses."
	eye_icon_state = "snail_eyes"
	icon_state = "snail_eyeballs"
	blink_animation = FALSE
	iris_overlays = FALSE

/obj/item/organ/eyes/lizard
	name = "reptile eyes"
	desc = "A pair of reptile eyes with thin vertical slits for pupils."
	icon_state = "lizard_eyes"
	synchronized_blinking = FALSE

/obj/item/organ/eyes/apid
	name = "apid eyes"
	desc = "Designed for navigating dark hives, these eyes have improvement to low light vision."
	// Amber, and just bright enough to count as nightvision
	color_cutoffs = list(15, 12, 3)

#define PSYPHOZA_BLINDNESS_SOURCE "uncurable"

/obj/item/organ/eyes/psyphoza
	name = "psyphoza eyes"
	desc = "Conduits for psychic energy, hardly even eyes."
	icon_state = "psyphoza_eyeballs"
	iris_overlays = FALSE
	lighting_cutoff = LIGHTING_CUTOFF_HIGH
	sight_flags = SEE_MOBS | SEE_OBJS | SEE_TURFS

/obj/item/organ/eyes/psyphoza/Insert(mob/living/carbon/eye_owner, special = FALSE, movement_flags, initialising)
	. = ..()
	eye_owner.become_blind_with_overlay(PSYPHOZA_BLINDNESS_SOURCE, /atom/movable/screen/fullscreen/blind/psychic)

	var/datum/action/item_action/organ_action/psychic_highlight/highlight_ability = new(src)
	highlight_ability.Grant(eye_owner)

/obj/item/organ/eyes/psyphoza/Remove(mob/living/carbon/eye_owner, special = FALSE, movement_flags)
	eye_owner.cure_blind(PSYPHOZA_BLINDNESS_SOURCE)
	var/datum/action/item_action/organ_action/psychic_highlight/highlight_ability = locate() in eye_owner.actions
	highlight_ability?.Remove(eye_owner)
	return ..()

#undef PSYPHOZA_BLINDNESS_SOURCE

/obj/item/organ/eyes/diona
	name = "receptor node"
	desc = "A combination of plant matter and neurons used to produce visual feedback."
	icon_state = "diona_eyeballs"
	iris_overlays = FALSE
	organ_flags = ORGAN_UNREMOVABLE
	flash_protect = FLASH_PROTECTION_SENSITIVE

