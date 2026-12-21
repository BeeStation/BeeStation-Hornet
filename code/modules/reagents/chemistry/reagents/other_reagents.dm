/datum/reagent/blood
	name = "Blood"
	description = "Blood cells suspended in plasma, the most abundant of which being the hemoglobin-containing red blood cells."
	color = "#C80000" // rgb: 200, 0, 0
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BOTANIST_HARVEST
	metabolization_rate = 12.5 * REAGENTS_METABOLISM //fast rate so it disappears fast.
	taste_description = "iron"
	taste_mult = 1.3
	default_container = /obj/item/reagent_containers/blood
	data = list(
		"viruses"=null,
		"blood_DNA"=null,
		"blood_type"=null,
		"resistances"=null,
		"trace_chem"=null,
		"mind"=null,
		"ckey"=null,
		"gender"=null,
		"real_name"=null,
		"cloneable"=null,
		"factions"=null,
		"quirks"=null
	)

/datum/glass_style/shot_glass/blood
	required_drink_type = /datum/reagent/blood
	icon_state = "shotglassred"

/datum/glass_style/drinking_glass/blood
	required_drink_type = /datum/reagent/blood
	name = "glass of tomato juice"
	desc = "Are you sure this is tomato juice?"
	icon_state = "glass_red"

/datum/reagent/blood/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(data && data["viruses"])
		for(var/thing in data["viruses"])
			var/datum/disease/D = thing

			if((D.spread_flags & DISEASE_SPREAD_SPECIAL) || (D.spread_flags & DISEASE_SPREAD_NON_CONTAGIOUS))
				continue

			if((methods & (TOUCH|VAPOR)) && (D.spread_flags & DISEASE_SPREAD_CONTACT_FLUIDS))
				exposed_mob.ContactContractDisease(D)
			else //ingest, patch or inject
				exposed_mob.ForceContractDisease(D)

	if(iscarbon(exposed_mob))
		var/mob/living/carbon/exposed_carbon = exposed_mob
		if(exposed_carbon.get_blood_id() == /datum/reagent/blood && ((methods & INJECT) || ((methods & INGEST) && HAS_TRAIT(exposed_carbon, TRAIT_DRINKSBLOOD))))
			if(data && data["blood_type"])
				var/datum/blood_type/blood_type = data["blood_type"]
				if(blood_type.type in exposed_carbon.dna.blood_type.compatible_types)
					exposed_carbon.blood_volume = min(exposed_carbon.blood_volume + round(reac_volume, 0.1), BLOOD_VOLUME_MAXIMUM)
				else
					exposed_carbon.reagents.add_reagent(/datum/reagent/toxin, reac_volume * 0.5)


/datum/reagent/blood/on_new(list/data)
	. = ..()
	if(istype(data))
		SetViruses(src, data)
		var/datum/blood_type/blood_type = data["blood_type"]
		if(blood_type)
			color = blood_type.blood_color

/datum/reagent/blood/on_merge(list/mix_data, new_total)
	. = ..()
	if(data && mix_data)
		if(data["blood_DNA"] != mix_data["blood_DNA"])
			data["cloneable"] = 0 //On mix, consider the genetic sampling unviable for pod cloning if the DNA sample doesn't match.
		if((data["viruses"] || mix_data["viruses"]) && CONFIG_GET(flag/mixvirus_allowed))

			var/list/mix1 = data["viruses"]
			var/list/mix2 = mix_data["viruses"]

			// Stop issues with the list changing during mixing.
			var/list/to_mix = list()

			for(var/datum/disease/advance/AD in mix1)
				if(AD.mutable)
					to_mix += AD
			for(var/datum/disease/advance/AD in mix2)
				if(AD.mutable)
					to_mix += AD

			var/datum/disease/advance/AD = Advance_Mix(to_mix)
			if(AD)
				var/list/preserve = list(AD)
				for(var/D in data["viruses"])
					if(istype(D, /datum/disease/advance))
						var/datum/disease/advance/A = D
						if(!A.mutable)
							preserve += A
					else
						preserve += D
				data["viruses"] = preserve
	return 1

/datum/reagent/blood/proc/get_diseases()
	. = list()
	if(data && data["viruses"])
		for(var/thing in data["viruses"])
			var/datum/disease/D = thing
			. += D

/datum/reagent/blood/expose_turf(turf/exposed_turf, reac_volume)//splash the blood all over the place
	. = ..()
	if(!istype(exposed_turf))
		return
	if(reac_volume < 3)
		return

	var/obj/effect/decal/cleanable/blood/blood = locate() in exposed_turf //find some blood here
	if(!blood)
		blood = new(exposed_turf)
	if(data["blood_DNA"])
		blood.add_blood_DNA(list(data["blood_DNA"] = data["blood_type"]))

/datum/reagent/blood/coolant
	name = "Synthetic Coolant"
	data = list(
		"viruses" = null,
		"blood_DNA" = null,
		"blood_type" = /datum/blood_type/synthetic,
		"resistances" = null,
		"trace_chem" = null,
		"mind" = null,
		"ckey" = null,
		"gender" = null,
		"real_name" = null,
		"cloneable" = null,
		"factions" = null,
		"quirks" = null
	)

/datum/reagent/liquidgibs
	name = "Liquid gibs"
	color = "#FF9966"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_BOTANY
	description = "You don't even want to think about what's in here."
	taste_description = "gross iron"

/datum/glass_style/shot_glass/liquidgibs
	required_drink_type = /datum/reagent/liquidgibs
	icon_state = "shotglassred"

/datum/reagent/vaccine
	//data must contain virus type
	name = "Vaccine"
	color = "#C81040" // rgb: 200, 16, 64
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "slime"

/datum/reagent/vaccine/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(islist(data) && (methods & (INGEST|INJECT)))
		for(var/datum/disease/disease in exposed_mob.diseases)
			if(disease.GetDiseaseID() in data)
				disease.cure()
		exposed_mob.disease_resistances |= data

/datum/reagent/vaccine/on_merge(list/mix_data, new_total)
	. = ..()
	if(istype(data))
		src.data |= data.Copy()

/datum/reagent/corgium
	name = "Corgium"
	description = "A happy looking liquid that you feel compelled to consume if you want a better life."
	color = "#ecca7f"
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "dog treats"
	var/mob/living/resulting_mob

/datum/reagent/corgium/on_mob_metabolize(mob/living/target)
	. = ..()
	target.buckled?.unbuckle_mob(target, force = TRUE)
	resulting_mob = target.do_shapeshift(shapeshift_type = /mob/living/basic/pet/dog/corgi)
	//Restore after this time
	addtimer(CALLBACK(src, PROC_REF(restore), resulting_mob), 5 * (volume / metabolization_rate))

/datum/reagent/corgium/proc/restore(mob/living/target)
	target.do_unshapeshift()
	//Remove all the corgium from the person
	target.reagents?.remove_reagent(/datum/reagent/corgium, INFINITY)
	holder.remove_reagent(/datum/reagent/corgium, INFINITY)

/datum/reagent/water
	name = "Water"
	description = "An ubiquitous chemical substance that is composed of hydrogen and oxygen."
	color = "#AAAAAA77" // rgb: 170, 170, 170, 77 (alpha)
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED | REAGENT_CLEANS // because we want to give it to oozelings
	randomized_spawns = CHEMICAL_BASIC_ELEMENT | CHEMICAL_RNG_GENERAL
	taste_description = "water"
	var/cooling_temperature = 2
	process_flags = ORGANIC | SYNTHETIC
	default_container = /obj/item/reagent_containers/cup/glass/waterbottle

/datum/glass_style/shot_glass/water
	required_drink_type = /datum/reagent/water
	icon_state = "shotglassclear"

/datum/glass_style/drinking_glass/water
	required_drink_type = /datum/reagent/water
	name = "glass of water"
	desc = "The father of all refreshments."
	icon_state = "glass_clear"

/*
 *	Water reaction to turf
 */

/datum/reagent/water/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(!isopenturf(exposed_turf))
		return

	var/turf/open/open_turf = exposed_turf

	if(reac_volume >= 5)
		open_turf.MakeSlippery(TURF_WET_WATER, 10 SECONDS, min(reac_volume * 1.5 SECONDS, 60 SECONDS))

	for(var/mob/living/simple_animal/slime/slime in open_turf)
		slime.apply_water()

	var/obj/effect/hotspot/hotspot = (locate(/obj/effect/hotspot) in open_turf)
	if(hotspot && !isspaceturf(open_turf))
		if(open_turf.air)
			var/datum/gas_mixture/mix = open_turf.air
			mix.temperature = (max(min(mix.return_temperature() - cooling_temperature * 1000, mix.return_temperature() / cooling_temperature), TCMB))
			mix.react(src)
			qdel(hotspot)

	var/obj/effect/acid/acid = (locate(/obj/effect/acid) in open_turf)
	acid?.acid_level = max(acid.acid_level - reac_volume * 50, 0)
	open_turf.clean_turf_texture()

/*
 *	Water reaction to an object
 */

/datum/reagent/water/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	exposed_obj.extinguish()
	exposed_obj.acid_level = 0
	// Monkey cube
	if(istype(exposed_obj, /obj/item/food/monkeycube))
		var/obj/item/food/monkeycube/cube = exposed_obj
		cube.Expand()

	// Leather
	else if(istype(exposed_obj, /obj/item/stack/sheet/leather/hairlesshide))
		var/obj/item/stack/sheet/leather/hairlesshide/hide = exposed_obj
		new /obj/item/stack/sheet/leather/wetleather(get_turf(hide), hide.amount)
		qdel(hide)


/// How many wet stacks you get per units of water when it's applied by touch.
#define WATER_TO_WET_STACKS_FACTOR_TOUCH 0.5
/// How many wet stacks you get per unit of water when it's applied by vapor. Much less effective than by touch, of course.
#define WATER_TO_WET_STACKS_FACTOR_VAPOR 0.1


/**
 * Water reaction to a mob
 */
/datum/reagent/water/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)//Splashing people with water can help put them out!
	. = ..()
	if(!istype(exposed_mob))
		return
	if(isoozeling(exposed_mob))
		var/touch_mod = 0
		if(methods & (TOUCH|VAPOR)) // No melting if you have skin protection
			touch_mod = exposed_mob.getarmor(null, BIO) * 0.01
		exposed_mob.blood_volume = max(exposed_mob.blood_volume - 30 * (1 - touch_mod), 0)
		if(touch_mod < 0.9)
			to_chat(exposed_mob, span_warning("The water causes you to melt away!"))

	if(methods & TOUCH)
		exposed_mob.extinguish_mob() // extinguish removes all fire stacks
		exposed_mob.adjust_wet_stacks(reac_volume * WATER_TO_WET_STACKS_FACTOR_TOUCH) // Water makes you wet, at a 50% water-to-wet-stacks ratio. Which, in turn, gives you some mild protection from being set on fire!

	if(methods & VAPOR)
		exposed_mob.adjust_wet_stacks(reac_volume * WATER_TO_WET_STACKS_FACTOR_VAPOR) // Spraying someone with water with the hope to put them out is just simply too funny to me not to add it.
		if(iscatperson(exposed_mob))
			exposed_mob.incapacitate(0.1 SECONDS)
			SEND_SIGNAL(exposed_mob, COMSIG_ADD_MOOD_EVENT, "watersprayed", /datum/mood_event/watersprayed)

#undef WATER_TO_WET_STACKS_FACTOR_TOUCH
#undef WATER_TO_WET_STACKS_FACTOR_VAPOR

/datum/reagent/water/holywater
	name = "Holy Water"
	description = "Water blessed by some deity."
	color = "#E0E8EF" // rgb: 224, 232, 239
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED | REAGENT_UNAFFECTED_BY_METABOLISM | REAGENT_CLEANS
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BOTANIST_HARVEST
	self_consuming = TRUE //divine intervention won't be limited by the lack of a liver
	default_container = /obj/item/reagent_containers/cup/glass/bottle/holywater

