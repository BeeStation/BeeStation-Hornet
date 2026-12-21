/// Slime Extracts ///

/obj/item/slime_extract
	name = "slime extract"
	desc = "Goo extracted from a slime. Legends claim these to have \"magical powers\"."
	icon = 'icons/mob/slimes.dmi'
	icon_state = "grey-core"
	force = 0
	w_class = WEIGHT_CLASS_TINY
	throwforce = 0
	throw_speed = 3
	throw_range = 6
	grind_results = list()
	custom_price = 25	// These need defines to separate common / rare / epic, but im nota xenobio person so I won't do it
	max_demand = 100
	///uses before it goes inert
	var/extract_uses = 1
	///deletion timer, for delayed reactions
	var/qdel_timer = null
	///Which type of crossbred
	var/crossbreed_modification
	///Reagents required for activation
	var/list/activate_reagents = list()
	var/recurring = FALSE
	var/color_slime	///the color of the extract and the slime it came from

/obj/item/slime_extract/examine(mob/user)
	. = ..()
	if(extract_uses > 1)
		. += "It has [extract_uses] uses remaining."

/obj/item/slime_extract/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/slimepotion/enhancer))
		return NONE
	if(extract_uses >= 5 || recurring)
		to_chat(user, span_warning("You cannot enhance this extract further!"))
		return ITEM_INTERACT_BLOCKING
	if(istype(tool, /obj/item/slimepotion/enhancer/max))
		to_chat(user, span_notice("You dump the maximizer on the slime extract. It can now be used a total of 5 times!"))
		extract_uses = 5
	else
		to_chat(user, span_notice("You apply the enhancer to the slime extract. It may now be reused one more time."))
		extract_uses++
	qdel(tool)
	return ITEM_INTERACT_SUCCESS

/obj/item/slime_extract/Initialize(mapload)
	. = ..()
	create_reagents(100, INJECTABLE | DRAWABLE)

/obj/item/slime_extract/on_grind()
	if(extract_uses)
		grind_results[/datum/reagent/toxin/slimejelly] = 20

/**
* Effect when activated by a Luminescent.
*
* This proc is called whenever a Luminescent consumes a slime extract. Each one is separated into major and minor effects depending on the extract. Cooldown is measured in deciseconds.
*
* * arg1 - The mob absorbing the slime extract.
* * arg2 - The valid species for the absorbtion. Should always be a Luminescent unless something very major has changed.
* * arg3 - Whether or not the activation is major or minor. Major activations have large, complex effects, minor are simple.
*/
/obj/item/slime_extract/proc/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	to_chat(user, span_warning("Nothing happened... This slime extract cannot be activated this way."))
	return FALSE

/**
* Core-crossing: Feeding adult slimes extracts to obtain a much more powerful, single extract.
*
* By using a valid core on a living adult slime, then feeding it nine more of the same type, you can mutate it into more useful items. Not every slime type has an implemented core cross.
*/
/obj/item/slime_extract/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	var/mob/living/basic/slime/target_slime = interacting_with
	if(!istype(target_slime))
		return NONE

	if(target_slime.stat != CONSCIOUS)
		to_chat(user, span_warning("The slime is dead!"))
		return ITEM_INTERACT_BLOCKING
	if(target_slime.life_stage != SLIME_LIFE_STAGE_ADULT)
		to_chat(user, span_warning("The slime must be an adult to cross its core!"))
		return ITEM_INTERACT_BLOCKING
	if(target_slime.crossbreed_modification && target_slime.crossbreed_modification != crossbreed_modification)
		to_chat(user, span_warning("The slime is already being crossed with a different extract!"))
		return ITEM_INTERACT_BLOCKING

	target_slime.crossbreed_modification ||= crossbreed_modification
	target_slime.applied_crossbreed_amount++

	qdel(src)
	to_chat(user, span_notice("You feed the slime [src], [target_slime.applied_crossbreed_amount == 1 ? "starting to mutate its core." : "further mutating its core."]"))
	playsound(target_slime, 'sound/effects/attackblob.ogg', 50, TRUE)

	if(target_slime.applied_crossbreed_amount >= SLIME_EXTRACT_CROSSING_REQUIRED)
		target_slime.spawn_corecross(user)
	return ITEM_INTERACT_SUCCESS

/obj/item/slime_extract/grey
	name = "grey slime extract"
	icon_state = "grey-core"
	crossbreed_modification = "reproductive"
	color_slime = SLIME_TYPE_GREY
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,/datum/reagent/water)

/obj/item/slime_extract/grey/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			var/obj/item/food/monkeycube/M = new(drop_location())
			user.put_in_active_hand(M)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			to_chat(user, span_notice("You spit out a monkey cube."))
			return 12 SECONDS
		if(SLIME_ACTIVATE_MAJOR)
			to_chat(user, span_notice("Your [name] starts pulsing..."))
			if(do_after(user, 4 SECONDS, target = user))
				var/mob/living/basic/slime/S = new(get_turf(user), /datum/slime_type/grey)
				playsound(user, 'sound/effects/splat.ogg', 50, 1)
				to_chat(user, span_notice("You spit out [S]."))
				return 35 SECONDS
			else
				return 5 SECONDS

/obj/item/slime_extract/gold
	name = "gold slime extract"
	icon_state = "gold-core"
	crossbreed_modification = "symbiont"
	color_slime = SLIME_TYPE_GOLD
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/gold/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			user.visible_message(span_warning("[user] starts shaking!"),span_notice("Your [name] starts pulsing gently..."))
			if(do_after(user, 4 SECONDS, target = user))
				var/mob/living/spawned_mob = create_random_mob(user.drop_location(), FRIENDLY_SPAWN)
				spawned_mob.faction |= FACTION_NEUTRAL
				playsound(user, 'sound/effects/splat.ogg', 50, 1)
				user.visible_message(span_warning("[user] spits out [spawned_mob]!"), span_notice("You spit out [spawned_mob]!"))
				return 30 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			user.visible_message(span_warning("[user] starts shaking violently!"),span_warning("Your [name] starts pulsing violently..."))
			if(do_after(user, 5 SECONDS, target = user))
				var/mob/living/spawned_mob = create_random_mob(user.drop_location(), HOSTILE_SPAWN)
				if(!user.combat_mode)
					spawned_mob.faction |= FACTION_NEUTRAL
				else
					spawned_mob.faction |= FACTION_SLIME
				playsound(user, 'sound/effects/splat.ogg', 50, 1)
				user.visible_message(span_warning("[user] spits out [spawned_mob]!"), span_warning("You spit out [spawned_mob]!"))
				return 60 SECONDS

