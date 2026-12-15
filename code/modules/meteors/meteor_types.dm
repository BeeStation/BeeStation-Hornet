//Dust
/obj/effect/meteor/dust
	name = "space dust"
	icon_state = "dust"
	pass_flags = PASSTABLE | PASSGRILLE
	hits = 1
	hitpwr = 3
	meteorsound = 'sound/weapons/gun/smg/shot.ogg'
	meteordrop = list(/obj/item/stack/ore/glass)
	threat = 1

//Medium-sized
/obj/effect/meteor/medium
	name = "meteor"
	dropamt = 3
	threat = 5

/obj/effect/meteor/medium/meteor_effect()
	. = ..()
	explosion(src, heavy_impact_range = 1, light_impact_range = 2, flash_range = 3, adminlog = FALSE)

//Large-sized
/obj/effect/meteor/big
	name = "big meteor"
	icon_state = "large"
	hits = 6
	heavy = TRUE
	dropamt = 4
	threat = 10

/obj/effect/meteor/big/meteor_effect()
	. = ..()
	explosion(src, devastation_range = 1, heavy_impact_range = 2, light_impact_range = 3, flash_range = 4, adminlog = FALSE)

//Flaming meteor
/obj/effect/meteor/flaming
	name = "flaming meteor"
	icon_state = "flaming"
	hits = 5
	heavy = TRUE
	meteorsound = 'sound/effects/bamf.ogg'
	meteordrop = list(/obj/item/stack/ore/plasma)
	threat = 20
	signature = "thermal"

/obj/effect/meteor/flaming/meteor_effect()
	. = ..()
	explosion(src, devastation_range = 1, heavy_impact_range = 2, light_impact_range = 3, flash_range = 4, flame_range = 5, adminlog = FALSE)

//Radiation meteor
/obj/effect/meteor/irradiated
	name = "glowing meteor"
	icon_state = "glowing"
	heavy = TRUE
	meteordrop = list(/obj/item/stack/ore/uranium)
	threat = 15
	signature = "radiation"

/obj/effect/meteor/irradiated/meteor_effect()
	. = ..()
	explosion(src, heavy_impact_range = 1, light_impact_range = 3, flash_range = 6, adminlog = FALSE)
	for(var/turf/open/floor/surviving_ground in RANGE_TURFS(2, get_turf(src)))
		if(prob(70))
			new /obj/effect/decal/cleanable/greenglow/radioactive(surviving_ground)

//Cluster meteor
/obj/effect/meteor/cluster
	name = "cluster meteor"
	desc = "A cluster of densely packed rocks, with a volatile core. You should probably get out of the way."
	icon_state = "sharp"
	hits = 9
	heavy = TRUE
	meteorsound = 'sound/effects/break_stone.ogg'
	threat = 25
	signature = "ordnance"
	///Number of fragmentation meteors to be spawned
	var/cluster_count = 8

/obj/effect/meteor/cluster/meteor_effect()
	. = ..()
	var/turf/start_turf = get_turf(src)
	for(var/i = 1 to cluster_count)
		var/turf/destination = spaceDebrisStartLoc(pick(GLOB.cardinals), z)
		new /obj/effect/meteor/cluster_fragment(start_turf, destination)

	explosion(src, heavy_impact_range = 2, light_impact_range = 3, flash_range = 4, adminlog = FALSE)

/obj/effect/meteor/cluster_fragment
	name = "cluster meteor fragment"
	desc = "A fast-moving fragment of exploded cluster-rock."
	icon_state = "dust"

//frozen carp "meteor"
/obj/effect/meteor/carp
	name = "frozen carp"
	icon_state = "carp"
	desc = "Am I glad he's frozen in there, and that we're out here."
	hits = 4
	meteorsound = 'sound/mobs/humanoids/ethereal/ethereal_revive_fail.ogg'
	meteordrop = list(/mob/living/simple_animal/hostile/carp)
	dropamt = 1
	threat = 5
	signature = "fishing and trawling"

/obj/effect/meteor/carp/Initialize(mapload)
	. = ..()
	if(prob(2))
		meteordrop = list(/mob/living/simple_animal/hostile/carp/megacarp) //hehe

//bluespace meteor
/obj/effect/meteor/bluespace
	name = "bluespace meteor"
	desc = "A large geode containing bluespace dust at its core, hurtling through space. That's the stuff the crew are here to research. How convenient for them."
	icon_state = "bluespace"
	dropamt = 3
	hits = 12
	meteordrop = list(/obj/item/stack/ore/bluespace_crystal)
	threat = 15
	signature = "bluespace flux"

/obj/effect/meteor/bluespace/Bump(atom/bumped_atom)
	. = ..()
	if(!QDELETED(src) && prob(35))
		do_teleport(src, get_turf(src), 6, asoundin = 'sound/effects/phasein.ogg', channel = TELEPORT_CHANNEL_BLUESPACE)

/obj/effect/meteor/banana
	name = "bananium meteor"
	desc = "Maybe it's a chunk blasted off of the legendary Clown Planet... How annoying."
	icon_state = "bananium"
	dropamt = 4
	hits = 175 //Honks everything, including space tiles. Depending on the angle/how much stuff it hits, there's a fair chance that it will spare the station from the actual explosion
	meteordrop = list(/obj/item/stack/ore/bananium)
	meteorsound = 'sound/items/bikehorn.ogg'
	threat = 15
	movement_type = PHASING
	signature = "comedy"