/datum/glass_style/drinking_glass/holywater
	required_drink_type = /datum/reagent/water/holywater
	name = "glass of holy water"
	desc = "A glass of holy water."
	icon_state = "glass_clear"

/datum/reagent/water/holywater/on_new(list/data)
	// Tracks the total amount of deciseconds that the reagent has been metab'd for, for the purpose of deconversion
	if(isnull(data))
		data = list("deciseconds_metabolized" = 0)
	else if(isnull(data["deciseconds_metabolized"]))
		data["deciseconds_metabolized"] = 0

	return ..()

/datum/reagent/water/holywater/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.AddComponent(/datum/component/anti_magic, type, MAGIC_RESISTANCE_HOLY)

/datum/reagent/water/holywater/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	for(var/datum/component/anti_magic/anti_magic in affected_mob.GetComponents(/datum/component/anti_magic))
		if(anti_magic.source == type)
			qdel(anti_magic)

/datum/reagent/water/holywater/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()

	data["deciseconds_metabolized"] += (delta_time * 1 SECONDS * REM)

	affected_mob.adjust_jitter_up_to(4 SECONDS * REM * delta_time, 20 SECONDS)

	if(IS_CULTIST(affected_mob))
		for(var/datum/action/innate/cult/blood_magic/BM in affected_mob.actions)
			var/removed_any = FALSE
			for(var/datum/action/innate/cult/blood_spell/BS in BM.spells)
				removed_any = TRUE
				qdel(BS)
			if(removed_any)
				to_chat(affected_mob, span_cultlarge("Your blood rites falter as holy water scours your body!"))

	if(data["deciseconds_metabolized"] >= (25 SECONDS)) // 10 units
		affected_mob.adjust_stutter_up_to(4 SECONDS * REM * delta_time, 20 SECONDS)
		affected_mob.set_dizzy_if_lower(10 SECONDS)
		if(IS_SERVANT_OF_RATVAR(affected_mob) && DT_PROB(10, delta_time))
			affected_mob.say(text2ratvar(pick("Please don't leave me...", "Rat'var what happened?", "My friends, where are you?", "The hierophant network just went dark, is anyone there?", "The light is fading...", "No... It can't be...")), forced = "holy water")
			if(prob(40))
				to_chat(affected_mob, span_largebrass("You feel the light fading and the world collapsing around you..."))
		if(IS_CULTIST(affected_mob) && DT_PROB(10, delta_time))
			affected_mob.say(pick("Av'te Nar'Sie","Pa'lid Mors","INO INO ORA ANA","SAT ANA!","Daim'niodeis Arc'iai Le'eones","R'ge Na'sie","Diabo us Vo'iscum","Eld' Mon Nobis"), forced = "holy water")
			if(prob(10))
				affected_mob.visible_message(span_danger("[affected_mob] starts having a seizure!"), span_userdanger("You have a seizure!"))
				affected_mob.Unconscious(12 SECONDS)
				to_chat(affected_mob, span_cultlarge(pick("Your blood is your bond - you are nothing without it", "Do not forget your place", \
				"All that power, and you still fail?", "If you cannot scour this poison, I shall scour your meager life!")))

	if(data["deciseconds_metabolized"] >= (1 MINUTES)) // 24 units
		if(IS_CULTIST(affected_mob) || IS_SERVANT_OF_RATVAR(affected_mob))
			if(IS_CULTIST(affected_mob))
				affected_mob.mind.remove_antag_datum(/datum/antagonist/cult)
			if(IS_SERVANT_OF_RATVAR(affected_mob))
				remove_servant_of_ratvar(affected_mob.mind)
			affected_mob.remove_status_effect(/datum/status_effect/jitter)
			affected_mob.remove_status_effect(/datum/status_effect/speech/stutter)
			holder?.remove_reagent(type, volume) // maybe this is a little too perfect and a max() cap on the statuses would be better??

/datum/reagent/water/holywater/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(!istype(exposed_turf))
		return
	if(reac_volume>=10)
		for(var/obj/effect/rune/rune in exposed_turf)
			qdel(rune)
	exposed_turf.Bless()

/datum/reagent/fuel/unholywater //if you somehow managed to extract this from someone, dont splash it on yourself and have a smoke
	name = "Unholy Water"
	description = "Something that shouldn't exist on this plane of existence."
	taste_description = "suffering"
	self_consuming = TRUE
	metabolized_traits = list(TRAIT_NO_BLEEDING)
	metabolization_rate = 2.5 * REAGENTS_METABOLISM //1u/tick
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY

/datum/reagent/fuel/unholywater/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	if(methods & (TOUCH|VAPOR))
		exposed_mob.reagents?.add_reagent(type,reac_volume/4)
		return
	return ..()