/obj/item/slime_extract/silver
	name = "silver slime extract"
	icon_state = "silver-core"
	crossbreed_modification = "consuming"
	color_slime = SLIME_TYPE_SILVER
	activate_reagents = list(/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 100	//Price for uncomon
	max_demand = 25

/obj/item/slime_extract/silver/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			var/food_type = get_random_food()
			var/obj/O = new food_type(user.drop_location())
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 20 SECONDS
		if(SLIME_ACTIVATE_MAJOR)
			var/drink_type = get_random_drink()
			var/obj/O = new drink_type(user.drop_location())
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 20 SECONDS

/obj/item/slime_extract/metal
	name = "metal slime extract"
	icon_state = "metal-core"
	crossbreed_modification = "industrial"
	color_slime = SLIME_TYPE_METAL
	activate_reagents = list(/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 60 // Price for common slime
	max_demand = 50

/obj/item/slime_extract/metal/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			var/obj/item/stack/sheet/glass/O = new(user.drop_location(), 5)
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 15 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			var/obj/item/stack/sheet/iron/O = new(user.drop_location(), 5)
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 20 SECONDS

/obj/item/slime_extract/purple
	name = "purple slime extract"
	icon_state = "purple-core"
	crossbreed_modification = "regenerative"
	color_slime = SLIME_TYPE_PURPLE
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma)
	custom_price = 60
	max_demand = 50

/obj/item/slime_extract/purple/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			user.adjust_nutrition(50)
			user.adjust_blood_volume(50)
			to_chat(user, span_notice("You activate [src], and your body is refilled with fresh slime jelly!"))
			return 15 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			to_chat(user, span_notice("You activate [src], and it releases regenerative chemicals!"))
			user.reagents.add_reagent(/datum/reagent/medicine/regen_jelly,10)
			return 60 SECONDS

/obj/item/slime_extract/darkpurple
	name = "dark purple slime extract"
	icon_state = "dark-purple-core"
	crossbreed_modification = "self-sustaining"
	color_slime = SLIME_TYPE_DARK_PURPLE
	activate_reagents = list(/datum/reagent/toxin/plasma)
	custom_price = 100
	max_demand = 25

/obj/item/slime_extract/darkpurple/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			var/obj/item/stack/sheet/mineral/plasma/O = new(user.drop_location(), 1)
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 15 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			var/turf/open/T = get_turf(user)
			if(istype(T))
				T.atmos_spawn_air("[GAS_PLASMA]=20")
			to_chat(user, span_warning("You activate [src], and a cloud of plasma bursts out of your skin!"))
			return 90 SECONDS

/obj/item/slime_extract/orange
	name = "orange slime extract"
	icon_state = "orange-core"
	crossbreed_modification = "burning"
	color_slime = SLIME_TYPE_ORANGE
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 60
	max_demand = 50

/obj/item/slime_extract/orange/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			to_chat(user, span_notice("You activate [src]. You start feeling hot!"))
			user.reagents.add_reagent(/datum/reagent/consumable/capsaicin,10)
			return 15 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			user.reagents.add_reagent(/datum/reagent/phosphorus,5)//
			user.reagents.add_reagent(/datum/reagent/potassium,5) // = smoke, along with any reagents inside mr. slime
			user.reagents.add_reagent(/datum/reagent/consumable/sugar,5)     //
			to_chat(user, span_warning("You activate [src], and a cloud of smoke bursts out of your skin!"))
			return 45 SECONDS

/obj/item/slime_extract/yellow
	name = "yellow slime extract"
	icon_state = "yellow-core"
	crossbreed_modification = "charged"
	color_slime = SLIME_TYPE_YELLOW
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 100
	max_demand = 25

/obj/item/slime_extract/yellow/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			if(istype(species,/datum/species/oozeling/luminescent))
				var/datum/species/oozeling/luminescent/lum_species = species
				if(lum_species.glow_intensity != LUMINESCENT_DEFAULT_GLOW)
					to_chat(user, span_warning("Your glow is already enhanced!"))
					return
				lum_species.update_glow(user, 5)
				addtimer(CALLBACK(lum_species, TYPE_PROC_REF(/datum/species/oozeling/luminescent, update_glow), user, LUMINESCENT_DEFAULT_GLOW), 600)
				to_chat(user, span_notice("You start glowing brighter."))
				return 60 SECONDS
			else
				var/obj/effect/dummy/lighting_obj/moblight/glow = new(user) //copied from glowy mutation, copied from luminescents
				glow.set_light(2.5, 2.5, user.dna.features[FEATURE_MUTANT_COLOR]) //Weaker than regular luminescents
				QDEL_IN(glow, 600)
				return 60 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			user.visible_message(span_warning("[user]'s skin starts flashing intermittently..."), span_warning("Your skin starts flashing intermittently..."))
			if(do_after(user, 25, target = user))
				empulse(user, 1, 2, magic=TRUE)
				user.visible_message(span_warning("[user]'s skin flashes!"), span_warning("Your skin flashes as you emit an electromagnetic pulse!"))
				return 60 SECONDS

/obj/item/slime_extract/red
	name = "red slime extract"
	icon_state = "red-core"
	crossbreed_modification = "sanguine"
	color_slime = SLIME_TYPE_RED
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/red/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			to_chat(user, span_notice("You activate [src]. You start feeling fast!"))
			user.reagents.add_reagent(/datum/reagent/medicine/ephedrine,5)
			return 45 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			user.visible_message(span_warning("[user]'s skin flashes red for a moment..."), span_warning("Your skin flashes red as you emit rage-inducing pheromones..."))
			for(var/mob/living/basic/slime/slime in viewers(get_turf(user)))
				slime.ai_controller?.set_blackboard_key(BB_SLIME_RABID, TRUE)
				slime.visible_message(span_danger("The [slime] is driven into a frenzy!"))
			return 60 SECONDS

/obj/item/slime_extract/blue
	name = "blue slime extract"
	icon_state = "blue-core"
	crossbreed_modification = "stabilized"
	color_slime = SLIME_TYPE_BLUE
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 60
	max_demand = 50

/obj/item/slime_extract/blue/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			to_chat(user, span_notice("You activate [src]. Your genome feels more stable!"))
			user.adjustCloneLoss(-15)
			user.reagents.add_reagent(/datum/reagent/medicine/mutadone, 10)
			user.reagents.add_reagent(/datum/reagent/medicine/potass_iodide, 10)
			return 25 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			var/location = get_turf(user)
			var/datum/effect_system/foam_spread/s = new()
			s.set_up(20, location, user.reagents)
			s.start()
			user.reagents.clear_reagents()
			user.visible_message(span_danger("Foam spews out from [user]'s skin!"), span_warning("You activate [src], and foam bursts out of your skin!"))
			return 60 SECONDS

/obj/item/slime_extract/darkblue
	name = "dark blue slime extract"
	icon_state = "dark-blue-core"
	crossbreed_modification = "chilling"
	color_slime = SLIME_TYPE_DARK_BLUE
	activate_reagents = list(/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 100
	max_demand = 25

/obj/item/slime_extract/darkblue/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			to_chat(user, span_notice("You activate [src]. You start feeling colder!"))
			user.extinguish_mob()
			user.adjust_fire_stacks(-20)
			user.reagents.add_reagent(/datum/reagent/consumable/frostoil,4)
			user.reagents.add_reagent(/datum/reagent/medicine/cryoxadone,5)
			return 10 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			var/turf/open/T = get_turf(user)
			if(istype(T))
				T.atmos_spawn_air("[GAS_N2]=40;TEMP=2.7")
			to_chat(user, span_warning("You activate [src], and icy air bursts out of your skin!"))
			return 90 SECONDS

/obj/item/slime_extract/pink
	name = "pink slime extract"
	icon_state = "pink-core"
	crossbreed_modification = "gentle"
	color_slime = SLIME_TYPE_PINK
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/pink/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			if(user.gender != MALE && user.gender != FEMALE)
				to_chat(user, span_warning("You can't swap your gender!"))
				return 5 SECONDS

			if(user.gender == MALE)
				user.gender = FEMALE
				user.visible_message(span_boldnotice("[user] suddenly looks more feminine!"), span_boldwarning("You suddenly feel more feminine!"))
			else
				user.gender = MALE
				user.visible_message(span_boldnotice("[user] suddenly looks more masculine!"), span_boldwarning("You suddenly feel more masculine!"))
			return 10 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			user.visible_message(span_warning("[user]'s skin starts flashing hypnotically..."), span_notice("Your skin starts forming odd patterns, pacifying creatures around you."))
			for(var/mob/living/carbon/C in oviewers(user))
				C.reagents.add_reagent(/datum/reagent/pax,2)
			return 60 SECONDS

/obj/item/slime_extract/green
	name = "green slime extract"
	icon_state = "green-core"
	crossbreed_modification = "mutative"
	color_slime = SLIME_TYPE_GREEN
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,/datum/reagent/uranium/radium)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/green/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			to_chat(user, span_warning("You feel yourself reverting to human form..."))
			if(do_after(user, 120, target = user))
				to_chat(user, span_warning("You feel human again!"))
				user.set_species(/datum/species/human)
				return 60 SECONDS //This is only for gentle extracts
			to_chat(user, span_notice("You stop the transformation."))

		if(SLIME_ACTIVATE_MAJOR)
			to_chat(user, span_warning("You feel yourself radically changing your slime type..."))
			if(do_after(user, 120, target = user))
				to_chat(user, span_warning("You feel different!"))
				user.set_species(pick(/datum/species/oozeling/slime, /datum/species/oozeling/stargazer))
				return 60 SECONDS
			to_chat(user, span_notice("You stop the transformation."))

/obj/item/slime_extract/lightpink
	name = "light pink slime extract"
	icon_state = "light-pink-core"
	crossbreed_modification = "loyal"
	color_slime = SLIME_TYPE_LIGHT_PINK
	activate_reagents = list(/datum/reagent/toxin/plasma)
	custom_price = 220	//price for epic
	max_demand = 15

/obj/item/slime_extract/lightpink/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			var/obj/item/slimepotion/renaming/O = new(user.drop_location(), 1)
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 15 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			var/obj/item/slimepotion/sentience/O = new(user.drop_location(), 1)
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 45 SECONDS

/obj/item/slime_extract/black
	name = "black slime extract"
	icon_state = "black-core"
	crossbreed_modification = "transformative"
	color_slime = SLIME_TYPE_BLACK
	activate_reagents = list(/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/black/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			to_chat(user, span_userdanger("You feel something <i>wrong</i> inside you..."))
			user.ForceContractDisease(new /datum/disease/transformation/slime(), FALSE, TRUE)
			return 10 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			to_chat(user, span_warning("You feel your own light turning dark..."))
			if(do_after(user, 120, target = user))
				to_chat(user, span_warning("You feel a longing for darkness."))
				user.set_species(pick(/datum/species/shadow))
				return 60 SECONDS
			to_chat(user, span_notice("You stop feeding [src]."))

/obj/item/slime_extract/oil
	name = "oil slime extract"
	icon_state = "oil-core"
	crossbreed_modification = "detonating"
	color_slime = SLIME_TYPE_OIL
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/oil/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			to_chat(user, span_warning("You vomit slippery oil."))
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			new /obj/effect/decal/cleanable/blood/oil/slippery(get_turf(user))
			return 45 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			user.visible_message(span_warning("[user]'s skin starts pulsing and glowing ominously..."), span_userdanger("You feel unstable..."))
			if(do_after(user, 6 SECONDS, target = user))
				to_chat(user, span_userdanger("You explode!"))
				explosion(get_turf(user), 1 ,3, 6)
				user.investigate_log("has been gibbed by an oil slime extract explosion.", INVESTIGATE_DEATHS)
				user.gib()
				return 60 SECONDS
			to_chat(user, span_notice("You stop feeding [src], and the feeling passes."))

/obj/item/slime_extract/adamantine
	name = "adamantine slime extract"
	icon_state = "adamantine-core"
	crossbreed_modification = "crystalline"
	color_slime = SLIME_TYPE_ADAMANTINE
	activate_reagents = list(/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/adamantine/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			if(HAS_TRAIT(user, TRAIT_ADAMANTINE_EXTRACT_ARMOR))
				to_chat(user, span_warning("Your skin is already hardened!"))
				return
			ADD_TRAIT(user, TRAIT_ADAMANTINE_EXTRACT_ARMOR, ADAMANTINE_EXTRACT_TRAIT)
			to_chat(user, span_notice("You feel your skin harden and become more resistant."))
			user.physiology.damage_resistance += 25
			addtimer(CALLBACK(src, PROC_REF(reset_armor), user), 120 SECONDS)
			return 45 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			to_chat(user, span_warning("You feel your body rapidly crystallizing..."))
			if(do_after(user, 12 SECONDS, target = user))
				to_chat(user, span_warning("You feel solid."))
				user.set_species(pick(/datum/species/golem/adamantine))
				return 60 SECONDS
			to_chat(user, span_notice("You stop feeding [src], and your body returns to its slimelike state."))

/obj/item/slime_extract/adamantine/proc/reset_armor(mob/living/carbon/human/user)
	REMOVE_TRAIT(user, TRAIT_ADAMANTINE_EXTRACT_ARMOR, ADAMANTINE_EXTRACT_TRAIT)
	user.physiology.damage_resistance -= 25

/obj/item/slime_extract/bluespace
	name = "bluespace slime extract"
	icon_state = "bluespace-core"
	crossbreed_modification = "warping"
	color_slime = SLIME_TYPE_BLUESPACE
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15
	var/teleport_ready = FALSE
	var/teleport_x = 0
	var/teleport_y = 0
	var/teleport_z = 0

/obj/item/slime_extract/bluespace/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			to_chat(user, span_notice("You feel your body vibrating..."))
			if(!do_after(user, 2.5 SECONDS, target = user))
				to_chat(user, span_warning("You need to hold still to teleport!"))
				return
			to_chat(user, span_warning("You teleport!"))
			do_teleport(user, get_turf(user), 6, asoundin = 'sound/weapons/emitter2.ogg', channel = TELEPORT_CHANNEL_BLUESPACE)
			return 100

		if(SLIME_ACTIVATE_MAJOR)
			if(!teleport_ready)
				to_chat(user, span_notice("You feel yourself anchoring to this point..."))
				if(!do_after(user, 2.5 SECONDS, target = user))
					to_chat(user, span_notice("You need to hold still to finish anchoring yourself!"))
					return
				var/turf/T = get_turf(user)
				teleport_x = T.x
				teleport_y = T.y
				teleport_z = T.z
				teleport_ready = TRUE
				to_chat(user, span_notice("You anchor yourself to this point!"))
			else
				to_chat(user, span_notice("You feel yourself being pulled back to your anchor point..."))
				if(!do_after(user, 2.5 SECONDS, target = user))
					to_chat(user, span_warning("Your teleport was interrupted!"))
					return
				teleport_ready = FALSE
				if(!(teleport_x && teleport_y && teleport_z))
					to_chat(user, span_warning("Somehow you managed to trigger this without setting an anchor point. Good job."))
					CRASH("Bluespace extract teleport was somehow triggered without x,y,z coordinates!")
				var/turf/T = locate(teleport_x, teleport_y, teleport_z)
				to_chat(user, span_notice("You snap back to your anchor point!"))
				do_teleport(user, T,  asoundin = 'sound/weapons/emitter2.ogg', channel = TELEPORT_CHANNEL_BLUESPACE)
				return 45 SECONDS


/obj/item/slime_extract/pyrite
	name = "pyrite slime extract"
	icon_state = "pyrite-core"
	crossbreed_modification = "prismatic"
	color_slime = SLIME_TYPE_PYRITE
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/pyrite/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			var/chosen = pick(list(
				/obj/item/toy/crayon/red,
				/obj/item/toy/crayon/orange,
				/obj/item/toy/crayon/yellow,
				/obj/item/toy/crayon/green,
				/obj/item/toy/crayon/blue,
				/obj/item/toy/crayon/purple,
				/obj/item/toy/crayon/black,
				/obj/item/toy/crayon/white,
				/obj/item/toy/crayon/mime,
				/obj/item/toy/crayon/rainbow,
			))
			var/obj/item/O = new chosen(user.drop_location())
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 15 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			var/chosen = pick(list(
				/obj/item/toy/crayon/spraycan,
				/obj/item/toy/crayon/spraycan/hellcan,
				/obj/item/toy/crayon/spraycan/lubecan,
				/obj/item/toy/crayon/spraycan/mimecan,
			))
			var/obj/item/O = new chosen(user.drop_location())
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 25 SECONDS

/obj/item/slime_extract/cerulean
	name = "cerulean slime extract"
	icon_state = "cerulean-core"
	crossbreed_modification = "recurring"
	color_slime = SLIME_TYPE_CERULEAN
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/cerulean/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			user.reagents.add_reagent(/datum/reagent/medicine/salbutamol,15)
			to_chat(user, span_notice("You feel like you don't need to breathe!"))
			return 15 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			var/turf/open/T = get_turf(user)
			if(istype(T))
				T.atmos_spawn_air("[GAS_O2]=11;[GAS_N2]=41;[TURF_TEMPERATURE(T20C)]")
				to_chat(user, span_warning("You activate [src], and fresh air bursts out of your skin!"))
				return 60 SECONDS

/obj/item/slime_extract/sepia
	name = "sepia slime extract"
	icon_state = "sepia-core"
	crossbreed_modification = "lengthened"
	color_slime = SLIME_TYPE_SEPIA
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,/datum/reagent/water)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/sepia/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			var/obj/item/camera/O = new(user.drop_location(), 1)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 15 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			to_chat(user, span_warning("You feel time slow down..."))
			if(do_after(user, 3 SECONDS, target = user))
				new /obj/effect/timestop(get_turf(user), 2, 50, list(user))
				return 90 SECONDS

/obj/item/slime_extract/rainbow
	name = "rainbow slime extract"
	icon_state = "rainbow-core"
	crossbreed_modification = "hyperchromatic"
	color_slime = SLIME_TYPE_RAINBOW
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma,"lesser plasma",/datum/reagent/toxin/slimejelly,"holy water and uranium") //Curse this snowflake reagent list.
	custom_price = 500
	max_demand = 5

/obj/item/slime_extract/rainbow/activate(mob/living/carbon/human/user, datum/species/species, activation_type)
	switch(activation_type)
		if(SLIME_ACTIVATE_MINOR)
			user.dna.features[FEATURE_MUTANT_COLOR] = pick(COLOR_WHITE, "#7F7F7F", "#7FFF7F", "#7F7FFF", "#FF7F7F", "#7FFFFF", "#FF7FFF", "#FFFF7F")
			user.updateappearance(mutcolor_update = TRUE)
			if(istype(species,/datum/species/oozeling/luminescent))
				var/datum/species/oozeling/luminescent/lum_species = species
				lum_species.update_glow(user)
			to_chat(user, span_notice("You feel different..."))
			return 10 SECONDS

		if(SLIME_ACTIVATE_MAJOR)
			var/chosen = pick(list(
				/obj/item/slime_extract/grey,
				/obj/item/slime_extract/gold,
				/obj/item/slime_extract/silver,
				/obj/item/slime_extract/metal,
				/obj/item/slime_extract/purple,
				/obj/item/slime_extract/darkpurple,
				/obj/item/slime_extract/orange,
				/obj/item/slime_extract/yellow,
				/obj/item/slime_extract/red,
				/obj/item/slime_extract/blue,
				/obj/item/slime_extract/darkblue,
				/obj/item/slime_extract/pink,
				/obj/item/slime_extract/green,
				/obj/item/slime_extract/lightpink,
				/obj/item/slime_extract/black,
				/obj/item/slime_extract/oil,
				/obj/item/slime_extract/adamantine,
				/obj/item/slime_extract/bluespace,
				/obj/item/slime_extract/pyrite,
				/obj/item/slime_extract/cerulean,
				/obj/item/slime_extract/sepia,
			))
			var/obj/item/O = new chosen(user.drop_location())
			user.put_in_active_hand(O)
			playsound(user, 'sound/effects/splat.ogg', 50, 1)
			user.visible_message(span_warning("[user] spits out [O]!"), span_notice("You spit out [O]!"))
			return 15 SECONDS

//special mutation slimes

/obj/item/slime_extract/darkgreen
	name = "dark green slime extract"
	icon_state = "dark-green-core"
	crossbreed_modification = "verdant"
	color_slime = SLIME_TYPE_DARK_GREEN
	activate_reagents = list(/datum/reagent/water,/datum/reagent/medicine/earthsblood)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/cobalt
	name = "cobalt slime extract"
	icon_state = "cobalt-core"
	crossbreed_modification = "hypercompressed"
	color_slime = SLIME_TYPE_COBALT
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/darkgrey
	name = "dark grey slime extract"
	icon_state = "dark-grey-core"
	crossbreed_modification = "multitudinous"
	color_slime = SLIME_TYPE_DARK_GREY
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/toxin/plasma)
	custom_price = 220
	max_demand = 15

