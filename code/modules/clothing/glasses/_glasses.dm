//Glasses
/obj/item/clothing/glasses
	abstract_type = /obj/item/clothing/glasses
	name = "glasses"
	icon = 'icons/obj/clothing/glasses.dmi'
	w_class = WEIGHT_CLASS_SMALL
	flags_cover = GLASSESCOVERSEYES
	slot_flags = ITEM_SLOT_EYES
	strip_delay = 20
	equip_delay_other = 25
	resistance_flags = NONE
	custom_materials = list(/datum/material/glass = 250)
	gender = PLURAL
	pickup_sound = /datum/sound_effect/glasses_pickup
	drop_sound = /datum/sound_effect/glasses_drop
	equip_sound = /datum/sound_effect/glasses_equip
	var/vision_flags = 0
	var/invis_view = SEE_INVISIBLE_LIVING //admin only for now
	/// Override to allow glasses to set higher than normal see_invis
	var/invis_override = 0
	/// A percentage of how much rgb to "max" on the lighting plane
	/// This lets us brighten darkness without washing out bright color
	var/lighting_cutoff = null
	/// Similar to lighting_cutoff, except it has individual r g and b components in the same 0-100 scale
	var/list/color_cutoffs = null
	/// The current hud icons
	var/list/icon/current = list()
	/// Colors your vision when worn
	var/glass_colour_type
	/// Whether or not vision coloring is forcing
	var/forced_glass_color = FALSE
	var/emissive_state = null

/obj/item/clothing/glasses/Initialize(mapload)
	. = ..()
	update_appearance(UPDATE_OVERLAYS)

/obj/item/clothing/glasses/suicide_act(mob/living/carbon/user)
	user.visible_message(span_suicide("[user] is stabbing \the [src] into [user.p_their()] eyes! It looks like [user.p_theyre()] trying to commit suicide!"))
	return BRUTELOSS

/obj/item/clothing/glasses/examine(mob/user)
	. = ..()
	if(glass_colour_type && ishuman(user))
		. += span_notice("Alt-click to toggle [p_their()] colors.")

/obj/item/clothing/glasses/update_overlays()
	. = ..()
	if (emissive_state)
		. += emissive_appearance(icon, emissive_state, layer, 100)
		ADD_LUM_SOURCE(src, LUM_SOURCE_MANAGED_OVERLAY)

/obj/item/clothing/glasses/worn_overlays(mutable_appearance/standing, isinhands = FALSE, icon_file, item_layer, atom/origin)
	. = ..()
	// If we have an emissive state, add it to the worn icon too
	if (!isinhands && emissive_state)
		. += emissive_appearance(icon_file, emissive_state, item_layer, 100, filters = origin.filters)
		ADD_LUM_SOURCE(origin, LUM_SOURCE_GLASSES)

/obj/item/clothing/glasses/visor_toggling()
	..()
	alternate_worn_layer = up ? ABOVE_BODY_FRONT_HEAD_LAYER : null
	if(visor_vars_to_toggle & VISOR_VISIONFLAGS)
		vision_flags ^= initial(vision_flags)
	if(visor_vars_to_toggle & VISOR_INVISVIEW)
		invis_view ^= initial(invis_view)

/obj/item/clothing/glasses/weldingvisortoggle(mob/user)
	. = ..()
	if(. && user)
		user.update_sight()

//called when thermal glasses are emped.
/obj/item/clothing/glasses/proc/thermal_overload()
	if(ishuman(src.loc))
		var/mob/living/carbon/human/H = src.loc
		var/obj/item/organ/eyes/eyes = H.get_organ_slot(ORGAN_SLOT_EYES)
		if(!H.is_blind())
			if(H.glasses == src)
				to_chat(H, span_danger("[src] overloads and blinds you!"))
				H.flash_act(visual = 1)
				H.adjust_temp_blindness(6 SECONDS)
				H.set_eye_blur_if_lower(10 SECONDS)
				eyes.apply_organ_damage(5)