/datum/reagent/fuel/unholywater/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()

	var/need_mob_update = FALSE
	if(IS_CULTIST(affected_mob))
		need_mob_update += affected_mob.adjust_drowsiness(-10 SECONDS * REM * delta_time)
		need_mob_update += affected_mob.AdjustAllImmobility(-40 * REM * delta_time)
		affected_mob.stamina.adjust(10 * REM * delta_time)
		need_mob_update += affected_mob.adjustToxLoss(-2 * REM * delta_time, updating_health = FALSE, forced = TRUE)
		need_mob_update += affected_mob.adjustOxyLoss(-2 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustBruteLoss(-2 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustFireLoss(-2 * REM * delta_time, updating_health = FALSE)
		if(affected_mob.blood_volume < BLOOD_VOLUME_NORMAL)
			affected_mob.blood_volume += 3 * REM * delta_time

	else  // Will deal about 90 damage when 50 units are thrown
		need_mob_update += affected_mob.adjustOrganLoss(ORGAN_SLOT_BRAIN, 3 * REM * delta_time, 150)
		need_mob_update += affected_mob.adjustToxLoss(1 * REM * delta_time, updating_health = FALSE, forced = TRUE)
		need_mob_update += affected_mob.adjustFireLoss(1 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustOxyLoss(1 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustBruteLoss(1 * REM * delta_time, updating_health = FALSE)
	if(need_mob_update)
		return UPDATE_MOB_HEALTH

/datum/reagent/hellwater //if someone has this in their system they've really pissed off an eldritch god
	name = "Hell Water"
	description = "YOUR FLESH! IT BURNS!"
	taste_description = "burning"
	process_flags = ORGANIC | SYNTHETIC
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY

/datum/reagent/hellwater/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	affected_mob.set_fire_stacks(min(affected_mob.fire_stacks + (1.5 * delta_time), 5))
	affected_mob.ignite_mob() //Only problem with igniting people is currently the commonly available fire suits make you immune to being on fire
	var/need_mob_update
	need_mob_update = affected_mob.adjustToxLoss(0.5*delta_time, updating_health = FALSE)
	need_mob_update += affected_mob.adjustFireLoss(0.5*delta_time, updating_health = FALSE) //Hence the other damages... ain't I a bastard?
	affected_mob.adjustOrganLoss(ORGAN_SLOT_BRAIN, 2.5*delta_time, 150)
	if(need_mob_update)
		return UPDATE_MOB_HEALTH

/datum/reagent/medicine/omnizine/godblood
	name = "Godblood"
	description = "Slowly heals all damage types. Has a rather high overdose threshold. Glows with mysterious power."
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	overdose_threshold = 150

/datum/reagent/lube
	name = "Space Lube"
	description = "Lubricant is a substance introduced between two moving surfaces to reduce the friction and wear between them. giggity."
	color = "#009CA8" // rgb: 0, 156, 168
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BOTANIST_HARVEST | CHEMICAL_GOAL_BARTENDER_SERVING
	taste_description = "cherry" // by popular demand
	var/lube_kind = TURF_WET_LUBE ///What kind of slipperiness gets added to turfs.

/datum/reagent/lube/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(!isopenturf(exposed_turf))
		return

	var/turf/open/open_turf = exposed_turf
	if(reac_volume >= 1)
		open_turf.MakeSlippery(lube_kind, 15 SECONDS, min(reac_volume * 2 SECONDS, 120))

///Stronger kind of lube. Applies TURF_WET_SUPERLUBE.
/datum/reagent/lube/superlube
	name = "Super Duper Lube"
	description = "This \[REDACTED\] has been outlawed after the incident on \[DATA EXPUNGED\]."
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	lube_kind = TURF_WET_SUPERLUBE


/datum/reagent/spraytan
	name = "Spray Tan"
	description = "A substance applied to the skin to darken the skin."
	color = "#FFC080" // rgb: 255, 196, 128  Bright orange
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	metabolization_rate = 10 * REAGENTS_METABOLISM // very fast, so it can be applied rapidly.  But this changes on an overdose
	overdose_threshold = 11 //Slightly more than one un-nozzled spraybottle.
	taste_description = "sour oranges"

/datum/reagent/spraytan/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume, show_message = 1)
	. = ..()
	if(!ishuman(exposed_mob))
		return

	if((methods & INGEST) && show_message)
		to_chat(exposed_mob, span_notice("That tasted horrible."))

	if(methods & (PATCH|VAPOR))
		var/mob/living/carbon/human/human = exposed_mob

		if(HAS_TRAIT(human, TRAIT_USES_SKINTONES))
			switch(human.skin_tone)
				if("african1")
					human.skin_tone = "african2"
				if("indian")
					human.skin_tone = "african1"
				if("arab")
					human.skin_tone = "indian"
				if("asian2")
					human.skin_tone = "arab"
				if("asian1")
					human.skin_tone = "asian2"
				if("mediterranean")
					human.skin_tone = "african1"
				if("latino")
					human.skin_tone = "mediterranean"
				if("caucasian3")
					human.skin_tone = "mediterranean"
				if("caucasian2")
					human.skin_tone = pick("caucasian3", "latino")
				if("caucasian1")
					human.skin_tone = "caucasian2"
				if ("albino")
					human.skin_tone = "caucasian1"
		//take current alien color and darken it slightly
		else if(HAS_TRAIT(human, TRAIT_MUTANT_COLORS) && !HAS_TRAIT(human, TRAIT_FIXED_MUTANT_COLORS))
			var/list/existing_color = rgb2num(human.dna.features[FEATURE_MUTANT_COLOR])
			var/list/darkened_color = list()
			// Reduces each part of the color by 16
			for(var/channel in existing_color)
				darkened_color += max(channel - 17, 0)

			var/new_color = rgb(darkened_color[1], darkened_color[2], darkened_color[3])
			var/list/new_hsv = rgb2hsv(new_color)
			// Can't get too dark now
			if(new_hsv[3] >= 50)
				human.dna.features[FEATURE_MUTANT_COLOR] = new_color
		human.regenerate_icons()

/datum/reagent/spraytan/overdose_start(mob/living/carbon/affected_mob)
	. = ..()
	metabolization_rate = 1 * REAGENTS_METABOLISM

	if(ishuman(affected_mob))
		var/mob/living/carbon/human/affected_human = affected_mob
		var/obj/item/bodypart/head/head = affected_human.get_bodypart(BODY_ZONE_HEAD)
		if(head)
			head.head_flags |= HEAD_HAIR //No hair? No problem!
		affected_human.hair_style = "Spiky"
		affected_human.facial_hairstyle = "Shaved"
		affected_human.facial_hair_color = COLOR_BLACK
		affected_human.hair_color = COLOR_BLACK
		if(HAS_TRAIT(affected_human, TRAIT_USES_SKINTONES))
			affected_human.skin_tone = "orange"
		else if(HAS_TRAIT(affected_human, TRAIT_MUTANT_COLORS) && !HAS_TRAIT(affected_human, TRAIT_FIXED_MUTANT_COLORS)) //Aliens with custom colors simply get turned orange
			affected_human.dna.features[FEATURE_MUTANT_COLOR] = COLOR_ORANGE
		affected_human.regenerate_icons()

/datum/reagent/spraytan/overdose_process(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(ishuman(affected_mob))
		var/mob/living/carbon/human/affected_human = affected_mob
		if(DT_PROB(3.5, delta_time))
			if(affected_human.w_uniform)
				affected_human.visible_message(pick("<b>[affected_human]</b>'s collar pops up without warning.", "<b>[affected_human]</b> flexes [affected_human.p_their()] arms."))
			else
				affected_human.visible_message("<b>[affected_human]</b> flexes [affected_human.p_their()] arms.")
		if(DT_PROB(1, delta_time))
			affected_human.say(pick("Shit was SO cash.", "Duuuuuude. Yeah bro.", "Check my muscles, broooo!", "Hell yeah brooo!"), forced = TRUE)

#define MUT_MSG_IMMEDIATE 1
#define MUT_MSG_EXTENDED 2
#define MUT_MSG_ABOUT2TURN 3

/datum/reagent/mutationtoxin
	name = "Stable Mutation Toxin"
	description = "A humanizing toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	randomized_spawns = CHEMICAL_RNG_FUN
	metabolization_rate = 0.5 * REAGENTS_METABOLISM //metabolizes to prevent micro-dosage
	taste_description = "slime"
	var/race = /datum/species/human
	process_flags = ORGANIC | SYNTHETIC
	var/list/mutationtexts = list( "You don't feel very well." = MUT_MSG_IMMEDIATE,
									"Your skin feels a bit abnormal." = MUT_MSG_IMMEDIATE,
									"Your limbs begin to take on a different shape." = MUT_MSG_EXTENDED,
									"Your appendages begin morphing." = MUT_MSG_EXTENDED,
									"You feel as though you're about to change at any moment!" = MUT_MSG_ABOUT2TURN)
	var/cycles_to_turn = 20 //the current_cycle threshold / iterations needed before one can transform

/datum/reagent/mutationtoxin/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(!ishuman(affected_mob))
		return

	var/mob/living/carbon/human/affected_human = affected_mob

	if(!(affected_human.dna?.species) || !(affected_human.mob_biotypes & MOB_ORGANIC))
		return

	if(DT_PROB(5, delta_time))
		var/list/pick_ur_fav = list()
		var/filter = NONE
		if(current_cycle <= (cycles_to_turn*0.3))
			filter = MUT_MSG_IMMEDIATE
		else if(current_cycle <= (cycles_to_turn*0.8))
			filter = MUT_MSG_EXTENDED
		else
			filter = MUT_MSG_ABOUT2TURN

		for(var/i in mutationtexts)
			if(mutationtexts[i] == filter)
				pick_ur_fav += i
		to_chat(affected_human, span_warning("[pick(pick_ur_fav)]"))

	if(current_cycle >= cycles_to_turn)
		var/datum/species/species_type = pick(race) //this worked with the old code, somehow, and it works here...
		affected_human.set_species(species_type)
		holder.del_reagent(type)
		to_chat(affected_human, span_warning("You've become \a [LOWER_TEXT(initial(species_type.name))]!"))
		return

/datum/reagent/mutationtoxin/classic //The one from plasma on green slimes
	name = "Mutation Toxin"
	description = "A corruptive toxin."
	color = "#13BC5E" // rgb: 19, 188, 94
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/oozeling/slime

/datum/reagent/mutationtoxin/unstable
	name = "Unstable Mutation Toxin"
	description = "A mostly safe mutation toxin."
	color = "#13BC5E" // rgb: 19, 188, 94
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = list(/datum/species/oozeling/slime,
						/datum/species/human,
						/datum/species/human/felinid,
						/datum/species/lizard,
						/datum/species/fly,
						/datum/species/moth,
						/datum/species/apid,
						/datum/species/oozeling,
						/datum/species/abductor,
						/datum/species/skeleton)

/datum/reagent/mutationtoxin/felinid
	name = "Felinid Mutation Toxin"
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/human/felinid
	taste_description = "something nyat good"

/datum/reagent/mutationtoxin/lizard
	name = "Lizard Mutation Toxin"
	description = "A lizarding toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/lizard
	taste_description = "dragon's breath but not as cool"

/datum/reagent/mutationtoxin/fly
	name = "Fly Mutation Toxin"
	description = "An insectifying toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/fly
	taste_description = "trash"

/datum/reagent/mutationtoxin/moth
	name = "Moth Mutation Toxin"
	description = "A glowing toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/moth
	taste_description = "clothing"

/datum/reagent/mutationtoxin/apid
	name = "Apid Mutation Toxin"
	description = "A sweet-smelling toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/apid
	taste_description = "honey"

/datum/reagent/mutationtoxin/diona //Admin only, besides maint pills because funny
	name = "Diona Mutation Toxin"
	description = "A vegetalizing toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	race = /datum/species/diona
	taste_description = "flowers"

/datum/reagent/mutationtoxin/jelly
	name = "Imperfect Mutation Toxin"
	description = "A jellyfying toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = list(/datum/species/oozeling/slime,
					/datum/species/oozeling/luminescent,
					/datum/species/oozeling/stargazer)
	taste_description = "grandma's gelatin"

/datum/reagent/mutationtoxin/golem
	name = "Golem Mutation Toxin"
	description = "A crystal toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/golem
	taste_description = "rocks"

/datum/reagent/mutationtoxin/golem/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	var/static/list/random_golem_types
	random_golem_types = subtypesof(/datum/species/golem) - type
	for(var/datum/species/golem/golem as anything in random_golem_types)
		if(!initial(golem.random_eligible))
			random_golem_types -= golem

	race = pick(random_golem_types)

/datum/reagent/mutationtoxin/abductor
	name = "Abductor Mutation Toxin"
	description = "An alien toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/abductor
	taste_description = "something out of this world... no, universe!"

/datum/reagent/mutationtoxin/ethereal
	name = "Ethereal Mutation Toxin"
	description = "A positively electric toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/ethereal
	taste_description = "shocking"

/datum/reagent/mutationtoxin/oozeling
	name = "Oozeling Mutation Toxin"
	description = "An oozing toxin"
	color = "#611e80" //RGB: 97, 30, 128
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/oozeling
	taste_description = "burning ooze"

/datum/reagent/mutationtoxin/ipc
	name = "IPC Mutation Toxin"
	description = "A metallic toxin"
	color = "#5EFF3B"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	race = /datum/species/ipc
	taste_description = "copper wire"

//BLACKLISTED RACES
/datum/reagent/mutationtoxin/skeleton
	name = "Skeleton Mutation Toxin"
	description = "A scary toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	race = /datum/species/skeleton
	taste_description = "milk... and lots of it"

/datum/reagent/mutationtoxin/zombie
	name = "Zombie Mutation Toxin"
	description = "An undead toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	race = /datum/species/zombie //Not the infectious kind. The days of xenobio zombie outbreaks are long past.
	taste_description = "brai...nothing in particular"

/datum/reagent/mutationtoxin/goofzombie
	name = "Krokodil Zombie Mutation Toxin"
	description = "An undead toxin... kinda..."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	race = /datum/species/human/krokodil_addict //Not the infectious kind. The days of xenobio zombie outbreaks are long past.
	taste_description = "krokodil"


/datum/reagent/mutationtoxin/ash
	name = "Ash Mutation Toxin"
	description = "An ashen toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	race = /datum/species/lizard/ashwalker
	taste_description = "savagery"


//DANGEROUS RACES
/datum/reagent/mutationtoxin/shadow
	name = "Shadow Mutation Toxin"
	description = "A dark toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	race = /datum/species/shadow
	taste_description = "the night"

/datum/reagent/mutationtoxin/plasma
	name = "Plasma Mutation Toxin"
	description = "A plasma-based toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	race = /datum/species/plasmaman
	taste_description = "plasma"

/datum/reagent/mutationtoxin/psyphoza
	name = "Psyphoza Mutation Toxin"
	description = "A fungal-based toxin."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	race = /datum/species/psyphoza
	taste_description = "fungus"

#undef MUT_MSG_IMMEDIATE
#undef MUT_MSG_EXTENDED
#undef MUT_MSG_ABOUT2TURN

/datum/reagent/mulligan
	name = "Mulligan Toxin"
	description = "This toxin will rapidly change the DNA of human beings. Commonly used by Syndicate spies and assassins in need of an emergency ID change."
	color = "#5EFF3B" //RGB: 94, 255, 59
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_FUN
	metabolization_rate = INFINITY
	taste_description = "slime"

/datum/reagent/mulligan/on_mob_life(mob/living/carbon/human/H, delta_time, times_fired)
	..()
	if (!istype(H))
		return
	to_chat(H, span_warning("<b>You grit your teeth in pain as your body rapidly mutates!</b>"))
	H.visible_message("<b>[H]</b> suddenly transforms!")
	randomize_human_normie(H)

/datum/reagent/aslimetoxin
	name = "Advanced Mutation Toxin"
	description = "An advanced corruptive toxin produced by slimes."
	color = "#13BC5E" // rgb: 19, 188, 94
	randomized_spawns = CHEMICAL_RNG_FUN
	taste_description = "slime"

/datum/reagent/aslimetoxin/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(!(methods & TOUCH))
		exposed_mob.ForceContractDisease(new /datum/disease/transformation/slime(), FALSE, TRUE)

/datum/reagent/gluttonytoxin
	name = "Gluttony's Blessing"
	description = "An advanced corruptive toxin produced by something terrible."
	color = "#5EFF3B" //RGB: 94, 255, 59
	randomized_spawns = CHEMICAL_RNG_FUN
	taste_description = "decay"

/datum/reagent/gluttonytoxin/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	exposed_mob.ForceContractDisease(new /datum/disease/transformation/morph(), FALSE, TRUE)

/datum/reagent/serotrotium
	name = "Serotrotium"
	description = "A chemical compound that promotes concentrated production of the serotonin neurotransmitter in humans."
	color = "#202040" // rgb: 20, 20, 40
	randomized_spawns = CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	metabolization_rate = 0.25 * REAGENTS_METABOLISM
	taste_description = "bitterness"

/datum/reagent/serotrotium/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(ishuman(affected_mob) && DT_PROB(3.5, delta_time))
		affected_mob.emote(pick("twitch", "drool", "moan", "gasp"))

/datum/reagent/oxygen
	name = "Oxygen"
	description = "A colorless, odorless gas. Grows on trees but is still pretty valuable."
	reagent_state = GAS
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_mult = 0 // oderless and tasteless

/datum/reagent/oxygen/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	if(!exposed_obj || !reac_volume)
		return
	exposed_obj.atmos_spawn_air("[GAS_O2]=[reac_volume / 2];TEMP=[holder ? holder.chem_temp : T20C]")

/datum/reagent/oxygen/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(istype(exposed_turf))
		exposed_turf.atmos_spawn_air("[GAS_O2]=[reac_volume / 2];TEMP=[holder ? holder.chem_temp : T20C]")

/datum/reagent/copper
	name = "Copper"
	description = "A highly ductile metal. Things made out of copper aren't very durable, but it makes a decent material for electrical wiring."
	reagent_state = SOLID
	color = "#6E3B08" // rgb: 110, 59, 8
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "metal"

/datum/reagent/copper/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	if(istype(exposed_obj, /obj/item/stack/sheet/iron))
		var/obj/item/stack/sheet/iron/iron = exposed_obj
		reac_volume = min(reac_volume, iron.amount)
		new /obj/item/stack/sheet/bronze(get_turf(iron), reac_volume)
		iron.use(reac_volume)

/datum/reagent/nitrogen
	name = "Nitrogen"
	description = "A colorless, odorless, tasteless gas. A simple asphyxiant that can silently displace vital oxygen."
	reagent_state = GAS
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_mult = 0

/datum/reagent/nitrogen/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	if(!exposed_obj || !reac_volume)
		return
	exposed_obj.atmos_spawn_air("[GAS_N2]=[reac_volume / 2];TEMP=[holder ? holder.chem_temp : T20C]")

/datum/reagent/nitrogen/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(istype(exposed_turf))
		exposed_turf.atmos_spawn_air("[GAS_N2]=[reac_volume / 2];TEMP=[holder ? holder.chem_temp : T20C]")

/datum/reagent/hydrogen
	name = "Hydrogen"
	description = "A colorless, odorless, nonmetallic, tasteless, highly combustible diatomic gas."
	reagent_state = GAS
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_mult = 0

/datum/reagent/potassium
	name = "Potassium"
	description = "A soft, low-melting solid that can easily be cut with a knife. Reacts violently with water."
	reagent_state = SOLID
	color = "#A0A0A0" // rgb: 160, 160, 160
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "sweetness"

/datum/reagent/mercury
	name = "Mercury"
	description = "A curious metal that's a liquid at room temperature. Neurodegenerative and very bad for the mind."
	color = COLOR_WEBSAFE_DARK_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED // because brain damage is fun
	randomized_spawns = CHEMICAL_BASIC_ELEMENT | CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN
	taste_mult = 0 // apparently tasteless.

/datum/reagent/mercury/lead_acetate
	name = "Lead Acetate"
	description = "A sweet neurotoxic chemical. The secret of Roman sweet wine."
	color = "#AAAAAA"
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN // because brain damage is fun
	taste_description = "sweetness"
	taste_mult = 3

/datum/reagent/mercury/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	affected_mob.adjustOrganLoss(ORGAN_SLOT_BRAIN, 0.5 * delta_time)

	if(!HAS_TRAIT(src, TRAIT_IMMOBILIZED) && !isspaceturf(affected_mob.loc))
		step(affected_mob, pick(GLOB.cardinals))
	if(DT_PROB(3.5, delta_time))
		affected_mob.emote(pick("twitch", "drool", "moan"))

/datum/reagent/sulfur
	name = "Sulfur"
	description = "A sickly yellow solid mostly known for its nasty smell. It's actually much more helpful than it looks in biochemisty."
	reagent_state = SOLID
	color = "#BF8C00" // rgb: 191, 140, 0
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "rotten eggs"

/datum/reagent/carbon
	name = "Carbon"
	description = "A crumbly black solid that, while unexciting on a physical level, forms the base of all known life. Kind of a big deal."
	reagent_state = SOLID
	color = "#1C1300" // rgb: 30, 20, 0
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "sour chalk"

/datum/reagent/carbon/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(isspaceturf(exposed_turf))
		return

	var/obj/effect/decal/cleanable/dirt/dirt = locate() in exposed_turf.contents
	if(!dirt)
		new /obj/effect/decal/cleanable/dirt(exposed_turf)

/datum/reagent/chlorine
	name = "Chlorine"
	description = "A pale yellow gas that's well known as an oxidizer. While it forms many harmless molecules in its elemental form it is far from harmless."
	reagent_state = GAS
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "chlorine"

/datum/reagent/chlorine/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(affected_mob.take_bodypart_damage(0.5 * REM * delta_time, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/fluorine
	name = "Fluorine"
	description = "A comically-reactive chemical element. The universe does not want this stuff to exist in this form in the slightest."
	reagent_state = GAS
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "acid"
	process_flags = ORGANIC | SYNTHETIC

/datum/reagent/fluorine/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(affected_mob.adjustToxLoss(0.5*REM*delta_time, updating_health = FALSE))
		return UPDATE_MOB_HEALTH

/datum/reagent/sodium
	name = "Sodium"
	description = "A soft silver metal that can easily be cut with a knife. It's not salt just yet, so refrain from putting in on your chips."
	reagent_state = SOLID
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "salty metal"

/datum/reagent/phosphorus
	name = "Phosphorus"
	description = "A ruddy red powder that burns readily. Though it comes in many colors, the general theme is always the same."
	reagent_state = SOLID
	color = "#832828" // rgb: 131, 40, 40
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "vinegar"

/datum/reagent/lithium
	name = "Lithium"
	description = "A silver metal, its claim to fame is its remarkably low density. Using it is a bit too effective in calming oneself down."
	reagent_state = SOLID
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED // because it is fun
	randomized_spawns = CHEMICAL_BASIC_ELEMENT | CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN
	taste_description = "metal"

/datum/reagent/lithium/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(!HAS_TRAIT(affected_mob, TRAIT_IMMOBILIZED) && !isspaceturf(affected_mob.loc) && isturf(affected_mob.loc))
		step(affected_mob, pick(GLOB.cardinals))
	if(DT_PROB(2.5, delta_time))
		affected_mob.emote(pick("twitch", "drool", "moan"))

/datum/reagent/glycerol
	name = "Glycerol"
	description = "Glycerol is a simple polyol compound. Glycerol is sweet-tasting and of low toxicity."
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BOTANIST_HARVEST
	taste_description = "sweetness"

/datum/reagent/space_cleaner/sterilizine
	name = "Sterilizine"
	description = "Sterilizes wounds in preparation for surgery."
	color = "#C8A5DC" // rgb: 200, 165, 220
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "bitterness"

/datum/reagent/space_cleaner/sterilizine/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(!iscarbon(exposed_mob))
		return

	var/mob/living/carbon/exposed_carbon = exposed_mob

	if(methods & (TOUCH|VAPOR|PATCH))
		for(var/datum/surgery/surgery as anything in exposed_carbon.surgeries)
			surgery.speed_modifier = max(0.2, surgery.speed_modifier)
			// +20% surgery speed on each step, useful while operating in less-than-perfect conditions

/datum/reagent/iron
	name = "Iron"
	description = "Pure iron is a metal."
	color = "#C8A5DC" // rgb: 200, 165, 220
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	reagent_state = SOLID
	taste_description = "iron"


/datum/reagent/iron/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(affected_mob.blood_volume < BLOOD_VOLUME_NORMAL)
		affected_mob.blood_volume += 0.25 * delta_time

/datum/reagent/gold
	name = "Gold"
	description = "Gold is a dense, soft, shiny metal and the most malleable and ductile metal known."
	reagent_state = SOLID
	color = "#F7C430" // rgb: 247, 196, 48
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_BOTANY
	taste_description = "expensive metal"

/datum/reagent/silver
	name = "Silver"
	description = "A soft, white, lustrous transition metal, it has the highest electrical conductivity of any element and the highest thermal conductivity of any metal."
	reagent_state = SOLID
	color = "#D0D0D0" // rgb: 208, 208, 208
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "expensive yet reasonable metal"

/datum/reagent/uranium
	name ="Uranium"
	description = "A silvery-white metallic chemical element in the actinide series, weakly radioactive."
	reagent_state = SOLID
	color = "#B8B8C0" // rgb: 184, 184, 192
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "the inside of a reactor"
	process_flags = ORGANIC | SYNTHETIC
	default_container = /obj/effect/decal/cleanable/greenglow

	/// How much tox damage to deal per tick
	var/tox_damage = 0.5
	/// How radioactive is this reagent
	var/rad_power = 1

/datum/reagent/uranium/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(SSradiation.can_irradiate_basic(affected_mob))
		var/datum/component/irradiated/irradiated_component = affected_mob.GetComponent(/datum/component/irradiated)
		if(!irradiated_component)
			irradiated_component = affected_mob.AddComponent(/datum/component/irradiated)
		irradiated_component.adjust_intensity(rad_power * REM * delta_time)

	if(affected_mob.adjustToxLoss(tox_damage * delta_time * REM, updating_health = FALSE, required_biotype = affected_biotype))
		return UPDATE_MOB_HEALTH

/datum/reagent/uranium/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(reac_volume < 3 || isspaceturf(exposed_turf))
		return

	var/obj/effect/decal/cleanable/greenglow/goop = locate() in exposed_turf.contents
	if(!goop)
		goop = new/obj/effect/decal/cleanable/greenglow(exposed_turf)
	if(!QDELETED(goop))
		goop.reagents.add_reagent(type, reac_volume)

/datum/reagent/uranium/radium
	name = "Radium"
	description = "Radium is an alkaline earth metal. It is extremely radioactive."
	reagent_state = SOLID
	color = "#C7C7C7" // rgb: 199,199,199
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "the colour blue and regret"
	process_flags = ORGANIC | SYNTHETIC
	rad_power = 2
	tox_damage = 1

/datum/reagent/bluespace
	name = "Bluespace Dust"
	description = "A dust composed of microscopic bluespace crystals, with minor space-warping properties."
	reagent_state = SOLID
	color = "#0000CC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "fizzling blue"
	process_flags = ORGANIC | SYNTHETIC

/datum/reagent/bluespace/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(methods & (TOUCH|VAPOR))
		do_teleport(exposed_mob, get_turf(exposed_mob), reac_volume / 5, asoundin = 'sound/effects/phasein.ogg', channel = TELEPORT_CHANNEL_BLUESPACE) //4 tiles per crystal

/datum/reagent/bluespace/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(current_cycle > 10 && DT_PROB(7.5, delta_time))
		to_chat(affected_mob, span_warning("You feel unstable..."))
		affected_mob.set_jitter_if_lower(2 SECONDS)
		current_cycle = 1
		addtimer(CALLBACK(affected_mob, TYPE_PROC_REF(/mob/living, bluespace_shuffle)), 30)

/mob/living/proc/bluespace_shuffle()
	do_teleport(src, get_turf(src), 5, asoundin = 'sound/effects/phasein.ogg', channel = TELEPORT_CHANNEL_BLUESPACE)

/datum/reagent/aluminium
	name = "Aluminium"
	description = "A silvery white and ductile member of the boron group of chemical elements."
	reagent_state = SOLID
	color = "#A8A8A8" // rgb: 168, 168, 168
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "metal"

/datum/reagent/silicon
	name = "Silicon"
	description = "A tetravalent metalloid, silicon is less reactive than its chemical analog carbon."
	reagent_state = SOLID
	color = "#A8A8A8" // rgb: 168, 168, 168
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_mult = 0

/datum/reagent/fuel
	name = "Welding Fuel"
	description = "Required for welders. Flammable."
	color = "#660000" // rgb: 102, 0, 0
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "gross metal"
	process_flags = ORGANIC | SYNTHETIC
	addiction_types = list(/datum/addiction/alcohol = 300)

/datum/glass_style/drinking_glass/fuel
	required_drink_type = /datum/reagent/fuel
	name = "glass of welder fuel"
	desc = "Unless you're an industrial tool, this is probably not safe for consumption."
	icon_state = "dr_gibb_glass"

/datum/reagent/fuel/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)//Splashing people with welding fuel to make them easy to ignite!
	if(methods & (TOUCH|VAPOR))
		exposed_mob.adjust_fire_stacks(reac_volume / 10)
		return
	..()

/datum/reagent/fuel/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(affected_mob.adjustToxLoss(0.5 * delta_time, updating_health = FALSE, required_biotype = affected_biotype))
		return UPDATE_MOB_HEALTH

/datum/reagent/space_cleaner
	name = "Space Cleaner"
	description = "A compound used to clean things. Now with 50% more sodium hypochlorite! Not safe for consumption. If ingested, contact poison control immediately"
	color = "#A5F0EE" // rgb: 165, 240, 238
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED | REAGENT_CLEANS
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BOTANIST_HARVEST
	taste_description = "sourness"
	addiction_types = list(/datum/addiction/stimulants = 14)
	reagent_weight = 0.6 //so it sprays further
	var/clean_types = CLEAN_WASH
	var/toxic = FALSE //turn to true if someone drinks this, so it won't poison people who are simply getting sprayed down

/datum/reagent/space_cleaner/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(toxic)//don't drink space cleaner, dumbass
		if(affected_mob.adjustToxLoss(1 * REM * delta_time, updating_health = FALSE, required_biotype = affected_biotype))
			return UPDATE_MOB_HEALTH

/datum/reagent/space_cleaner/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	exposed_obj?.wash(clean_types)

/datum/reagent/space_cleaner/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(reac_volume < 1)
		return

	exposed_turf.wash(clean_types)
	for(var/atom/movable/movable_content in exposed_turf)
		if(ismopable(movable_content)) // Mopables will be cleaned anyways by the turf wash
			continue
		movable_content.wash(clean_types)

	for(var/mob/living/simple_animal/slime/slime in exposed_turf)
		if(slime.adjustToxLoss(rand(5,10), updating_health = FALSE, required_biotype = affected_biotype))
			return UPDATE_MOB_HEALTH

/datum/reagent/space_cleaner/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(methods & (TOUCH|VAPOR))
		exposed_mob.wash(clean_types)
	else if(methods & (INGEST|INJECT)) //why the fuck did you drink space cleaner you fucking buffoon
		toxic = TRUE

/datum/reagent/space_cleaner/ez_clean
	name = "EZ Clean"
	description = "A powerful, acidic cleaner sold by Waffle Co. Affects organic matter while leaving other objects unaffected."
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	metabolization_rate = 1.5 * REAGENTS_METABOLISM
	taste_description = "acid"

/datum/reagent/space_cleaner/ez_clean/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	affected_mob.adjustBruteLoss(1.665 * delta_time)
	affected_mob.adjustFireLoss(1.665 * delta_time)
	affected_mob.adjustToxLoss(1.665 * delta_time)

/datum/reagent/space_cleaner/ez_clean/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if((methods & (TOUCH|VAPOR)) && !issilicon(exposed_mob))
		exposed_mob.adjustBruteLoss(1.5, updating_health = FALSE)
		exposed_mob.adjustFireLoss(1.5, updating_health = TRUE)

/datum/reagent/cryptobiolin
	name = "Cryptobiolin"
	description = "Cryptobiolin causes confusion and dizziness."
	color = "#C8A5DC" // rgb: 200, 165, 220
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BOTANIST_HARVEST
	metabolization_rate = 1.5 * REAGENTS_METABOLISM
	taste_description = "sourness"

/datum/reagent/cryptobiolin/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	affected_mob.set_dizzy_if_lower(2 SECONDS)

	// Cryptobiolin adjusts the mob's confusion down to 20 seconds if it's higher,
	// or up to 1 second if it's lower, but will do nothing if it's in between
	var/confusion_left = affected_mob.get_timed_status_effect_duration(/datum/status_effect/confusion)
	if(confusion_left < 1 SECONDS)
		affected_mob.set_confusion(1 SECONDS)

	else if(confusion_left > 20 SECONDS)
		affected_mob.set_confusion(20 SECONDS)

/datum/reagent/impedrezene
	name = "Impedrezene"
	description = "Impedrezene is a narcotic that impedes one's ability by slowing down the higher brain cell functions."
	color = "#C8A5DC" // rgb: 200, 165, 220A
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "numbness"
	addiction_types = list(/datum/addiction/opioids = 120)

/datum/reagent/impedrezene/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	affected_mob.adjust_timed_status_effect(-5 SECONDS * delta_time, /datum/status_effect/jitter)
	if(DT_PROB(55, delta_time))
		affected_mob.adjustOrganLoss(ORGAN_SLOT_BRAIN, 2)
	if(DT_PROB(30, delta_time))
		affected_mob.adjust_drowsiness(6 SECONDS)
	if(DT_PROB(5, delta_time))
		affected_mob.emote("drool")

/datum/reagent/nanomachines
	name = "Nanomachines"
	description = "Microscopic construction robots."
	color = "#535E66" // rgb: 83, 94, 102
	randomized_spawns = CHEMICAL_RNG_FUN
	taste_description = "sludge"

/datum/reagent/nanomachines/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume, show_message = 1, touch_protection = 0)
	. = ..()
	if((methods & (PATCH|INGEST|INJECT)) || ((methods & VAPOR) && prob(min(reac_volume, 100) * (1 - touch_protection))))
		exposed_mob.ForceContractDisease(new /datum/disease/transformation/robot(), FALSE, TRUE)

/datum/reagent/xenomicrobes
	name = "Xenomicrobes"
	description = "Microbes with an entirely alien cellular structure."
	color = "#535E66" // rgb: 83, 94, 102
	randomized_spawns = CHEMICAL_RNG_FUN
	taste_description = "sludge"

/datum/reagent/xenomicrobes/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume, show_message = 1, touch_protection = 0)
	. = ..()
	if((methods & (PATCH|INGEST|INJECT)) || ((methods & VAPOR) && prob(min(reac_volume, 100) * (1 - touch_protection))))
		exposed_mob.ForceContractDisease(new /datum/disease/transformation/xeno(), FALSE, TRUE)

/datum/reagent/fungalspores
	name = "Tubercle bacillus Cosmosis microbes"
	description = "Active fungal spores."
	color = "#92D17D" // rgb: 146, 209, 125
	randomized_spawns = CHEMICAL_RNG_FUN
	taste_description = "slime"

/datum/reagent/fungalspores/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume, show_message = 1, touch_protection = 0)
	. = ..()
	if((methods & (PATCH|INGEST|INJECT)) || ((methods & VAPOR) && prob(min(reac_volume, 100) * (1 - touch_protection))))
		exposed_mob.ForceContractDisease(new /datum/disease/tuberculosis(), FALSE, TRUE)

/datum/reagent/snail
	name = "Agent-S"
	description = "Virological agent that infects the subject with Gastrolosis."
	color = COLOR_VERY_DARK_LIME_GREEN
	randomized_spawns = CHEMICAL_RNG_FUN
	taste_description = "goo"

/datum/reagent/snail/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume, show_message = 1, touch_protection = 0)
	. = ..()
	if((methods & (PATCH|INGEST|INJECT)) || ((methods & VAPOR) && prob(min(reac_volume, 100) * (1 - touch_protection))))
		exposed_mob.ForceContractDisease(new /datum/disease/gastrolosis(), FALSE, TRUE)