/obj/item/slime_extract/crimson
	name = "crimson slime extract"
	icon_state = "crimson-core"
	crossbreed_modification = "furious"
	color_slime = SLIME_TYPE_CRIMSON
	activate_reagents = list(/datum/reagent/blood,/datum/reagent/blackpowder)
	custom_price = 220
	max_demand = 15

////Slime-derived potions///

/obj/item/slimepotion
	name = "slime potion"
	desc = "A hard yet gelatinous capsule excreted by a slime, containing mysterious substances."
	w_class = WEIGHT_CLASS_TINY
	item_flags = ISWEAPON

/obj/item/slimepotion/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(is_reagent_container(interacting_with))
		to_chat(user, span_warning("You cannot transfer [src] to [interacting_with]! It appears the potion must be given directly to a slime or other object to absorb.") )
		return ITEM_INTERACT_BLOCKING
	return NONE

/obj/item/slimepotion/slime/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(isslime(interacting_with))
		return interact_with_slime(interacting_with, user, modifiers)
	if(isliving(interacting_with))
		to_chat(user, span_warning("It appears [src] must be given directly to a slime to absorb."))
	return NONE

/obj/item/slimepotion/slime/proc/interact_with_slime(mob/living/basic/slime/interacting_slime, mob/living/user, list/modifiers)
	return