/obj/item/clothing/glasses/meson
	name = "optical meson scanner"
	desc = "Used by engineering and mining staff to see basic structural and terrain layouts through walls, regardless of lighting conditions."
	icon_state = "meson"
	inhand_icon_state = "meson"
	emissive_state = "meson_emissive"
	clothing_traits = list(TRAIT_MADNESS_IMMUNE, TRAIT_MESON_VISION)
	vision_flags = SEE_TURFS
	// Mesons get to be lightly green
	color_cutoffs = list(5, 15, 5)
	glass_colour_type = /datum/client_colour/glass_colour/lightgreen
	pickup_sound = /datum/sound_effect/goggles_pickup
	drop_sound = /datum/sound_effect/goggles_drop
	equip_sound = /datum/sound_effect/goggles_equip

/obj/item/clothing/glasses/meson/suicide_act(mob/living/carbon/user)
	user.visible_message(span_suicide("[user] is putting \the [src] to [user.p_their()] eyes and overloading the brightness! It looks like [user.p_theyre()] trying to commit suicide!"))
	return BRUTELOSS

/obj/item/clothing/glasses/meson/night
	name = "night vision meson scanner"
	desc = "An optical meson scanner fitted with an amplified visible light spectrum overlay, providing greater visual clarity in darkness."
	icon_state = "nvgmeson"
	inhand_icon_state = "nvgmeson"
	emissive_state = "nvgmeson_emissive"
	flash_protect = FLASH_PROTECTION_SENSITIVE
	// Night vision mesons get the same but more intense
	color_cutoffs = list(10, 35, 10)
	glass_colour_type = /datum/client_colour/glass_colour/green

/obj/item/clothing/glasses/meson/gar
	name = "gar mesons"
	desc = "Do the impossible, see the invisible!"
	icon_state = "garm"
	inhand_icon_state = "garm"
	alternate_worn_layer = ABOVE_BODY_FRONT_HEAD_LAYER
	force = 10
	throwforce = 10
	throw_speed = 4
	attack_verb_continuous = list("slices")
	attack_verb_simple = list("slice")
	hitsound = 'sound/weapons/bladeslice.ogg'
	sharpness = SHARP
	bleed_force = BLEED_SURFACE

/obj/item/clothing/glasses/meson/prescription
	name = "prescription meson scanner"
	desc = "A crude combination between a pair of prescription glasses and the electronics of a meson scanner."
	icon_state = "prescmeson"
	inhand_icon_state = "glasses"
	emissive_state = "prehud_emissive"
	clothing_traits = list(TRAIT_MADNESS_IMMUNE, TRAIT_NEARSIGHTED_CORRECTED)

/obj/item/clothing/glasses/science
	name = "science goggles"
	desc = "A pair of snazzy goggles used to protect against chemical spills. Fitted with an analyzer for scanning items and reagents."
	icon_state = "purple"
	inhand_icon_state = "glasses"
	emissive_state = "meson_emissive"
	actions_types = list(/datum/action/item_action/toggle_research_scanner)
	glass_colour_type = /datum/client_colour/glass_colour/purple
	resistance_flags = ACID_PROOF
	armor_type = /datum/armor/glasses_science
	clothing_traits = list(TRAIT_REAGENT_SCANNER)
	pickup_sound = /datum/sound_effect/goggles_pickup
	drop_sound = /datum/sound_effect/goggles_drop
	equip_sound = /datum/sound_effect/goggles_equip

/datum/armor/glasses_science
	fire = 80
	acid = 100

/obj/item/clothing/glasses/science/item_action_slot_check(slot)
	if(slot == ITEM_SLOT_EYES)
		return 1

/obj/item/clothing/glasses/science/prescription
	name = "prescription science goggles"
	desc = "A crude combination between a pair of prescription glasses and the electronics of science goggles."
	icon_state = "prescscihud"
	emissive_state = "prehud_emissive"
	resistance_flags = NONE
	armor_type = /datum/armor/science_prescription
	clothing_traits = list(TRAIT_REAGENT_SCANNER, TRAIT_NEARSIGHTED_CORRECTED)

