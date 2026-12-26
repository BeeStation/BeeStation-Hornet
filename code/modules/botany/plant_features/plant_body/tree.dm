/*
	Tree
*/
/datum/plant_feature/body/tree
	species_name = "humilis arbor"
	name = "tree"
	icon_state = "tree"
	growth_prefix = "tree"
	growth_stages = 4
	overlay_positions = list(list(16, 30), list(9, 26), list(22, 24), list(15, 22), list(11, 17), list(21, 16))
	yields = PLANT_BODY_YIELD_LARGE
	yield_cooldown_time = PLANT_BODY_YIELD_TIME_MEDIUM
	max_harvest = PLANT_BODY_HARVEST_MEDIUM
	growth_time = PLANT_BODY_GROWTH_SLOW
	mutations = list(/datum/plant_feature/body/tree/mini, /datum/plant_feature/body/tree/birch, /datum/plant_feature/body/tree/cherry)
	///What colour are our leaves for the growth transitions
	var/particle_leaf_colour = "#64A344"

/datum/plant_feature/body/tree/growth_step(step)
	. = ..()
	if(step > 2)
		playsound(parent.plant_item, 'sound/effects/rustle.ogg', 30, TRUE)
		var/obj/emitter/confetti/leaves/particles = parent.plant_item.add_emitter(/obj/emitter/confetti/leaves, "leaves", 10, lifespan = 20)
		particles.set_colour(particle_leaf_colour)
	parent.plant_item.add_emitter(/obj/emitter/plant_dust, "dust", 10, lifespan = 20)

/datum/plant_feature/body/tree/apple
	name = "apple tree"

/datum/plant_feature/body/tree/orange
	name = "orange tree"
	icon_state = "tree_2"

/*
	Birch
*/
/datum/plant_feature/body/tree/birch
	name = "birch tree"
	icon_state = "birch"
	growth_prefix = "birch"
	overlay_positions = list(list(7, 30), list(13, 25), list(23, 23), list(28, 19), list(13, 15))
	mutations = list(/datum/plant_feature/body/tree/mini)
	particle_leaf_colour = "#ffbb00"
	trait_power = 1.3

/*
	Cherry
*/
/datum/plant_feature/body/tree/cherry
	name = "cherry tree"
	icon_state = "cherry"
	growth_prefix = "cherry"
	overlay_positions = list(list(7, 30), list(13, 25), list(23, 23), list(28, 19), list(13, 15))
	mutations = list(/datum/plant_feature/body/tree/mini)
	particle_leaf_colour = "#ffacf1"
	trait_power = 1.3

/*
	Mini
*/
/datum/plant_feature/body/tree/mini
	species_name = "infantem arbor"
	name = "fruit tree"
	icon_state = "bush"
	growth_stages = 3
	growth_time = PLANT_BODY_GROWTH_MEDIUM
	overlay_positions = list(list(17, 23), list(11, 20), list(23, 15), list(11, 13))
	mutations = list(/datum/plant_feature/body/tree/sparse)

/datum/plant_feature/body/tree/mini/cherry
	name = "cherry tree"

/datum/plant_feature/body/tree/mini/cocoa
	name = "cocoa tree"

/datum/plant_feature/body/tree/mini/lemon
	name = "lemon tree"

/datum/plant_feature/body/tree/mini/lime
	name = "lime tree"

/*
	Sparse
*/
/datum/plant_feature/body/tree/sparse
	species_name = "arbor sparsa"
	name = "sparse tree"
	icon_state = "menace"
	growth_prefix = "birch"
	growth_stages = 3
	overlay_positions = list()
	mutations = list(/datum/plant_feature/body/tree/gum)
	trait_power = 1.3

/*
	Gum
*/
/datum/plant_feature/body/tree/gum
	species_name = "ignis arbor"
	name = "gum tree"
	icon_state = "gum"
	wither_state = "menace"
	growth_prefix = "birch"
	growth_stages = 3
	overlay_positions = list(list(19, 12), list(9, 23), list(3, 21), list(10, 30), list(15, 27), list(21, 28), list(27, 30))
	mutations = list(/datum/plant_feature/body/tree/palm)
	trait_power = 2

/*
	Palm
*/
/datum/plant_feature/body/tree/palm
	species_name = "litus arbore"
	name = "palm tree"
	icon = 'icons/obj/hydroponics/features/body_tall.dmi'
	icon_state = "palm"
	overlay_positions = list(list(14, 28), list(19, 26))
	mutations = list(/datum/plant_feature/body/tree/jolly)
	trait_power = 2

/datum/plant_feature/body/tree/palm/banana
	name = "banana palm"

/datum/plant_feature/body/tree/palm/coconut
	name = "coconut palm"

/*
	Jolly fur
*/
/datum/plant_feature/body/tree/jolly
	species_name = "gaudium pinus"
	name = "pine tree"
	icon = 'icons/obj/hydroponics/features/body_tall.dmi'
	icon_state = "jolly"
	growth_prefix = "jolly"
	overlay_positions = list(list(17, 17), list(16, 22), list(15, 26), list(18, 30), list(16, 34), list(18, 38), list(17, 45), list(19, 52), list(11, 50), list(10, 45), list(8, 39), list(6, 32), list(4, 26), list(2, 19),
	list(19, 50), list(20, 45), list(22, 39), list(24, 32), list(26, 26), list(28, 19))
	mutations = list(/datum/plant_feature/body/tree)
	trait_power = 3