/obj/item/slimepotion/slime/docility
	name = "docility potion"
	desc = "A potent chemical mix that nullifies a slime's hunger, causing it to become docile and tame."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potsilver"

/obj/item/slimepotion/slime/docility/interact_with_slime(mob/living/basic/slime/interacting_slime, mob/living/user, list/modifiers)
	if(interacting_slime.stat != CONSCIOUS)
		to_chat(user, span_warning("The slime is dead!"))
		return ITEM_INTERACT_BLOCKING
	if(interacting_slime.ai_controller?.blackboard[BB_SLIME_RABID]) //Stops being rabid, but doesn't become truly docile.
		to_chat(interacting_slime, span_warning("You absorb the potion, and your rabid hunger finally settles to a normal desire to feed."))
		to_chat(user, span_notice("You feed the slime the potion, calming its rabid rage."))
		interacting_slime.set_default_behaviour()
		qdel(src)
		return ITEM_INTERACT_SUCCESS
	interacting_slime.set_pacified_behaviour()
	to_chat(interacting_slime, span_warning("You absorb the potion and feel your intense desire to feed melt away."))
	to_chat(user, span_notice("You feed the slime the potion, removing its hunger and calming it."))
	var/newname = sanitize_name(stripped_input(user, "Would you like to give the slime a name?", "Name your new pet", "pet slime", MAX_NAME_LEN))
	newname ||= "pet slime"
	interacting_slime.name = newname
	interacting_slime.real_name = newname
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/slimepotion/sentience
	name = "intelligence potion"
	desc = "A miraculous chemical mix that grants human like intelligence to living beings."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potpink"
	/// Are we being offered to a mob, and therefore is a ghost poll currently in progress for the sentient mob?
	var/being_used = FALSE
	var/sentience_type = SENTIENCE_ORGANIC