/datum/armor/science_prescription
	fire = 20
	acid = 40

/obj/item/clothing/glasses/science/sciencesun
	name = "science sunglasses"
	desc = "A pair of sunglasses outfitted with apparatus to scan reagents, as well as providing an innate understanding of liquid viscosity while in motion. Has enhanced shielding which blocks flashes."
	icon_state = "sunhudscience"
	inhand_icon_state = "sunhudscience"
	emissive_state = "sun_emissive"
	flash_protect = FLASH_PROTECTION_FLASH

/obj/item/clothing/glasses/science/sciencesun/degraded
	name = "degraded science sunglasses"
	desc = "A pair of sunglasses outfitted with apparatus to scan reagents, as well as providing an innate understanding of liquid viscosity while in motion."
	flash_protect = FLASH_PROTECTION_NONE

/obj/item/clothing/glasses/science/night
	name = "night vision science goggles"
	desc = "A pair of snazzy goggles to protect against chemical spills, AND your fear of the dark! Fitted with an analyzer for scanning items and reagents."
	icon_state = "purplenight"
	inhand_icon_state = "purplenight"
	emissive_state = "nvgmeson_emissive"
	flags_cover = GLASSESCOVERSEYES
	flash_protect = FLASH_PROTECTION_SENSITIVE
	// Dark green
	color_cutoffs = list(10, 25, 10)
	glass_colour_type = /datum/client_colour/glass_colour/green

/obj/item/clothing/glasses/night
	name = "night vision goggles"
	desc = "You can totally see in the dark now!"
	icon_state = "night"
	inhand_icon_state = "glasses"
	emissive_state = "nvg_emissive"
	flags_cover = GLASSESCOVERSEYES
	flash_protect = FLASH_PROTECTION_SENSITIVE
	// Dark green
	color_cutoffs = list(10, 25, 10)
	glass_colour_type = /datum/client_colour/glass_colour/green

/obj/item/clothing/glasses/science/suicide_act(mob/living/carbon/user)
	user.visible_message(span_suicide("[user] is tightening \the [src]'s straps around [user.p_their()] neck! It looks like [user.p_theyre()] trying to commit suicide!"))
	return OXYLOSS

/obj/item/clothing/glasses/eyepatch
	name = "eyepatch"
	desc = "Yarr."
	icon_state = "eyepatch"
	inhand_icon_state = null
	dog_fashion = /datum/dog_fashion/head/eyepatch
	pickup_sound = null
	drop_sound = null
	equip_sound = null
	custom_materials = null

/obj/item/clothing/glasses/monocle
	name = "monocle"
	desc = "Such a dapper eyepiece!"
	icon_state = "monocle"
	inhand_icon_state = "headset" // lol
	clothing_traits = list(TRAIT_NEARSIGHTED_CORRECTED)

/obj/item/clothing/glasses/material
	name = "optical material scanner"
	desc = "Very confusing glasses."
	icon_state = "material"
	inhand_icon_state = "glasses"
	flags_cover = GLASSESCOVERSEYES
	vision_flags = SEE_OBJS
	glass_colour_type = /datum/client_colour/glass_colour/lightblue
	pickup_sound = /datum/sound_effect/goggles_pickup
	drop_sound = /datum/sound_effect/goggles_drop
	equip_sound = /datum/sound_effect/goggles_equip

/obj/item/clothing/glasses/material/mining
	name = "optical material scanner"
	desc = "Used by miners to detect ores deep within the rock."
	icon_state = "material"
	inhand_icon_state = "glasses"

