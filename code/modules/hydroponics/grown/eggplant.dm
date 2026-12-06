// Eggplant
/obj/item/food/grown/eggplant
	seed = /obj/item/plant_seeds/preset/eggplant
	name = "eggplant"
	desc = "Maybe there's a chicken inside?"
	icon_state = "eggplant"
	foodtypes = FRUIT
	wine_power = 20
	pickup_sound = /datum/sound_effect/cucumba_pickup
	drop_sound = /datum/sound_effect/cucumba_drop

// Egg-Plant
/obj/item/food/grown/shell/eggy
	name = "egg-plant"
	desc = "There MUST be a chicken inside."
	icon_state = "eggyplant"
	trash_type = /obj/item/food/egg
	foodtypes = MEAT
	distill_reagent = /datum/reagent/consumable/ethanol/eggnog
	discovery_points = TECHWEB_TIER_1_POINTS