/obj/item/slimepotion/sentience/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(!isliving(interacting_with))
		return NONE
	var/mob/living/dumb_mob = interacting_with
	if(being_used)
		return ITEM_INTERACT_BLOCKING
	if(dumb_mob.ckey) //only works on animals that aren't player controlled
		balloon_alert(user, "already sentient!")
		return ITEM_INTERACT_BLOCKING
	if(dumb_mob.stat != CONSCIOUS)
		balloon_alert(user, "it's dead!")
		return ITEM_INTERACT_BLOCKING
	if(!dumb_mob.compare_sentience_type(sentience_type)) // Will also return false if not a basic or simple mob, which are the only two we want anyway
		balloon_alert(user, "invalid creature!")
		return ITEM_INTERACT_BLOCKING

	balloon_alert(user, "offering...")
	being_used = TRUE
	var/datum/poll_config/config = new(
		question = "[span_danger(user.name)] is offering [span_notice(dumb_mob.name)] an intelligence potion!",
		check_jobban = ROLE_SENTIENCE,
		poll_time = 10 SECONDS,
		ignore_category = POLL_IGNORE_SENTIENCE_POTION,
		alert_pic = dumb_mob,
		role_name_text = "intelligence potion",
		chat_text_border_icon = src,
		amount_to_pick = 1,
	)
	var/mob/chosen_one = SSpolling.poll_ghosts_for_target(config, dumb_mob)
	on_poll_concluded(user, dumb_mob, chosen_one)
	return ITEM_INTERACT_SUCCESS

/// Assign the chosen ghost to the mob
/obj/item/slimepotion/sentience/proc/on_poll_concluded(mob/user, mob/living/dumb_mob, mob/dead/observer/ghost)
	if(isnull(ghost))
		balloon_alert(user, "try again later!")
		being_used = FALSE
		return

	dumb_mob.key = ghost.key
	dumb_mob.mind.enslave_mind_to_creator(user)
	SEND_SIGNAL(dumb_mob, COMSIG_SIMPLEMOB_SENTIENCEPOTION, user)

	if(isanimal(dumb_mob))
		var/mob/living/simple_animal/smart_animal = dumb_mob
		smart_animal.sentience_act()

	to_chat(dumb_mob, span_warning("All at once it makes sense: you know what you are and who you are! Self awareness is yours!"))
	to_chat(dumb_mob, span_userdanger("You are grateful to be self aware and owe [user.real_name] a great debt. Serve [user.real_name], and assist [user.p_them()] in completing [user.p_their()] goals at any cost."))
	if(dumb_mob.flags_1 & HOLOGRAM_1) //Check to see if it's a holodeck creature
		to_chat(dumb_mob, span_userdanger("You also become depressingly aware that you are not a real creature, but instead a holoform. Your existence is limited to the parameters of the holodeck."))

	dumb_mob.copy_languages(user)
	balloon_alert(user, "success")
	after_success(user, dumb_mob)
	qdel(src)