/obj/item/clothing/glasses/material/mining/gar
	name = "gar material scanner"
	desc = "Do the impossible, see the invisible!"
	icon_state = "garm"
	inhand_icon_state = "garm"
	alternate_worn_layer = ABOVE_BODY_FRONT_HEAD_LAYER
	force = 10
	throwforce = 20
	throw_speed = 4
	attack_verb_continuous = list("slices")
	attack_verb_simple = list("slice")
	hitsound = 'sound/weapons/bladeslice.ogg'
	sharpness = SHARP
	bleed_force = BLEED_SURFACE
	glass_colour_type = /datum/client_colour/glass_colour/lightgreen

/obj/item/clothing/glasses/regular
	name = "prescription glasses"
	desc = "Made by Nerd. Co."
	icon_state = "glasses"
	inhand_icon_state = "glasses"
	flags_cover = GLASSESCOVERSEYES
	clothing_traits = list(TRAIT_NEARSIGHTED_CORRECTED)

/obj/item/clothing/glasses/regular/atom_destruction(damage_flag)
	. = ..()
	detach_clothing_traits(TRAIT_NEARSIGHTED_CORRECTED)

/obj/item/clothing/glasses/regular/welder_act(mob/living/user, obj/item/I)
	. = ..()
	if(damaged_clothes == CLOTHING_PRISTINE)
		return
	if(!I.tool_start_check(user, amount=1))
		return
	if(I.use_tool(src, user, 10, volume=30))
		user.visible_message(span_notice("[user] welds [src] back together."),\
					span_notice("You weld [src] back together."))
		repair()
		return TRUE

/obj/item/clothing/glasses/regular/repair()
	. = ..()
	attach_clothing_traits(TRAIT_NEARSIGHTED_CORRECTED)

/obj/item/clothing/glasses/regular/jamjar
	name = "jamjar glasses"
	desc = "Also known as Virginity Protectors."
	icon_state = "jamjar_glasses"
	inhand_icon_state = "jamjar_glasses"

/obj/item/clothing/glasses/regular/hipster
	name = "hipster glasses"
	desc = "Made by Uncool. Co."
	icon_state = "hipster_glasses"
	inhand_icon_state = null

/obj/item/clothing/glasses/regular/circle
	name = "circle glasses"
	desc = "Why would you wear something so controversial yet so brave?"
	icon_state = "circle_glasses"
	inhand_icon_state = null

/obj/item/clothing/glasses/sunglasses/circle_sunglasses
	name = "circle sunglasses"
	desc = "Shit's pimpin'"
	icon_state = "circle_sunglasses"
	inhand_icon_state = "circle_sunglasses"

//Here lies green glasses, so ugly they died. RIP

/obj/item/clothing/glasses/sunglasses
	name = "sunglasses"
	desc = "Strangely ancient technology used to help provide rudimentary eye cover. They do not provide flash protection."
	icon_state = "sun"
	inhand_icon_state = "sunglasses"
	flags_cover = GLASSESCOVERSEYES
	tint = 1
	glass_colour_type = /datum/client_colour/glass_colour/gray
	dog_fashion = /datum/dog_fashion/head

/obj/item/clothing/glasses/sunglasses/advanced
	name = "advanced sunglasses"
	desc = "Strangely ancient technology used to help provide rudimentary eye cover. Has enhanced shielding which blocks flashes."
	flash_protect = FLASH_PROTECTION_FLASH
	custom_price = 100

/obj/item/clothing/glasses/sunglasses/advanced/reagent
	name = "beer goggles"
	desc = "A pair of sunglasses outfitted with apparatus to scan reagents, as well as providing an innate understanding of liquid viscosity while in motion. Has enhanced shielding which blocks flashes."
	clothing_traits = list(TRAIT_BOOZE_SLIDER, TRAIT_REAGENT_SCANNER)