/datum/reagent/fluorosurfactant//foam precursor
	name = "Fluorosurfactant"
	description = "A perfluoronated sulfonic acid that forms a foam when mixed with water."
	color = "#9E6B38" // rgb: 158, 107, 56
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "metal"

/datum/reagent/foaming_agent// Metal foaming agent. This is lithium hydride. Add other recipes (e.g. LiH + H2O -> LiOH + H2) eventually.
	name = "Foaming agent"
	description = "An agent that yields metallic foam when mixed with light metal and a strong acid."
	reagent_state = SOLID
	color = "#664B63" // rgb: 102, 75, 99
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "metal"

/datum/reagent/smart_foaming_agent //Smart foaming agent. Functions similarly to metal foam, but conforms to walls.
	name = "Smart foaming agent"
	description = "An agent that yields metallic foam which conforms to area boundaries when mixed with light metal and a strong acid."
	reagent_state = SOLID
	color = "#664B63" // rgb: 102, 75, 99
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "metal"

/datum/reagent/ammonia
	name = "Ammonia"
	description = "A caustic substance commonly used in fertilizer or household cleaners."
	reagent_state = GAS
	color = "#404030" // rgb: 64, 64, 48
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "mordant"

/datum/reagent/diethylamine
	name = "Diethylamine"
	description = "A secondary amine, mildly corrosive."
	color = "#604030" // rgb: 96, 64, 48
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "iron"