/obj/item/slimepotion/sentience/proc/after_success(mob/living/user, mob/living/smart_mob)
	smart_mob.faction = user.faction.Copy()

/obj/item/slimepotion/sentience/nuclear
	name = "syndicate intelligence potion"
	desc = "A miraculous chemical mix that grants human like intelligence to living beings. It has been modified with Syndicate technology to also grant an internal radio implant to the target and authenticate with identification systems."

/obj/item/slimepotion/sentience/nuclear/after_success(mob/living/user, mob/living/smart_mob)
	..()
	var/obj/item/implant/radio/syndicate/imp = new(src)
	imp.implant(smart_mob, user)
	smart_mob.AddComponent(/datum/component/simple_access, list(ACCESS_SYNDICATE, ACCESS_MAINT_TUNNELS))

/obj/item/slimepotion/transference
	name = "consciousness transference potion"
	desc = "A strange slime-based chemical that, when used, allows the user to transfer their consciousness to a lesser being."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potorange"
	var/prompted = 0
	var/animal_type = SENTIENCE_ORGANIC

/obj/item/slimepotion/transference/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(!isliving(interacting_with))
		return NONE
	var/mob/living/switchy_mob = interacting_with
	if(prompted)
		return ITEM_INTERACT_BLOCKING
	if(switchy_mob.ckey) //much like sentience, these will not work on something that is already player controlled
		balloon_alert(user, "already sentient!")
		return ITEM_INTERACT_BLOCKING
	if(switchy_mob.stat != CONSCIOUS)
		balloon_alert(user, "it's dead!")
		return ITEM_INTERACT_BLOCKING
	if(!switchy_mob.compare_sentience_type(animal_type))
		balloon_alert(user, "invalid creature!")
		return ITEM_INTERACT_BLOCKING

	var/job_banned = is_banned_from(user.ckey, ROLE_MIND_TRANSFER)
	if(QDELETED(src) || QDELETED(switchy_mob) || QDELETED(user))
		return ITEM_INTERACT_BLOCKING

	if(job_banned)
		balloon_alert(user, "you're banned!")
		return ITEM_INTERACT_BLOCKING

	prompted = TRUE
	if(tgui_alert(usr,"This will permanently transfer your consciousness to [switchy_mob]. Are you sure you want to do this?",,list("Yes","No"))=="No")
		prompted = FALSE
		return ITEM_INTERACT_BLOCKING

	to_chat(user, span_notice("You drink the potion then place your hands on [switchy_mob]..."))

	user.mind.transfer_to(switchy_mob)
	SEND_SIGNAL(switchy_mob, COMSIG_SIMPLEMOB_TRANSFERPOTION, user)
	switchy_mob.faction = user.faction.Copy()
	user.death()
	to_chat(switchy_mob, span_notice("In a quick flash, you feel your consciousness flow into [switchy_mob]!"))
	to_chat(switchy_mob, span_warning("You are now [switchy_mob]. Your allegiances, alliances, and role is still the same as it was prior to consciousness transfer!"))
	switchy_mob.name = "[user.real_name]"
	qdel(src)
	if(isanimal(switchy_mob))
		var/mob/living/simple_animal/switchy_animal = switchy_mob
		switchy_animal.sentience_act()
	return ITEM_INTERACT_SUCCESS

/obj/item/slimepotion/slime/steroid
	name = "slime steroid"
	desc = "A potent chemical mix that will cause a baby slime to generate more extract."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potred"

/obj/item/slimepotion/slime/steroid/interact_with_slime(mob/living/basic/slime/interacting_slime, mob/living/user, list/modifiers)
	if(interacting_slime.life_stage == SLIME_LIFE_STAGE_ADULT) //Can't steroidify adults
		to_chat(user, span_warning("Only baby slimes can use the steroid!"))
		return ITEM_INTERACT_BLOCKING
	if(interacting_slime.stat != CONSCIOUS)
		to_chat(user, span_warning("The slime is dead!"))
		return ITEM_INTERACT_BLOCKING
	if(interacting_slime.cores >= 5)
		to_chat(user, span_warning("The slime already has the maximum amount of extract!"))
		return ITEM_INTERACT_BLOCKING

	to_chat(user, span_notice("You feed the slime the steroid. It will now produce one more extract."))
	interacting_slime.cores++
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/slimepotion/enhancer
	name = "extract enhancer"
	desc = "A potent chemical mix that will give a slime extract an additional use."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potpurple"

/obj/item/slimepotion/slime/stabilizer
	name = "slime stabilizer"
	desc = "A potent chemical mix that will reduce the chance of a slime mutating."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potcyan"

/obj/item/slimepotion/slime/stabilizer/interact_with_slime(mob/living/basic/slime/interacting_slime, mob/living/user, list/modifiers)
	if(interacting_slime.stat != CONSCIOUS)
		to_chat(user, span_warning("The slime is dead!"))
		return ITEM_INTERACT_BLOCKING
	if(interacting_slime.mutation_chance == 0)
		to_chat(user, span_warning("The slime already has no chance of mutating!"))
		return ITEM_INTERACT_BLOCKING

	to_chat(user, span_notice("You feed the slime the stabilizer. It is now less likely to mutate."))
	interacting_slime.mutation_chance = clamp(interacting_slime.mutation_chance - 15, 0, 100)
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/slimepotion/slime/mutator
	name = "slime mutator"
	desc = "A potent chemical mix that will increase the chance of a slime mutating."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potgreen"

/obj/item/slimepotion/slime/mutator/interact_with_slime(mob/living/basic/slime/interacting_slime, mob/living/user, list/modifiers)
	if(interacting_slime.stat != CONSCIOUS)
		to_chat(user, span_warning("The slime is dead!"))
		return ITEM_INTERACT_BLOCKING
	if(interacting_slime.mutator_used)
		to_chat(user, span_warning("This slime has already consumed a mutator, any more would be far too unstable!"))
		return ITEM_INTERACT_BLOCKING
	if(interacting_slime.mutation_chance == 100)
		to_chat(user, span_warning("The slime is already guaranteed to mutate!"))
		return ITEM_INTERACT_BLOCKING

	to_chat(user, span_notice("You feed the slime the mutator. It is now more likely to mutate."))
	interacting_slime.mutation_chance = clamp(interacting_slime.mutation_chance+12,0,100)
	interacting_slime.mutator_used = TRUE
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/slimepotion/speed
	name = "slime speed potion"
	desc = "A potent chemical mix that will remove the slowdown from any item."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potyellow"