/obj/item/clothing/glasses/sunglasses/advanced/garb
	name = "black gar glasses"
	desc = "Go beyond impossible and kick reason to the curb!  Has enhanced shielding which blocks flashes."
	icon_state = "garb"
	inhand_icon_state = "garb"
	alternate_worn_layer = ABOVE_BODY_FRONT_HEAD_LAYER
	force = 10
	throwforce = 10
	throw_speed = 4
	attack_verb_continuous = list("slices")
	attack_verb_simple = list("slice")
	hitsound = 'sound/weapons/bladeslice.ogg'
	sharpness = SHARP
	bleed_force = BLEED_SURFACE

/obj/item/clothing/glasses/sunglasses/advanced/garb/supergarb
	name = "black giga gar glasses"
	desc = "Believe in us humans.  Has enhanced shielding which blocks flashes."
	icon_state = "supergarb"
	inhand_icon_state = "garb"
	force = 12
	throwforce = 12

/obj/item/clothing/glasses/sunglasses/advanced/gar
	name = "gar glasses"
	desc = "Just who the hell do you think I am?!  Has enhanced shielding which blocks flashes."
	icon_state = "gar"
	inhand_icon_state = "gar"
	force = 10
	throwforce = 10
	throw_speed = 4
	attack_verb_continuous = list("slices")
	attack_verb_simple = list("slice")
	hitsound = 'sound/weapons/bladeslice.ogg'
	sharpness = SHARP
	bleed_force = BLEED_SURFACE
	glass_colour_type = /datum/client_colour/glass_colour/orange

/obj/item/clothing/glasses/sunglasses/advanced/gar/supergar
	name = "giga gar glasses"
	desc = "We evolve past the person we were a minute before. Little by little we advance with each turn. That's how a drill works!  Has enhanced shielding which blocks flashes."
	icon_state = "supergar"
	inhand_icon_state = "gar"
	force = 12
	throwforce = 12
	glass_colour_type = /datum/client_colour/glass_colour/red

/obj/item/clothing/glasses/welding
	name = "welding goggles"
	desc = "Protects the eyes from welders; approved by the mad scientist association."
	icon_state = "welding-g"
	inhand_icon_state = "welding-g"
	actions_types = list(/datum/action/item_action/toggle)
	custom_materials = list(/datum/material/iron = 250)
	flash_protect = FLASH_PROTECTION_WELDER
	tint = 2
	visor_vars_to_toggle = VISOR_FLASHPROTECT | VISOR_TINT
	flags_cover = GLASSESCOVERSEYES
	glass_colour_type = /datum/client_colour/glass_colour/gray
	pickup_sound = /datum/sound_effect/goggles_pickup
	drop_sound = /datum/sound_effect/goggles_drop
	equip_sound = /datum/sound_effect/goggles_equip

/obj/item/clothing/glasses/welding/attack_self(mob/user)
	weldingvisortoggle(user)

/obj/item/clothing/glasses/welding/ghostbuster
	name = "optical ecto-scanner"
	desc = "A bulky pair of unwieldy glasses that lets you see things best left unseen. Obscures vision, but also has enhanced shielding which blocks flashes."
	icon_state = "bustin-g"
	inhand_icon_state = "bustin-g"
	flash_protect = FLASH_PROTECTION_WELDER
	tint = 2
	glass_colour_type = /datum/client_colour/glass_colour/green
	var/next_use_time = 0

/obj/item/clothing/glasses/welding/ghostbuster/Initialize(mapload)
	. = ..()
	//Have the HUD enabled by default, since the glasses start in the down position.
	var/datum/component/team_monitor/worn/ghost_vision = AddComponent(/datum/component/team_monitor/worn, "ghost", 1)
	ghost_vision.toggle_hud(TRUE, null)

/obj/item/clothing/glasses/welding/ghostbuster/weldingvisortoggle()
	if(next_use_time > world.time)
		return
	. = ..()