/datum/reagent/carbondioxide
	name = "Carbon Dioxide"
	reagent_state = GAS
	description = "A gas commonly produced by burning carbon fuels. You're constantly producing this in your lungs."
	color = "#B0B0B0" // rgb : 192, 192, 192
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "something unknowable"

/datum/reagent/carbondioxide/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	if(!exposed_obj || !reac_volume)
		return
	exposed_obj.atmos_spawn_air("[GAS_CO2]=[reac_volume / 5];TEMP=[holder ? holder.chem_temp : T20C]")

/datum/reagent/carbondioxide/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(istype(exposed_turf))
		exposed_turf.atmos_spawn_air("[GAS_CO2]=[reac_volume / 5];TEMP=[holder ? holder.chem_temp : T20C]")

/datum/reagent/nitrous_oxide
	name = "Nitrous Oxide"
	description = "A potent oxidizer used as fuel in rockets and as an anaesthetic during surgery."
	reagent_state = LIQUID
	metabolization_rate = 1.5 * REAGENTS_METABOLISM
	color = COLOR_GRAY
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "sweetness"

/datum/reagent/nitrous_oxide/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	if(exposed_obj && reac_volume)
		exposed_obj.atmos_spawn_air("[GAS_N2O]=[reac_volume / 5];TEMP=[holder ? holder.chem_temp : T20C]")

/datum/reagent/nitrous_oxide/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(istype(exposed_turf))
		exposed_turf.atmos_spawn_air("[GAS_N2O]=[reac_volume / 5];TEMP=[holder ? holder.chem_temp : T20C]")

/datum/reagent/nitrous_oxide/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(methods & VAPOR)
		// apply 2 seconds of drowsiness per unit applied, with a min duration of 4 seconds
		var/drowsiness_to_apply = max(round(reac_volume, 1) * 2 SECONDS, 4 SECONDS)
		exposed_mob.adjust_drowsiness(drowsiness_to_apply)

/////////////////////////Colorful Powder////////////////////////////
//For colouring in /proc/mix_color_from_reagents

/datum/reagent/colorful_reagent/powder
	name = "Mundane Powder" //the name's a bit similar to the name of colorful reagent, but hey, they're practically the same chem anyway
	description = "A powder that is used for coloring things."
	reagent_state = SOLID
	color = COLOR_WHITE
	color_intensity = 50
	taste_description = "the back of class"

	var/colorname = "none"

/datum/reagent/colorful_reagent/powder/New()
	if(colorname == "none")
		description = "A rather mundane-looking powder. It doesn't look like it'd color much of anything."
	else if(colorname == "invisible")
		description = "An invisible powder. Unfortunately, since it's invisible, it doesn't look like it'd color much of anything."
	else
		description = "\An [colorname] powder, used for coloring things [colorname]."

/datum/reagent/colorful_reagent/powder/red
	name = "Red Dye Powder"
	colorname = "red"
	color = "#DA0000" // red
	random_color_list = list("#FC7474")

/datum/reagent/colorful_reagent/powder/orange
	name = "Orange Dye Powder"
	colorname = "orange"
	color = "#FF9300" // orange
	random_color_list = list("#FF9300")

/datum/reagent/colorful_reagent/powder/yellow
	name = "Yellow Dye Powder"
	colorname = "yellow"
	color = "#FFF200" // yellow
	random_color_list = list("#FFF200")

/datum/reagent/colorful_reagent/powder/green
	name = "Green Dye Powder"
	colorname = "green"
	color = "#A8E61D" // green
	random_color_list = list("#A8E61D")

/datum/reagent/colorful_reagent/powder/blue
	name = "Blue Dye Powder"
	colorname = "blue"
	color = "#00B7EF" // blue
	random_color_list = list("#00B7EF")

/datum/reagent/colorful_reagent/powder/purple
	name = "Purple Dye Powder"
	colorname = "purple"
	color = "#DA00FF" // purple
	random_color_list = list("#BD8FC4")

/datum/reagent/colorful_reagent/powder/invisible
	name = "Invisible Dye Powder"
	colorname = "invisible"
	color = "#FFFFFF00" // white + no alpha
	random_color_list = list(null)	//because using the powder color turns things invisible

/datum/reagent/colorful_reagent/powder/black
	name = "Black Dye Powder"
	colorname = "black"
	color = "#1C1C1C" // not quite black
	random_color_list = list("#404040")

/datum/reagent/colorful_reagent/powder/white
	name = "White Dye Powder"
	colorname = "white"
	color = COLOR_WHITE
	random_color_list = list(COLOR_WHITE) //doesn't actually change appearance at all

/* used by crayons, can't color living things but still used for stuff like food recipes */

/datum/reagent/colorful_reagent/powder/red/crayon
	name = "Red Crayon Powder"
	randomized_spawns = NONE
	can_colour_mobs = FALSE