/obj/item/slimepotion/speed/interact_with_atom(obj/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(!isobj(interacting_with))
		to_chat(user, span_warning("The potion can only be used on objects!"))
		return NONE

	if(HAS_TRAIT(interacting_with, TRAIT_SPEED_POTIONED))
		to_chat(user, span_warning("[interacting_with] can't be made any faster!"))
		return ITEM_INTERACT_BLOCKING

	if(isitem(interacting_with))
		var/obj/item/apply_to = interacting_with
		if(apply_to.slowdown <= 0 || (apply_to.item_flags & IMMUTABLE_SLOW) || HAS_TRAIT(apply_to, TRAIT_NO_SPEED_POTION))
			to_chat(user, span_warning("[apply_to] can't be made any faster!"))
			return ITEM_INTERACT_BLOCKING

	if(SEND_SIGNAL(interacting_with, COMSIG_SPEED_POTION_APPLIED, src, user) & SPEED_POTION_STOP)
		return ITEM_INTERACT_SUCCESS

	if(isitem(interacting_with))
		var/obj/item/apply_to = interacting_with
		apply_to.slowdown = 0

	to_chat(user, span_notice("You slather the red gunk over the [interacting_with], making it faster."))
	interacting_with.remove_atom_colour(WASHABLE_COLOUR_PRIORITY)
	interacting_with.add_atom_colour(COLOR_RED, FIXED_COLOUR_PRIORITY)
	interacting_with.drag_slowdown = 0
	ADD_TRAIT(interacting_with, TRAIT_SPEED_POTIONED, SLIME_POTION_TRAIT)
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/slimepotion/fireproof
	name = "slime chill potion"
	desc = "A potent chemical mix that will fireproof any article of clothing. Has three uses."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potblue"
	resistance_flags = FIRE_PROOF
	var/uses = 3

/obj/item/slimepotion/fireproof/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(uses <= 0)
		qdel(src)
		return ITEM_INTERACT_BLOCKING
	var/obj/item/clothing/clothing = interacting_with
	if(!istype(clothing))
		to_chat(user, span_warning("The potion can only be used on clothing!"))
		return NONE
	if(clothing.max_heat_protection_temperature >= FIRE_IMMUNITY_MAX_TEMP_PROTECT)
		to_chat(user, span_warning("The [clothing] is already fireproof!"))
		return ITEM_INTERACT_BLOCKING
	to_chat(user, span_notice("You slather the blue gunk over the [clothing], fireproofing it."))
	clothing.name = "fireproofed [clothing.name]"
	clothing.remove_atom_colour(WASHABLE_COLOUR_PRIORITY)
	clothing.add_atom_colour(COLOR_NAVY, FIXED_COLOUR_PRIORITY)
	clothing.max_heat_protection_temperature = FIRE_IMMUNITY_MAX_TEMP_PROTECT
	clothing.heat_protection = clothing.body_parts_covered
	clothing.resistance_flags |= FIRE_PROOF
	uses--
	if(uses <= 0)
		qdel(src)
	return ITEM_INTERACT_BLOCKING

/obj/item/slimepotion/genderchange
	name = "gender change potion"
	desc = "An interesting chemical mix that changes the biological gender of what its applied to. Cannot be used on things that lack gender entirely."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potlightpink"

/obj/item/slimepotion/genderchange/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(!isliving(interacting_with))
		return NONE
	var/mob/living/living_mob = interacting_with
	if(living_mob.stat == DEAD)
		to_chat(user, span_warning("The potion can only be used on living things!"))
		return ITEM_INTERACT_BLOCKING

	if(living_mob.gender != MALE && living_mob.gender != FEMALE)
		to_chat(user, span_warning("The potion can only be used on gendered things!"))
		return ITEM_INTERACT_BLOCKING

	living_mob.visible_message(
		span_danger("[span_name("[user]")] starts to feed [span_name("[living_mob]")] [src]!"),
		span_userdanger("[span_name("[user]")] starts to feed you [src]!"),
	)

	if(living_mob.mind)
		if (!do_after(user, delay = 5 SECONDS, target = living_mob))
			balloon_alert(user, "interrupted!")
			return ITEM_INTERACT_BLOCKING

	to_chat(user, span_notice("You feed [span_name("[living_mob]")] [src]!"))

	if(living_mob.gender == MALE)
		living_mob.gender = FEMALE
		living_mob.visible_message(span_boldnotice("[living_mob] suddenly looks more feminine!"), span_boldwarning("You suddenly feel more feminine!"))
	else
		living_mob.gender = MALE
		living_mob.visible_message(span_boldnotice("[living_mob] suddenly looks more masculine!"), span_boldwarning("You suddenly feel more masculine!"))
	living_mob.regenerate_icons()
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/slimepotion/renaming
	name = "renaming potion"
	desc = "A potion that allows a self-aware being to change what name it subconsciously presents to the world."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potgreen"

	var/being_used = FALSE

/obj/item/slimepotion/renaming/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(!isliving(interacting_with))
		return NONE
	if(being_used)
		to_chat(user, span_warning("[src] is already being offered to someone!"))
		return ITEM_INTERACT_BLOCKING

	var/mob/living/renaming_mob = interacting_with

	being_used = TRUE
	if(!renaming_mob.ckey && !renaming_mob.mind)
		being_used = rename_other(renaming_mob, user)
	else
		being_used = rename_self(renaming_mob, user)

	if(being_used)
		qdel(src)
		return ITEM_INTERACT_SUCCESS
	return ITEM_INTERACT_BLOCKING

/obj/item/slimepotion/renaming/proc/rename_other(mob/living/target, mob/living/user)
	var/new_name = tgui_input_text(user, "What would you like to rename [target.real_name] to?", "Input a name", target.real_name, MAX_NAME_LEN, timeout = 2 MINUTES)
	if(QDELETED(src) || QDELETED(target))
		return FALSE
	if(target.stat == DEAD)
		to_chat(user, span_warning("[span_name("[target]")] died while you were choosing [target.p_their()] new name!"))
		return FALSE
	if(!new_name || new_name == target.real_name)
		to_chat(user, span_notice("You decide against renaming [span_name("[target]")] for now."))
		return FALSE
	if(CHAT_FILTER_CHECK(new_name))
		to_chat(user, span_warning("The name '[span_boldname("[new_name]")]' is forbidden!"))
		return FALSE
	if(!target.Adjacent(user))
		to_chat(user, span_warning("[span_name("[target]")] moved away from you while you were choosing [target.p_their()] new name!"))
		return FALSE
	target.visible_message(span_notice("[span_name("[target]")] has a new name, [span_boldname("[new_name]")]."))
	message_admins("[ADMIN_LOOKUPFLW(user)] used [src] on [ADMIN_LOOKUPFLW(target)], renaming them to [new_name].")
	log_game("[key_name(user)] used [src] on [target] ([target.type]), renaming them into [new_name].")
	target.fully_replace_character_name(newname = new_name)
	return TRUE

/obj/item/slimepotion/renaming/proc/rename_self(mob/living/target, mob/living/user)
	if(!target.client || target.client.is_afk())
		to_chat(user, span_notice("[span_name("[target]")] stares blankly back at you as you offer the potion. Perhaps try using the potion whenever they've woken up?"))
		return FALSE
	to_chat(user, span_notice("You offer [src] to [span_name("[target]")]..."))

	var/new_name = tgui_input_text(target, "What would you like your name to be?", "Input a name", target.real_name, MAX_NAME_LEN, timeout = 2 MINUTES)
	if(QDELETED(src) || QDELETED(target))
		return FALSE
	if(target.stat == DEAD)
		to_chat(user, span_warning("[span_name("[target]")] died while [target.p_they()] were choosing [target.p_their()] new name!"))
		to_chat(target, span_warning("You died while choosing your new name!"))
		return FALSE
	if(!new_name || new_name == target.real_name)
		to_chat(target, span_notice("You decide against renaming yourself for now."))
		to_chat(user, span_notice("[span_name("[target]")] considers for a bit, but decides against renaming [target.p_them()]self for now."))
		return FALSE
	if(CHAT_FILTER_CHECK(new_name))
		to_chat(target, span_warning("The name '[span_boldname("[new_name]")]' is forbidden!"))
		to_chat(user, span_notice("[span_name("[target]")] considers for a bit, but decides against renaming [target.p_them()]self for now."))
		return FALSE
	if(!target.Adjacent(user))
		to_chat(target, span_warning("You moved away from [span_name("[user]")] while choosing your name!"))
		to_chat(user, span_warning("[span_name("[target]")] moved away from you while choosing [target.p_their()] new name!"))
		return FALSE

	target.visible_message(span_notice("[span_name("[target]")] has a new name, [span_name("[new_name]")]."), span_notice("Your old name of [span_name("[target.real_name]")] fades away, and your new name [span_name("[new_name]")] anchors itself in your mind."))
	message_admins("[ADMIN_LOOKUPFLW(user)] used [src] on [ADMIN_LOOKUPFLW(target)], letting them rename themselves into [new_name].")
	log_game("[key_name(user)] used [src] on [key_name(target)], letting them rename themselves into [new_name].")

	target.fully_replace_character_name(newname = new_name)
	return TRUE

/obj/item/slimepotion/slime/slimeradio
	name = "bluespace radio potion"
	desc = "A strange chemical that grants those who ingest it the ability to broadcast and receive subscape radio waves."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potgrey"

/obj/item/slimepotion/slimeradio/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(!isliving(interacting_with))
		return NONE
	if(!isanimal_or_basicmob(interacting_with))
		to_chat(user, span_warning("[interacting_with] is too complex for the potion!"))
		return ITEM_INTERACT_BLOCKING
	var/mob/living/radio_head = interacting_with
	if(radio_head.stat == DEAD)
		to_chat(user, span_warning("[radio_head] is dead!"))
		return ITEM_INTERACT_BLOCKING

	to_chat(user, span_notice("You feed the potion to [radio_head]."))
	to_chat(radio_head, span_notice("Your mind tingles as you are fed the potion. You can hear radio waves now!"))
	var/obj/item/implant/radio/slime/imp = new(src)
	imp.implant(radio_head, user)
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/slimepotion/lavasteroid
	name = "lavaland steroid"
	desc = "A chemical concoction that changes the makeup of certain fauna native to lavaland, bringing rare mutations to the surface."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "potred"

/obj/item/slimepotion/lavasteroid/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	. = ..()
	if(. & ITEM_INTERACT_ANY_BLOCKER)
		return .
	if(!isliving(interacting_with))
		return NONE
	var/mob/living/evolving_mob = interacting_with

	var/mob/living/new_monster = null
	if(istype(evolving_mob, /mob/living/simple_animal/hostile/asteroid/goliath/beast))
		new_monster = new /mob/living/simple_animal/hostile/asteroid/goliath/beast/ancient(evolving_mob.loc)
	else if(istype(evolving_mob, /mob/living/simple_animal/hostile/asteroid/basilisk/watcher))
		if(prob(50))
			new_monster = new /mob/living/simple_animal/hostile/asteroid/basilisk/watcher/icewing(evolving_mob.loc)
		else
			new_monster = new /mob/living/simple_animal/hostile/asteroid/basilisk/watcher/magmawing(evolving_mob.loc)
	else if(istype(evolving_mob, /mob/living/simple_animal/hostile/asteroid/hivelord/legion))
		new_monster = new /mob/living/simple_animal/hostile/asteroid/hivelord/legion/dwarf(evolving_mob.loc)

	if(isnull(new_monster))
		to_chat(user, span_warning("This creature won't respond to the potion!"))
		return ITEM_INTERACT_BLOCKING

	evolving_mob.mind?.transfer_to(new_monster)
	user.visible_message(span_danger("[evolving_mob] sheds its form, emerging from a pile of gibs with new and fresh limbs!"))
	evolving_mob.gib()
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/stack/tile/bluespace
	name = "bluespace floor tile"
	singular_name = "floor tile"
	desc = "Through a series of micro-teleports these tiles let people move at incredible speeds."
	icon_state = "tile-bluespace"
	inhand_icon_state = "tile-bluespace"
	w_class = WEIGHT_CLASS_NORMAL
	force = 6
	mats_per_unit = list(/datum/material/iron=500)
	throwforce = 10
	throw_speed = 3
	throw_range = 7
	obj_flags = CONDUCTS_ELECTRICITY
	max_amount = 60
	turf_type = /turf/open/floor/bluespace
	merge_type = /obj/item/stack/tile/bluespace

/obj/item/stack/tile/sepia
	name = "sepia floor tile"
	singular_name = "floor tile"
	desc = "Time seems to flow very slowly around these tiles."
	icon_state = "tile_sepia"
	inhand_icon_state = "tile-sepia"
	w_class = WEIGHT_CLASS_NORMAL
	force = 6
	mats_per_unit = list(/datum/material/iron=500)
	throwforce = 10
	throw_speed = 0.1
	throw_range = 28
	obj_flags = CONDUCTS_ELECTRICITY
	max_amount = 60
	turf_type = /turf/open/floor/sepia
	merge_type = /obj/item/stack/tile/sepia


/obj/item/areaeditor/blueprints/slime
	name = "cerulean prints"
	desc = "A one use yet of blueprints made of jelly like organic material. Extends the reach of the management console."
	color = "#2956B2"
	investigate_flags = NONE

/obj/item/areaeditor/blueprints/slime/edit_area()
	..()
	var/area/A = get_area(src)
	for(var/turf/T in A)
		T.remove_atom_colour(WASHABLE_COLOUR_PRIORITY)
		T.add_atom_colour("#2956B2", FIXED_COLOUR_PRIORITY)
	A.area_flags |= XENOBIOLOGY_COMPATIBLE
	A.area_flags &= ~XENOBIOLOGY_CONSOLE_DISALLOWED
	qdel(src)