/obj/item/clothing/glasses/welding/ghostbuster/visor_toggling()
	..()
	next_use_time = world.time + 1 SECONDS
	//Set to null by default, unless we are inside of a human
	var/mob/living/carbon/C = null
	if(iscarbon(loc))
		C = loc
		//If the user isn't wearing the glasses, don't update things for them.
		if(C.glasses != src)
			C = null
	//Toggle the hud of the component
	//Pass in the wearer, or null if they are not wearing the goggles
	var/datum/component/team_monitor/worn/ghost_vision = GetComponent(/datum/component/team_monitor/worn)
	ghost_vision.toggle_hud(!ghost_vision.hud_visible, C)
	//Update the hud colour
	if(ghost_vision.hud_visible)
		change_glass_color(C, initial(glass_colour_type))
	else
		change_glass_color(C, null)

/obj/item/clothing/glasses/blindfold
	name = "blindfold"
	desc = "Covers the eyes, preventing sight."
	icon_state = "blindfold"
	inhand_icon_state = "blindfold"
	flash_protect = FLASH_PROTECTION_WELDER
	flags_cover = GLASSESCOVERSEYES
	tint = INFINITY // You WILL Be blind, no matter what
	dog_fashion = /datum/dog_fashion/head

/obj/item/clothing/glasses/blindfold/white
	name = "blind personnel blindfold"
	desc = "Indicates that the wearer suffers from blindness."
	icon_state = "blindfoldwhite"
	inhand_icon_state = null
	var/colored_before = FALSE

/obj/item/clothing/glasses/blindfold/white/visual_equipped(mob/living/carbon/human/user, slot)
	if(ishuman(user) && (slot & ITEM_SLOT_EYES) && !colored_before)
		add_atom_colour(BlendRGB(user.eye_color_left, user.eye_color_right, 0.5), FIXED_COLOUR_PRIORITY)
		user.update_worn_glasses() //Color might have been changed by update_icon.
	return ..()

/obj/item/clothing/glasses/sunglasses/advanced/big
	icon_state = "bigsunglasses"
	inhand_icon_state = "bigsunglasses"

/obj/item/clothing/glasses/thermal
	name = "optical thermal scanner"
	desc = "Thermals in the shape of glasses."
	icon_state = "thermal"
	inhand_icon_state = "glasses"
	vision_flags = SEE_MOBS
	// Going for an orange color here
	color_cutoffs = list(25, 8, 5)
	flash_protect = FLASH_PROTECTION_SENSITIVE
	flags_cover = GLASSESCOVERSEYES
	glass_colour_type = /datum/client_colour/glass_colour/red
	pickup_sound = /datum/sound_effect/goggles_pickup
	drop_sound = /datum/sound_effect/goggles_drop
	equip_sound = /datum/sound_effect/goggles_equip

/obj/item/clothing/glasses/thermal/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	thermal_overload()

/obj/item/clothing/glasses/thermal/xray
	name = "syndicate xray goggles"
	desc = "A pair of xray goggles manufactured by the Syndicate."
	vision_flags = SEE_TURFS|SEE_MOBS|SEE_OBJS
	tint = -INFINITY

/obj/item/clothing/glasses/thermal/syndi	//These are now a traitor item, concealed as mesons.	-Pete
	name = "chameleon thermals"
	desc = "A pair of thermal optic goggles with an onboard chameleon generator."
	flash_protect = FLASH_PROTECTION_SENSITIVE
	actions_types = list(/datum/action/item_action/chameleon/change/glasses)

/obj/item/clothing/glasses/thermal/monocle
	name = "thermoncle"
	desc = "Never before has seeing through walls felt so gentlepersonly."
	icon_state = "thermoncle"
	flags_1 = null //doesn't protect eyes because it's a monocle, duh

/obj/item/clothing/glasses/thermal/monocle/examine(mob/user) //Different examiners see a different description!
	if(user.gender == MALE)
		desc = replacetext(desc, "person", "man")
	else if(user.gender == FEMALE)
		desc = replacetext(desc, "person", "woman")
	. = ..()
	desc = initial(desc)

/obj/item/clothing/glasses/thermal/eyepatch
	name = "optical thermal eyepatch"
	desc = "An eyepatch with built-in thermal optics."
	icon_state = "eyepatch"
	inhand_icon_state = "eyepatch"

