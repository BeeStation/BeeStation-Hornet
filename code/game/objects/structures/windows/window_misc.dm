/// ANY other type of window thats... not the default one!

/obj/structure/window/reinforced
	name = "reinforced window"
	desc = "A window that is reinforced with iron rod matrix."
	icon_state = "rwindow"
	reinf = TRUE
	heat_resistance = 1600
	armor_type = /datum/armor/glass_window_reinforced
	max_integrity = 100
	explosion_block = 1
	glass_type = /obj/item/stack/sheet/rglass
	rad_insulation = RAD_HEAVY_INSULATION
	ricochet_chance_mod = 0.8

/obj/structure/window/reinforced/tinted
	name = "tinted window"
	icon_state = "twindow" //what what, hon hon
	opacity = TRUE

/obj/structure/window/plasma
	name = "plasma window"
	desc = "A window made out of a plasma-silicate alloy. It looks insanely tough to break and burn through."
	icon_state = "plasmawindow"
	plasma_made = TRUE
	heat_resistance = 25000
	armor_type = /datum/armor/plasma_window
	max_integrity = 300
	glass_type = /obj/item/stack/sheet/plasmaglass
	rad_insulation = RAD_NO_INSULATION

/obj/structure/window/plasma/Initialize(mapload)
	. = ..()
	RemoveElement(/datum/element/atmos_sensitive)

/obj/structure/window/reinforced/plasma
	name = "reinforced plasma window"
	desc = "A window made out of a plasma-silicate alloy and an iron rod matrix. It looks hopelessly tough to break and is most likely nigh fireproof."
	icon_state = "plasmarwindow"
	plasma_made = TRUE
	heat_resistance = 50000
	armor_type = /datum/armor/plasma_window_reinforced
	max_integrity = 500
	explosion_block = 2
	glass_type = /obj/item/stack/sheet/plasmarglass

/obj/structure/window/depleteduranium
	name = "depleted uranium window"
	desc = "A window made out of depleted uranium. It looks perfect for radiation shielding!"
	icon_state = "duwindow"
	reinf = TRUE
	heat_resistance = 50000
	armor_type = /datum/armor/depleted_uranium_window
	max_integrity = 500
	explosion_block = 2
	glass_type = /obj/item/stack/sheet/mineral/uranium
	rad_insulation = RAD_FULL_INSULATION

/obj/structure/window/reinforced/survival_pod
	name = "pod window"
	desc = "A window that is reinforced with iron rod matrix."
	icon = 'icons/obj/lavaland/survival_pod.dmi'
	icon_state = "pwindow"

/obj/structure/window/bronze
	name = "brass window"
	desc = "A paper-thin pane of translucent yet reinforced brass. Nevermind, this is just weak bronze!"
	icon = 'icons/obj/smooth_structures/windows/clockwork_window.dmi'
	icon_state = "clockwork_window_single"
	glass_type = /obj/item/stack/sheet/bronze

/obj/structure/window/reinforced/clockwork
	name = "brass window"
	desc = "A paper-thin pane of translucent yet reinforced brass."
	icon = 'icons/obj/smooth_structures/windows/clockwork_window.dmi'
	icon_state = "clockwork_window_single"
	resistance_flags = FIRE_PROOF | ACID_PROOF
	max_integrity = 80
	armor_type = /datum/armor/reinforced_clockwork
	explosion_block = 2 //fancy AND hard to destroy. the most useful combination.
	decon_speed = 40
	glass_type = /obj/item/stack/sheet/brass
	glass_amount = 1
	reinf = FALSE
	var/made_glow = FALSE

/obj/structure/window/reinforced/clockwork/spawnDebris(location)
	. = list()
	var/gearcount = fulltile ? 4 : 2
	for(var/i in 1 to gearcount)
		. += new /obj/item/clockwork/alloy_shards/medium/gear_bit(location)

/obj/structure/window/reinforced/clockwork/setDir(direct)
	if(!made_glow)
		var/obj/effect/E = new /obj/effect/temp_visual/ratvar/window/single(get_turf(src))
		E.setDir(direct)
		made_glow = TRUE
	..()

/obj/structure/window/reinforced/clockwork/narsie_act()
	take_damage(rand(25, 75), BRUTE)
	if(!QDELETED(src))
		var/previouscolor = color
		color = "#960000"
		animate(src, color = previouscolor, time = 8)
		addtimer(CALLBACK(src, TYPE_PROC_REF(/atom, update_atom_colour)), 8)