/datum/reagent/colorful_reagent/powder/orange/crayon
	name = "Orange Crayon Powder"
	randomized_spawns = NONE
	can_colour_mobs = FALSE

/datum/reagent/colorful_reagent/powder/yellow/crayon
	name = "Yellow Crayon Powder"
	randomized_spawns = NONE
	can_colour_mobs = FALSE

/datum/reagent/colorful_reagent/powder/green/crayon
	name = "Green Crayon Powder"
	randomized_spawns = NONE
	can_colour_mobs = FALSE

/datum/reagent/colorful_reagent/powder/blue/crayon
	name = "Blue Crayon Powder"
	randomized_spawns = NONE
	can_colour_mobs = FALSE

/datum/reagent/colorful_reagent/powder/purple/crayon
	name = "Purple Crayon Powder"
	randomized_spawns = NONE
	can_colour_mobs = FALSE

//datum/reagent/colorful_reagent/powder/invisible/crayon

/datum/reagent/colorful_reagent/powder/black/crayon
	name = "Black Crayon Powder"
	randomized_spawns = NONE
	can_colour_mobs = FALSE

/datum/reagent/colorful_reagent/powder/white/crayon
	name = "White Crayon Powder"
	randomized_spawns = NONE
	can_colour_mobs = FALSE

//////////////////////////////////Hydroponics stuff///////////////////////////////

/datum/reagent/plantnutriment
	name = "Generic nutriment"
	description = "Some kind of nutriment. You can't really tell what it is. You should probably report it, along with how you obtained it."
	color = COLOR_BLACK
	var/tox_prob = 0
	taste_description = "plant food"

/datum/reagent/plantnutriment/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(DT_PROB(tox_prob, delta_time))
		if(affected_mob.adjustToxLoss(1, updating_health = FALSE, required_biotype = affected_biotype))
			return UPDATE_MOB_HEALTH

/datum/reagent/plantnutriment/eznutriment
	name = "E-Z-Nutrient"
	description = "Cheap and extremely common type of plant nutriment."
	color = "#376400" // RBG: 50, 100, 0
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	tox_prob = 5

/datum/reagent/plantnutriment/left4zednutriment
	name = "Left 4 Zed"
	description = "Unstable nutriment that makes plants mutate more often than usual."
	color = "#1A1E4D" // RBG: 26, 30, 77
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	tox_prob = 13

/datum/reagent/plantnutriment/robustharvestnutriment
	name = "Robust Harvest"
	description = "Very potent nutriment that prevents plants from mutating."
	color = "#9D9D00" // RBG: 157, 157, 0
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	tox_prob = 8

/datum/reagent/plantnutriment/slimenutriment
	name = "Living Fertiliser"
	description = "A viscous fluid that clings to living tissue and speeds up growth, in exchange for yield."
	color = "#6ed8db"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	tox_prob = 17

// GOON OTHERS

/datum/reagent/oil
	name = "Oil"
	description = "Burns in a small smoky fire, mostly used to get Ash."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "oil"
	process_flags = ORGANIC | SYNTHETIC
	default_container = /obj/effect/decal/cleanable/oil

/datum/reagent/stable_plasma
	name = "Stable Plasma"
	description = "Non-flammable plasma locked into a liquid form that cannot ignite or become gaseous/solid."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "bitterness"
	taste_mult = 1.5
	process_flags = ORGANIC | SYNTHETIC

/datum/reagent/stable_plasma/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	affected_mob.adjustPlasma(10 * REM * delta_time)

/datum/reagent/iodine
	name = "Iodine"
	description = "Commonly added to table salt as a nutrient. On its own it tastes far less pleasing."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "metal"

/datum/reagent/carpet
	name = "Carpet"
	description = "For those that need a more creative way to roll out a red carpet."
	reagent_state = LIQUID
	color = "#771100" //The color of the average carpet! Carpets are brown, not pink!
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED //Way too many of these to be fair to the bartender!
	taste_description = "carpet" // Your tongue feels furry.
	var/carpet_type = /turf/open/floor/carpet

/datum/reagent/carpet/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(isplatingturf(exposed_turf) || istype(exposed_turf, /turf/open/floor/iron))
		var/turf/open/floor/floor = exposed_turf
		floor.place_on_top(carpet_type, flags = CHANGETURF_INHERIT_AIR)

/datum/reagent/carpet/black
	name = "Black Carpet"
	description = "The carpet also comes in... BLAPCK" //yes, the typo is intentional
	color = "#1E1E1E"
	taste_description = "licorice"
	carpet_type = /turf/open/floor/carpet/black

/datum/reagent/carpet/blue
	name = "Blue Carpet"
	description = "For those that really need to chill out for a while."
	color = "#0000DC"
	taste_description = "frozen carpet"
	carpet_type = /turf/open/floor/carpet/blue

/datum/reagent/carpet/cyan
	name = "Cyan Carpet"
	description = "For those that need a throwback to the years of using poison as a construction material. Smells like asbestos."
	color = "#00B4FF"
	taste_description = "asbestos"
	carpet_type = /turf/open/floor/carpet/cyan

/datum/reagent/carpet/green
	name = "Green Carpet"
	description = "For those that need the perfect flourish for your green eggs and ham."
	color = "#A8E61D"
	taste_description = "Green" //the caps is intentional
	carpet_type = /turf/open/floor/carpet/green

/datum/reagent/carpet/orange
	name = "Orange Carpet"
	description = "For those that prefer a healthy carpet to go along with their healthy diet."
	color = "#E78108"
	taste_description = "orange juice"
	carpet_type = /turf/open/floor/carpet/orange

/datum/reagent/carpet/purple
	name = "Purple Carpet"
	description = "For those that need to waste copious amounts of healing jelly in order to look fancy."
	color = "#91D865"
	taste_description = "jelly"
	carpet_type = /turf/open/floor/carpet/purple

/datum/reagent/carpet/red
	name = "Red Carpet"
	description = "For those that need an even redder carpet."
	color = "#731008"
	taste_description = "blood and gibs"
	carpet_type = /turf/open/floor/carpet/red

/datum/reagent/carpet/royal
	name = "Royal Carpet?"
	description = "For those that break the game and need to make an issue report."

/datum/reagent/carpet/royal/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	switch(affected_mob.mind?.assigned_role)
		if(JOB_NAME_CHIEFMEDICALOFFICER, JOB_NAME_CAPTAIN, JOB_NAME_CHIEFENGINEER, JOB_NAME_RESEARCHDIRECTOR, JOB_NAME_HEADOFPERSONNEL)
			if(DT_PROB(5, delta_time))
				to_chat(affected_mob, "You feel like royalty.")
			if(DT_PROB(2.5, delta_time))
				affected_mob.say(pick("Peasants..", "This carpet is worth more than your contracts!", "I could fire you at any time..."), forced = "royal carpet")
		if("Quartermaster")
			if(DT_PROB(8, delta_time))
				to_chat(affected_mob, "You feel like an impostor...")

/datum/reagent/carpet/royal/black
	name = "Royal Black Carpet"
	description = "For those that feel the need to show off their timewasting skills."
	color = COLOR_BLACK
	taste_description = "royalty"
	carpet_type = /turf/open/floor/carpet/royalblack

/datum/reagent/carpet/royal/blue
	name = "Royal Blue Carpet"
	description = "For those that feel the need to show off their timewasting skills.. in BLUE."
	color = "#5A64C8"
	taste_description = "blueyalty" //also intentional
	carpet_type = /turf/open/floor/carpet/royalblue

/datum/reagent/bromine
	name = "Bromine"
	description = "A brownish liquid that's highly reactive. Useful for stopping free radicals, but not intended for human consumption."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_BASIC_ELEMENT
	taste_description = "chemicals"

/datum/reagent/phenol
	name = "Phenol"
	description = "An aromatic ring of carbon with a hydroxyl group. A useful precursor to some medicines, but has no healing properties on its own."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_BOTANY
	taste_description = "acid"

/datum/reagent/ash
	name = "Ash"
	description = "Phoenixes supposedly rise from this, but you've never seen it."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_BOTANY
	taste_description = "ash"
	default_container = /obj/effect/decal/cleanable/ash

/datum/reagent/acetone
	name = "Acetone"
	description = "A slick liquid with carcinogenic properties. Has a multitude of mundane uses in everyday life."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_BOTANY
	taste_description = "acid"

/datum/reagent/colorful_reagent
	name = "Colorful Reagent"
	description = "Thoroughly sample the rainbow."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "rainbows"

	var/list/random_color_list = list("#00aedb","#a200ff","#f47835","#d41243","#d11141","#00b159","#00aedb","#f37735","#ffc425","#008744","#0057e7","#d62d20","#ffa700")
	var/can_colour_mobs = TRUE

/datum/reagent/colorful_reagent/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(can_colour_mobs)
		affected_mob.add_atom_colour(pick(random_color_list), WASHABLE_COLOUR_PRIORITY)

/// Colors anything it touches a random color.
/datum/reagent/colorful_reagent/expose_atom(atom/exposed_atom, reac_volume)
	. = ..()
	if(can_colour_mobs)
		exposed_atom.add_atom_colour(pick(random_color_list), WASHABLE_COLOUR_PRIORITY)

/datum/reagent/hair_dye
	name = "Quantum Hair Dye"
	description = "Has a high chance of making you look like a mad scientist."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	var/list/potential_colors = list("#00aadd","#aa00ff","#ff7733","#dd1144","#dd1144","#00bb55","#00aadd","#ff7733","#ffcc22","#008844","#0055ee","#dd2222","#ffaa00") // fucking hair code
	taste_description = "sourness"

/datum/reagent/hair_dye/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if((methods & (TOUCH|VAPOR)) && ishuman(exposed_mob))
		var/mob/living/carbon/human/exposed_human = exposed_mob
		exposed_human.set_facial_haircolor(pick(potential_colors), update = FALSE)
		exposed_human.set_haircolor(pick(potential_colors), update = TRUE)

/datum/reagent/barbers_aid
	name = "Barber's Aid"
	description = "A solution to hair loss across the world."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_GOAL_BOTANIST_HARVEST
	taste_description = "sourness"

/datum/reagent/barbers_aid/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if((methods & (TOUCH|VAPOR)) && ishuman(exposed_mob))
		var/mob/living/carbon/human/exposed_human = exposed_mob
		var/datum/sprite_accessory/hair/picked_hair = GLOB.hairstyles_list[pick(GLOB.hairstyles_list)]
		var/datum/sprite_accessory/facial_hair/picked_beard = GLOB.facial_hairstyles_list[pick(GLOB.facial_hairstyles_list)]
		exposed_human.set_facial_hairstyle(picked_beard.name, update = FALSE)
		exposed_human.set_hairstyle(picked_hair.name, update = TRUE)

/datum/reagent/concentrated_barbers_aid
	name = "Concentrated Barber's Aid"
	description = "A concentrated solution to hair loss across the world."
	reagent_state = LIQUID
	color = "#C8A5DC"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BOTANIST_HARVEST
	taste_description = "sourness"

/datum/reagent/concentrated_barbers_aid/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if((methods & (TOUCH|VAPOR)) && ishuman(exposed_mob))
		var/mob/living/carbon/human/exposed_human = exposed_mob
		exposed_human.set_facial_hairstyle("Beard (Very Long)", update = FALSE)
		exposed_human.set_hairstyle("Very Long Hair", update = TRUE)

/datum/reagent/concentrated_barbers_aid/on_mob_life(mob/living/carbon/affected_mob, seconds_per_tick, metabolization_ratio)
	. = ..()
	if(current_cycle > 21)
		if(!ishuman(affected_mob))
			return
		var/mob/living/carbon/human/human_mob = affected_mob
		var/obj/item/bodypart/head/head = human_mob.get_bodypart(BODY_ZONE_HEAD)
		if(!head || (head.head_flags & HEAD_HAIR))
			return
		head.head_flags |= HEAD_HAIR
		to_chat(affected_mob, span_notice("Your scalp mutates, a full head of hair sprouting from it."))
		human_mob.update_body_parts()