/obj/item/clothing/glasses/cold
	name = "cold goggles"
	desc = "A pair of goggles meant for low temperatures."
	icon_state = "cold"
	inhand_icon_state = "cold"
	pickup_sound = /datum/sound_effect/goggles_pickup
	drop_sound = /datum/sound_effect/goggles_drop
	equip_sound = /datum/sound_effect/goggles_equip

/obj/item/clothing/glasses/heat
	name = "heat goggles"
	desc = "A pair of goggles meant for high temperatures."
	icon_state = "heat"
	inhand_icon_state = "heat"
	pickup_sound = /datum/sound_effect/goggles_pickup
	drop_sound = /datum/sound_effect/goggles_drop
	equip_sound = /datum/sound_effect/goggles_equip

/obj/item/clothing/glasses/orange
	name = "orange glasses"
	desc = "A sweet pair of orange shades."
	icon_state = "orangeglasses"
	inhand_icon_state = "orangeglasses"
	glass_colour_type = /datum/client_colour/glass_colour/lightorange

/obj/item/clothing/glasses/red
	name = "red glasses"
	desc = "Hey, you're looking good, senpai!"
	icon_state = "redglasses"
	inhand_icon_state = "redglasses"
	glass_colour_type = /datum/client_colour/glass_colour/red

/obj/item/clothing/glasses/red/wizard
	name = "glasses of truesight"
	desc = "A pair of glasses that allow you to see those that would hide from you"
	vision_flags = SEE_MOBS
	// Going for an orange color here
	color_cutoffs = list(25, 8, 5)

/obj/item/clothing/glasses/godeye
	name = "eye of god"
	desc = "A strange eye, said to have been torn from an omniscient creature that used to roam the wastes."
	icon_state = "godeye"
	inhand_icon_state = "godeye"
	vision_flags = SEE_TURFS|SEE_MOBS|SEE_OBJS
	// Blue, light blue
	color_cutoffs = list(15, 30, 40)
	resistance_flags = LAVA_PROOF | FIRE_PROOF | ACID_PROOF
	custom_materials = null
	custom_price = 10000
	max_demand = 10
	clothing_traits = list(TRAIT_BOOZE_SLIDER, TRAIT_REAGENT_SCANNER, TRAIT_NEARSIGHTED_CORRECTED)	// why should the eye of a god have bad vision?
	//var/datum/action/scan/scan_ability

/obj/item/clothing/glasses/godeye/Initialize(mapload)
	. = ..()
	//scan_ability = new(src)

/obj/item/clothing/glasses/godeye/Destroy()
	//QDEL_NULL(scan_ability)
	return ..()

/obj/item/clothing/glasses/godeye/equipped(mob/living/user, slot)
	. = ..()
	if(ishuman(user) && slot == ITEM_SLOT_EYES)
		ADD_TRAIT(src, TRAIT_NODROP, EYE_OF_GOD_TRAIT)
		pain(user)
		//scan_ability.Grant(user)

/obj/item/clothing/glasses/godeye/dropped(mob/living/user)
	. = ..()
	// Behead someone, their "glasses" drop on the floor
	// and thus, the god eye should no longer be sticky
	REMOVE_TRAIT(src, TRAIT_NODROP, EYE_OF_GOD_TRAIT)
	//scan_ability.Remove(user)

/obj/item/clothing/glasses/godeye/proc/pain(mob/living/victim)
	to_chat(victim, ("<span class='userdanger'>You experience blinding pain, as [src] burrows into your skull.</span>"))
	victim.emote("scream")
	victim.flash_act()