/obj/effect/meteor/banana/meteor_effect()
	. = ..()
	playsound(src, 'sound/items/airhorn.ogg', 100, TRUE, -1)
	var/turf/our_turf = get_turf(src)
	for(var/atom/movable/object in view(4, our_turf))
		if(iseffect(object) || istype(object, /atom/movable/lighting_object))
			continue
		var/turf/throwtarget = get_edge_target_turf(our_turf, get_dir(our_turf, get_step_away(object, our_turf)))
		object.safe_throw_at(throwtarget, 5, 1, force = MOVE_FORCE_STRONG)

/obj/effect/meteor/banana/ram_turf(turf/bumped)
	for(var/mob/living/slipped in get_turf(bumped))
		slipped.slip(10 SECONDS, slipped.loc, GALOSHES_DONT_HELP | SLIDE)
		slipped.visible_message(
			span_warning("[src] honks [slipped] to the floor!"),
			span_userdanger("[src] harmlessly passes through you, knocking you over."),
		)
	get_hit()

/obj/effect/meteor/emp
	name = "electromagnetically charged meteor"
	desc = "It radiates with captive energy, ready to be let loose upon the world."
	icon_state = "bluespace"
	hits = 6
	threat = 10
	signature = "electromagnetic interference"

/obj/effect/meteor/emp/Move(atom/newloc, direct, glide_size_override, update_dir)
	. = ..()
	if(.)
		new /obj/effect/temp_visual/impact_effect/ion(get_turf(src))

/obj/effect/meteor/emp/meteor_effect()
	. = ..()
	playsound(src, 'sound/weapons/zapbang.ogg', 100, TRUE, -1)
	empulse(src, 3, 8)

//Meaty Ore
/obj/effect/meteor/meaty
	name = "meaty ore"
	icon_state = "meateor"
	desc = "Just... don't think too hard about where this thing came from."
	hits = 2
	heavy = TRUE
	meteorsound = 'sound/effects/blobattack.ogg'
	meteordrop = list(/obj/item/food/meat/slab/human, /obj/item/organ/heart, /obj/item/organ/lungs, /obj/item/organ/appendix)
	threat = 2
	signature = "culinary material"

	var/meteor_gibs = /obj/effect/gibspawner/generic
	var/meteor_blood = /obj/effect/decal/cleanable/blood

/obj/effect/meteor/meaty/Initialize(mapload)
	. = ..()
	setup_extra_drops()

/obj/effect/meteor/meaty/proc/setup_extra_drops()
	meteordrop += pick(subtypesof(/obj/item/food/meat/slab/human/mutant))
	meteordrop += pick(typesof(/obj/item/organ/tongue))

/obj/effect/meteor/meaty/make_debris()
	. = ..()
	new meteor_gibs(get_turf(src))

/obj/effect/meteor/meaty/ram_turf(turf/T)
	if(!isspaceturf(T))
		new meteor_blood(T)

/obj/effect/meteor/meaty/Bump(atom/bumped_atom)
	EX_ACT(bumped_atom, hitpwr)
	get_hit()

//Meaty Ore Xeno edition
/obj/effect/meteor/meaty/xeno
	color = "#5EFF00"
	meteordrop = list(/obj/item/food/meat/slab/xeno, /obj/item/organ/tongue/alien)
	signature = "exotic culinary material"
	meteor_gibs = /obj/effect/gibspawner/xeno
	meteor_blood = /obj/effect/decal/cleanable/blood/xeno

/obj/effect/meteor/meaty/xeno/setup_extra_drops()
	meteordrop += subtypesof(/obj/item/organ/alien)

//Station buster Tunguska
/obj/effect/meteor/tunguska
	name = "tunguska meteor"
	icon_state = "flaming"
	desc = "Your life briefly passes before your eyes the moment you lay them on this monstrosity."
	hits = 30
	hitpwr = 1
	heavy = TRUE
	meteorsound = 'sound/effects/bamf.ogg'
	meteordrop = list(/obj/item/stack/ore/plasma)
	threat = 50

/obj/effect/meteor/tunguska/Move(atom/newloc, direct, glide_size_override, update_dir)
	. = ..()
	if(.)
		new /obj/effect/temp_visual/revenant(get_turf(src))

/obj/effect/meteor/tunguska/meteor_effect()
	. = ..()
	explosion(src, devastation_range = 5, heavy_impact_range = 10, light_impact_range = 15, flash_range = 20, adminlog = FALSE)

/obj/effect/meteor/tunguska/Bump(atom/bumped_atom)
	. = ..()
	if(prob(20))
		explosion(src, devastation_range = 2, heavy_impact_range = 4, light_impact_range = 6, flash_range = 8, adminlog = FALSE)

//////////////////////////
//Spookoween meteors
/////////////////////////

/obj/effect/meteor/pumpkin
	name = "PUMPKING"
	desc = "THE PUMPKING'S COMING!"
	icon_state = "spooky"
	hits = 10
	heavy = TRUE
	dropamt = 1
	meteorsound = /datum/sound_effect/hallucination_im_here
	meteordrop = list(/obj/item/clothing/head/utility/hardhat/pumpkinhead, /obj/item/food/grown/pumpkin)
	threat = 100