/datum/reagent/barbers_afro_mania
	name = "Barber's Afro Mania"
	description = "Unleash the funk within you."
	reagent_state = LIQUID
	color = "#FF8800"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "funky sugar"

/datum/reagent/barbers_afro_mania/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if((methods & (TOUCH|VAPOR)) && ishuman(exposed_mob))
		var/mob/living/carbon/human/exposed_human = exposed_mob
		exposed_human.set_hairstyle("Afro (Large)", update = TRUE)

/datum/reagent/barbers_shaving_aid
	name = "Barber's Shaving Aid"
	description = "It seems I messed up. Time to go bald."
	reagent_state = LIQUID
	color = "#C0FFAB"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "hairloss"

/datum/reagent/barbers_shaving_aid/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if((methods & (TOUCH|VAPOR)) && ishuman(exposed_mob))
		var/mob/living/carbon/human/exposed_human = exposed_mob
		exposed_human.set_facial_hairstyle("Shaved", update = FALSE)
		exposed_human.set_hairstyle("Bald 2", update = TRUE)

/datum/reagent/saltpetre
	name = "Saltpetre"
	description = "A fairly innocuous chemical which can be used to improve the potency of various plant species."
	reagent_state = LIQUID
	color = "#60A584" // rgb: 96, 165, 132
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BARTENDER_SERVING
	taste_description = "cool salt"

/datum/reagent/lye
	name = "Lye"
	description = "Also known as sodium hydroxide. As a profession, making this is somewhat underwhelming."
	reagent_state = LIQUID
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	color = "#FFFFD6" // very very light yellow
	taste_description = "acid"

/datum/reagent/drying_agent
	name = "Drying agent"
	description = "A desiccant. Can be used to dry things."
	reagent_state = LIQUID
	color = "#A70FFF"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "dryness"

/datum/reagent/drying_agent/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(!isopenturf(exposed_turf))
		return

	var/turf/open/open_turf = exposed_turf
	open_turf.MakeDry(ALL, TRUE, reac_volume * 5 SECONDS)

/datum/reagent/drying_agent/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	if(exposed_obj.type == /obj/item/clothing/shoes/galoshes)
		new /obj/item/clothing/shoes/galoshes/dry(get_turf(exposed_obj))
		qdel(exposed_obj)

// Bee chemicals

/datum/reagent/royal_bee_jelly
	name = "Royal Bee Jelly"
	description = "Royal Bee Jelly, if injected into a Queen Space Bee said bee will split into two bees."
	color = "#00ff80"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "strange honey"

/datum/reagent/royal_bee_jelly/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(DT_PROB(1, delta_time))
		affected_mob.say(pick("Bzzz...", "BZZ BZZ","Bzzzzzzzzzzz..."), forced = "royal bee jelly")

//Misc reagents

/datum/reagent/romerol
	name = "Romerol"
	// the REAL zombie powder
	description = "Romerol is a highly experimental bioterror agent \
		which causes dormant nodules to be etched into the grey matter of \
		the subject. These nodules only become active upon death of the \
		host, upon which, the secondary structures activate and take control \
		of the host body."
	color = "#123524" // RGB (18, 53, 36)
	randomized_spawns = CHEMICAL_RNG_FUN // romerol zombie outbreak from a maint pill? how can this go not fun.
	metabolization_rate = INFINITY
	taste_description = "brains"

/datum/reagent/romerol/expose_mob(mob/living/carbon/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(!exposed_mob.get_organ_slot(ORGAN_SLOT_ZOMBIE))
		var/obj/item/organ/zombie_infection/infection = new()
		infection.Insert(exposed_mob)

/datum/reagent/magillitis
	name = "Magillitis"
	description = "An experimental serum which causes rapid muscular growth in Hominidae. Side-affects may include hypertrichosis, violent outbursts, and an unending affinity for bananas."
	reagent_state = LIQUID
	color = "#00f041"
	randomized_spawns = CHEMICAL_RNG_FUN

/datum/reagent/magillitis/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if((ismonkey(affected_mob) || ishuman(affected_mob)) && current_cycle >= 10)
		affected_mob.gorillize()

/datum/reagent/growthserum
	name = "Growth Serum"
	description = "A commercial chemical designed to help older men in the bedroom."//not really it just makes you a giant
	color = COLOR_RED
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_GOAL_BOTANIST_HARVEST
	taste_description = "bitterness" // apparently what viagra tastes like

	var/current_size = RESIZE_DEFAULT_SIZE

/datum/reagent/growthserum/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	var/newsize = current_size
	switch(volume)
		if(0 to 9)
			newsize = RESIZE_DEFAULT_SIZE
		if(10 to 29)
			newsize = 1.25 * RESIZE_DEFAULT_SIZE
		if(30 to 49)
			newsize = 1.5 * RESIZE_DEFAULT_SIZE
		if(50 to 99)
			newsize = 2 * RESIZE_DEFAULT_SIZE
		if(100 to 199)
			newsize = 2.5 * RESIZE_DEFAULT_SIZE
		if(200 to INFINITY)
			newsize = 3.5 * RESIZE_DEFAULT_SIZE

	affected_mob.update_transform(newsize/current_size)
	current_size = newsize
	return ..()

/datum/reagent/growthserum/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.update_transform(RESIZE_DEFAULT_SIZE / current_size)
	current_size = RESIZE_DEFAULT_SIZE

/datum/reagent/plastic_polymers
	name = "Plastic Polymers"
	description = "The petroleum-based components of plastic."
	color = "#f7eded"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	taste_description = "plastic"

/datum/reagent/glitter
	name = "light pink glitter"
	description = "light pink sparkles that get everywhere."
	color = COLOR_WHITE //base colour of decal is light pink
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_BOTANY
	taste_description = "plastic"
	reagent_state = SOLID

	var/glitter_type = /obj/effect/decal/cleanable/glitter

/datum/reagent/glitter/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(!istype(exposed_turf))
		return
	new glitter_type(exposed_turf)

/datum/reagent/glitter/pink
	name = "Pink Glitter"
	description = "Pink sparkles that get everywhere."
	color = "#ff8080" //A light pink color
	glitter_type = /obj/effect/decal/cleanable/glitter/pink

/datum/reagent/glitter/white
	name = "White Glitter"
	description = "White sparkles that get everywhere."
	glitter_type = /obj/effect/decal/cleanable/glitter/white

/datum/reagent/glitter/blue
	name = "Blue Glitter"
	description = "Blue sparkles that get everywhere."
	color = "#4040FF" //A blueish color
	glitter_type = /obj/effect/decal/cleanable/glitter/blue

/datum/reagent/glitter/confetti
	name = "Confetti"
	description = "Tiny plastic flakes that are impossible to sweep up."
	color = "#7dd87b"
	glitter_type = /obj/effect/decal/cleanable/confetti

/datum/reagent/pax
	name = "Pax"
	description = "A colorless liquid that suppresses violent urges in its subjects."
	color = "#AAAAAA55"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY | CHEMICAL_GOAL_BOTANIST_HARVEST
	taste_description = "water"
	metabolization_rate = 0.25 * REAGENTS_METABOLISM
	metabolized_traits = list(TRAIT_PACIFISM)

/datum/reagent/pax/peaceborg
	name = "Synthpax"
	description = "A colorless liquid that suppresses violent urges in its subjects. Cheaper to synthesize than normal Pax, but wears off faster."
	randomized_spawns = NONE
	metabolization_rate = 1.5 * REAGENTS_METABOLISM

/datum/reagent/peaceborg
	abstract_type = /datum/reagent/peaceborg

/datum/reagent/peaceborg/confuse
	name = "Dizzying Solution"
	description = "Makes the target off balance and dizzy."
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	metabolization_rate = 1.5 * REAGENTS_METABOLISM
	taste_description = "dizziness"

/datum/reagent/peaceborg/confuse/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	affected_mob.adjust_confusion_up_to(3 SECONDS * REM * delta_time, 5 SECONDS)
	affected_mob.adjust_dizzy_up_to(6 SECONDS * REM * delta_time, 12 SECONDS)
	if(DT_PROB(10, delta_time))
		to_chat(affected_mob, "You feel confused and disorientated.")

/datum/reagent/peaceborg/inabizine
	name = "Inabizine"
	description = "Induces muscle relaxation, which makes holding objects and standing difficult."
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	metabolization_rate = 1.5 * REAGENTS_METABOLISM
	taste_description = "relaxing"

/datum/reagent/peaceborg/inabizine/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(DT_PROB(17, delta_time))
		affected_mob.Stun(20, 0)
		affected_mob.set_eye_blur_if_lower(10 SECONDS)
	if(DT_PROB(17, delta_time))
		affected_mob.Knockdown(2 SECONDS)
	if(DT_PROB(10, delta_time))
		to_chat(affected_mob, "Your muscles relax...")

/datum/reagent/peaceborg/tire
	name = "Tiring Solution"
	description = "An very mild stamina toxin that wears out the target. Completely harmless."
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	metabolization_rate = 1.5 * REAGENTS_METABOLISM
	taste_description = "tiredness"

/datum/reagent/peaceborg/tire/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	var/stun_threshold = affected_mob.stamina.maximum * STAMINA_STUN_THRESHOLD_MODIFIER
	var/drain = min(35 * REM * delta_time, affected_mob.stamina.current - stun_threshold)
	if(drain > 0)
		affected_mob.stamina.adjust(-drain)
	if(DT_PROB(16, delta_time))
		to_chat(affected_mob, "You should sit down and take a rest...")

/datum/reagent/tranquility
	name = "Tranquility"
	description = "A highly mutative liquid of unknown origin."
	color = "#9A6750" //RGB: 154, 103, 80
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN
	taste_description = "inner peace"
	penetrates_skin = NONE
	var/datum/disease/transformation/gondola_disease = /datum/disease/transformation/gondola

/datum/reagent/tranquility/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume, show_message = 1, touch_protection = 0)
	. = ..()
	if((methods & (PATCH|INGEST|INJECT)) || ((methods & VAPOR) && prob(min(reac_volume, 100) * (1 - touch_protection))))
		exposed_mob.ForceContractDisease(new gondola_disease, FALSE, TRUE)

/datum/reagent/liquidadamantine
	name = "Liquid Adamantine"
	description = "A legengary lifegiving metal liquified."
	color = "#10cca6" //RGB: 16, 204, 166
	taste_description = "lifegiiving metal"

/datum/reagent/spider_extract
	name = "Spider Extract"
	description = "A highly specialized extract coming from the Australicus sector, used to create broodmother spiders."
	color = "#ED2939"
	randomized_spawns = CHEMICAL_RNG_FUN
	taste_description = "upside down"

// unholy water, but for heretics.
// why couldn't they have both just used the same reagent?
// who knows.
// maybe nar'sie is considered to be too "mainstream" of a god to worship in the heretic community.
/datum/reagent/eldritch
	name = "Eldritch Essence"
	description = "A strange liquid that defies the laws of physics. \
		It re-energizes and heals those who can see beyond this fragile reality, \
		but is incredibly harmful to the closed-minded. It metabolizes very quickly."
	taste_description = "Ag'hsj'saje'sh"
	self_consuming = TRUE
	color = "#1f8016"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	metabolization_rate = 2.5 * REAGENTS_METABOLISM //0.5u/second