/obj/item/clothing/glasses/godeye/attackby(obj/item/W as obj, mob/user as mob, list/modifiers)
	if(istype(W, src) && W != src && W.loc == user)
		if(W.icon_state == "godeye")
			W.icon_state = "doublegodeye"
			W.inhand_icon_state = "doublegodeye"
			W.desc = "A pair of strange eyes, said to have been torn from an omniscient creature that used to roam the wastes. There's no real reason to have two, but that isn't stopping you."
			if(iscarbon(user))
				var/mob/living/carbon/C = user
				C.update_worn_mask()
		else
			to_chat(user, span_notice("The eye winks at you and vanishes into the abyss, you feel really unlucky."))
		qdel(src)
	..()
/*
/datum/action/scan Given that the eye did nuffin previously I am leaving this bit of code in in case someone wants to change that
	name = "Scan"
	desc = "Scan an enemy, to get their location and stagger them, increasing their time between attacks."
	background_icon_state = "bg_clock"
	button_icon = 'icons/hud/actions/actions_items.dmi'
	button_icon_state = "scan"

	requires_target = TRUE
	cooldown_time = 45 SECONDS
	ranged_mousepointer = 'icons/effects/mouse_pointers/scan_target.dmi'

/datum/action/scan/is_available()
	return ..() && isliving(owner)

/datum/action/scan/on_activate(atom/scanned)
	start_cooldown(15 SECONDS)

	if(owner.stat != CONSCIOUS)
		return FALSE
	if(!isliving(scanned) || scanned == owner)
		owner.balloon_alert(owner, "invalid scanned!")
		return FALSE

	var/mob/living/living_owner = owner
	var/mob/living/living_scanned = scanned
	living_scanned.apply_status_effect(/datum/status_effect/stagger)
	var/datum/status_effect/agent_pinpointer/scan_pinpointer = living_owner.apply_status_effect(/datum/status_effect/agent_pinpointer/scan)
	living_scanned.Jitter(100 SECONDS)
	to_chat(living_scanned, span_warning("You've been staggered!"))
	living_scanned.add_filter("scan", 2, list("type" = "outline", "color" = COLOR_YELLOW, "size" = 1))
	addtimer(CALLBACK(living_scanned, TYPE_PROC_REF(/atom, remove_filter), "scan"), 30 SECONDS)

	owner.playsound_local(get_turf(owner), 'sound/magic/smoke.ogg', 50, TRUE)
	owner.balloon_alert(owner, "[living_scanned] scanned")
	addtimer(CALLBACK(src, TYPE_PROC_REF(/atom, balloon_alert), owner, "scan recharged"), cooldown_time)

	start_cooldown()
	return TRUE
*/
/obj/item/clothing/glasses/click_alt(mob/user)
	if(!glass_colour_type || !ishuman(user))
		return NONE
	var/mob/living/carbon/human/H = user
	if(src != H.glasses || !H.client?.prefs)
		return NONE
	var/current_color = H.client.prefs.read_player_preference(/datum/preference/toggle/glasses_color)
	H.client.prefs.update_preference(/datum/preference/toggle/glasses_color, !current_color)
	if(!current_color)
		to_chat(H, "You will now see glasses colors.")
	else
		to_chat(H, "You will no longer see glasses colors.")
	H.update_glasses_color(src, TRUE)
	return CLICK_ACTION_SUCCESS

/obj/item/clothing/glasses/proc/change_glass_color(mob/living/carbon/human/H, datum/client_colour/glass_colour/new_color_type)
	var/old_colour_type = glass_colour_type
	if(!new_color_type || ispath(new_color_type)) //the new glass colour type must be null or a path.
		glass_colour_type = new_color_type
		if(H && H.glasses == src)
			if(old_colour_type)
				H.remove_client_colour(old_colour_type)
			if(glass_colour_type)
				H.update_glasses_color(src, 1)


/mob/living/carbon/human/proc/update_glasses_color(obj/item/clothing/glasses/G, glasses_equipped)
	if(!client)
		return
	if((client.prefs?.read_player_preference(/datum/preference/toggle/glasses_color)) && glasses_equipped)
		add_client_colour(G.glass_colour_type)
	else
		remove_client_colour(G.glass_colour_type)