/datum/reagent/eldritch/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	var/need_mob_update = FALSE
	if(IS_HERETIC_OR_MONSTER(affected_mob))
		affected_mob.adjust_drowsiness(-10 * REM * delta_time)
		affected_mob.AdjustAllImmobility(-40 * REM * delta_time)
		affected_mob.stamina.adjust(10 * REM * delta_time)
		need_mob_update += affected_mob.adjustToxLoss(-2 * REM * delta_time, updating_health = FALSE, forced = TRUE)
		need_mob_update += affected_mob.adjustOxyLoss(-2 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustBruteLoss(-2 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustFireLoss(-2 * REM * delta_time, updating_health = FALSE)
		if(affected_mob.blood_volume < BLOOD_VOLUME_NORMAL)
			affected_mob.blood_volume += 3 * REM * delta_time
	else
		need_mob_update = affected_mob.adjustOrganLoss(ORGAN_SLOT_BRAIN, 3 * REM * delta_time, 150)
		need_mob_update += affected_mob.adjustToxLoss(2 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustFireLoss(2 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustOxyLoss(2 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustBruteLoss(2 * REM * delta_time, updating_health = FALSE)
	if(need_mob_update)
		return UPDATE_MOB_HEALTH

/datum/reagent/consumable/ratlight
	name = "Ratvarian Light"
	description = "A special concoction said to have been blessed by an ancient god. Makes the consumer glow with literal enlightenment."
	color = "#B5A642"
	chemical_flags = REAGENT_CAN_BE_SYNTHESIZED
	randomized_spawns = CHEMICAL_RNG_GENERAL | CHEMICAL_RNG_FUN | CHEMICAL_RNG_BOTANY
	taste_description = "enlightenment"
	metabolization_rate = 0.8 * REAGENTS_METABOLISM
	var/datum/language_holder/prev_language

/datum/reagent/consumable/ratlight/expose_mob(mob/living/exposed_mob)
	. = ..()
	exposed_mob.set_light(2)

/datum/reagent/consumable/ratlight/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	if(DT_PROB(5, delta_time))
		playsound(affected_mob, 'sound/magic/clockwork/scripture_tier_up.ogg', 50, TRUE)

/datum/reagent/consumable/ratlight/on_mob_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.add_blocked_language(subtypesof(/datum/language/) - /datum/language/ratvar, LANGUAGE_REAGENT)
	affected_mob.grant_language(/datum/language/ratvar, source = LANGUAGE_REAGENT)

/datum/reagent/consumable/ratlight/on_mob_end_metabolize(mob/living/carbon/affected_mob)
	. = ..()
	affected_mob.remove_blocked_language(subtypesof(/datum/language/), LANGUAGE_REAGENT)
	affected_mob.remove_language(/datum/language/ratvar, source = LANGUAGE_REAGENT)
	affected_mob.set_light(-1)

/datum/reagent/helgrasp
	name = "Helgrasp"
	description = "This rare and forbidden concoction is thought to bring you closer to the grasp of the Norse goddess Hel."
	metabolization_rate = 1*REM //This is fast
	//Compensates for delta_time lag by spawning multiple hands at the end
	var/lag_remainder = 0
	//Keeps track of the hand timer so we can cleanup on removal
	var/list/timer_ids

//Warns you about the impending hands
/datum/reagent/helgrasp/on_mob_add(mob/living/carbon/affected_mob, amount)
	. = ..()
	to_chat(affected_mob, span_hierophant("You hear laughter as malevolent hands apparate before you, eager to drag you down to hell...! Look out!"))
	playsound(affected_mob, 'sound/misc/ahaha.ogg', 80, TRUE, -1) //Very obvious tell so people can be ready

//Sends hands after you for your hubris
/*
How it works:
Standard delta_time for a reagent is 2s - and volume consumption is equal to the volume * delta_time.
In this chem, I want to consume 0.5u for 1 hand created (since 1*REM is 0.5) so on a single tick I create a hand and set up a callback for another one in 1s from now. But since delta time can vary, I want to be able to create more hands for when the delay is longer.
Initally I round delta_time to the nearest whole number, and take the part that I am rounding down from (i.e. the decimal numbers) and keep track of them. If the decimilised numbers go over 1, then the number is reduced down and an extra hand is created that tick.
Then I attempt to calculate the how many hands to created based off the current delta_time, since I can't know the delay to the next one it assumes the next will be in 2s.
I take the 2s interval period and divide it by the number of hands I want to make (i.e. the current delta_time) and I keep track of how many hands I'm creating (since I always create one on a tick, then I start at 1 hand). For each hand I then use this time value multiplied by the number of hands. Since we're spawning one now, and it checks to see if hands is less than, but not less than or equal to, delta_time, no hands will be created on the next expected tick.
Basically, we fill the time between now and 2s from now with hands based off the current lag.
*/
/datum/reagent/helgrasp/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	spawn_hands(affected_mob)
	lag_remainder += delta_time - floor(delta_time)
	delta_time = floor(delta_time)
	if(lag_remainder >= 1)
		delta_time += 1
		lag_remainder -= 1
	var/hands = 1
	var/time = 2 / delta_time
	while(hands < delta_time) //we already made a hand now so start from 1
		LAZYADD(timer_ids, addtimer(CALLBACK(src, PROC_REF(spawn_hands), affected_mob), (time*hands) SECONDS, TIMER_STOPPABLE)) //keep track of all the timers we set up
		hands += time

/datum/reagent/helgrasp/proc/spawn_hands(mob/living/carbon/affected_mob)
	if(!affected_mob && iscarbon(holder.my_atom))//Catch timer
		affected_mob = holder.my_atom
	//Adapted from the end of the curse - but lasts a short time
	var/grab_dir = turn(affected_mob.dir, pick(-90, 90, 180, 180)) //grab them from a random direction other than the one faced, favoring grabbing from behind
	var/turf/spawn_turf = get_ranged_target_turf(affected_mob, grab_dir, 8)//Larger range so you have more time to dodge
	if(!spawn_turf)
		return
	new/obj/effect/temp_visual/dir_setting/curse/grasp_portal(spawn_turf, affected_mob.dir)
	playsound(spawn_turf, 'sound/effects/curse2.ogg', 80, TRUE, -1)
	var/obj/projectile/curse_hand/hel/hand = new (spawn_turf)
	hand.preparePixelProjectile(affected_mob, spawn_turf)
	if(QDELETED(hand)) //safety check if above fails - above has a stack trace if it does fail
		return
	hand.fire()

//At the end, we clear up any loose hanging timers just in case and spawn any remaining lag_remaining hands all at once.
/datum/reagent/helgrasp/on_mob_delete(mob/living/carbon/affected_mob)
	. = ..()
	var/hands = 0
	while(lag_remainder > hands)
		spawn_hands(affected_mob)
		hands++
	for(var/id in timer_ids) // So that we can be certain that all timers are deleted at the end.
		deltimer(id)
	timer_ids.Cut()

/datum/reagent/helgrasp/heretic
	name = "Grasp of the Mansus"
	description = "The Hand of the Mansus is at your neck."
	metabolization_rate = 1 * REM

/datum/reagent/eldritchkiss
	name = "Eldritch Kiss"
	description = "The lingering touch of eldritch hands pulses through your veins."
	process_flags = ORGANIC | SYNTHETIC //i think this is how this works
	self_consuming = TRUE //not having a liver will not deny the fairness of the elder gods

/datum/reagent/eldritchkiss/on_mob_life(mob/living/carbon/affected_mob, delta_time, times_fired)
	. = ..()
	affected_mob.losebreath = 0

	if(affected_mob.health <= 20)
		var/need_mob_update
		need_mob_update = affected_mob.adjustToxLoss(-4 * REM * delta_time, updating_health = FALSE, forced = TRUE) // forced makes it heal toxinlovers
		need_mob_update += affected_mob.adjustBruteLoss(-4 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustFireLoss(-4 * REM * delta_time, updating_health = FALSE)
		need_mob_update += affected_mob.adjustOxyLoss(-5 * REM * delta_time, updating_health = FALSE)
		if(need_mob_update)
			return UPDATE_MOB_HEALTH

/datum/reagent/ants
	name = "Ants"
	description = "A sample of a lost breed of Space Ants (formicidae bastardium tyrannus), they are well-known for ravaging the living shit out of pretty much anything."
	reagent_state = SOLID
	color = "#993333"
	taste_mult = 1.3
	taste_description = "tiny legs scuttling down the back of your throat."
	metabolization_rate = 5 * REAGENTS_METABOLISM //1u per second
	/// How much damage the ants are going to be doing (rises with each tick the ants are in someone's body)
	var/ant_damage = 0 // Not actual damage, only way to check how long they were inside
	/// Tells the debuff how many ants we are being covered with.
	var/amount_left = 0
	/// List of possible common statements to scream when eating ants
	var/static/list/ant_screams = list(
		"THEY'RE UNDER MY SKIN!!",
		"GET THEM OUT OF ME!!",
		"HOLY HELL THEY BURN!!",
		"MY GOD THEY'RE INSIDE ME!!",
		"GET THEM OUT!!",
	)

/datum/glass_style/drinking_glass/ants
	required_drink_type = /datum/reagent/ants
	name = "glass of ants"
	desc = "Bottoms up...?"

/datum/reagent/ants/on_mob_life(mob/living/carbon/victim, delta_time)
	. = ..()
	ant_damage++
	if(ant_damage < 5) // Makes ant food a little more appetizing, since you won't be screaming as much.
		return
	if(DT_PROB(5, delta_time))
		if(DT_PROB(5, delta_time)) //Super rare statement
			victim.say("AUGH NO NOT THE ANTS! NOT THE ANTS! AAAAUUGH THEY'RE IN MY EYES! MY EYES! AUUGH!!", forced = /datum/reagent/ants)
		else
			victim.say(pick(ant_screams), forced = /datum/reagent/ants)
	if(DT_PROB(15, delta_time))
		victim.emote("scream")
	if(DT_PROB(2, delta_time)) // Stuns, but purges ants.
		victim.vomit(VOMIT_CATEGORY_DEFAULT, lost_nutrition = rand(5,10), purge_ratio = 1)

/datum/reagent/ants/on_mob_end_metabolize(mob/living/living_anthill)
	. = ..()
	ant_damage = 0
	to_chat(living_anthill, span_notice("You feel like the last of the ants are out of your system."))

/datum/reagent/ants/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume)
	. = ..()
	if(!iscarbon(exposed_mob) || (methods & (INGEST|INJECT)))
		return
	if(methods & (PATCH|TOUCH|VAPOR))
		amount_left = round(reac_volume,0.1)
		exposed_mob.apply_status_effect(/datum/status_effect/ants, amount_left)

/datum/reagent/ants/expose_obj(obj/exposed_obj, reac_volume)
	. = ..()
	var/turf/open/my_turf = exposed_obj.loc // No dumping ants on an object in a storage slot
	if(!istype(my_turf)) //Are we actually in an open turf?
		return
	var/static/list/accepted_types = typecacheof(list(
		/obj/machinery/atmospherics,
		/obj/structure/cable,
		/obj/structure/disposalpipe,
	))
	if(!accepted_types[exposed_obj.type]) // Bypasses pipes, vents, and cables to let people create ant mounds on top easily.
		return
	expose_turf(my_turf, reac_volume)

/datum/reagent/ants/expose_turf(turf/exposed_turf, reac_volume)
	. = ..()
	if(!istype(exposed_turf) || isspaceturf(exposed_turf)) // Is the turf valid
		return
	if((reac_volume <= 10)) // Makes sure people don't duplicate ants.
		return

	var/obj/effect/decal/cleanable/ants/pests = exposed_turf.spawn_unique_cleanable(/obj/effect/decal/cleanable/ants)
	if(QDELETED(pests))
		return

	pests.decal_reagent = type
	var/rounded_volume = round(reac_volume, 1)
	pests.reagent_amount = rounded_volume
	if(pests.lazy_init_reagents()) // Decal already has reagents inited, add instead
		pests.reagents.maximum_volume = min(pests.reagents.maximum_volume + rounded_volume, 300) // Increase reagent holder volume up to a max of 300
	pests.update_ant_damage()

/datum/reagent/cellulose
	name = "Cellulose Fibers"
	description = "A crystaline polydextrose polymer, plants swear by this stuff."
	reagent_state = SOLID
	color = "#E6E6DA"
	taste_mult = 0
