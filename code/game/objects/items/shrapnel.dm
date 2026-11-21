/obj/item/shrapnel // frag grenades
	name = "shrapnel shard"
	custom_materials = list(/datum/material/iron=50)
	weak_against_armour = TRUE
	icon = 'icons/obj/shards.dmi'
	icon_state = "large"
	w_class = WEIGHT_CLASS_TINY
	item_flags = DROPDEL | ISWEAPON

/obj/item/shrapnel/stingball // stingbang grenades
	name = "stingball"
	icon_state = "tiny"
	sharpness = NONE

/obj/item/shrapnel/bullet // bullets
	name = "bullet"
	icon = 'icons/obj/ammo.dmi'
	icon_state = "s-casing"
	item_flags = NONE
	//Percent chance for bullets that embed to have the DROPDEL flag set on Initialize. There's an insane ammount of clutter otherwise.
	var/vanish_chance = 45 //Lower = More likely to remain after falling out/failing to embed

/obj/item/shrapnel/bullet/Initialize(mapload)
	. = ..()

	if(prob(vanish_chance)) //See if a bullet will remain after falling out/failing to embed
		item_flags = DROPDEL
		return
	RegisterSignals(src, list(COMSIG_ITEM_FAILED_EMBED, COMSIG_ITEM_UNEMBEDDED), PROC_REF(on_embed_ended))

/// Leftover bullets shouldn't be thrown into people. The embedding datum is still mid-proc here, so drop it next tick
/obj/item/shrapnel/bullet/proc/on_embed_ended(datum/source)
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, PROC_REF(set_embed), null), 1)

/obj/item/shrapnel/bullet/shotgun/glass // Improvised glasspack shell
	name = "glass shard"
	vanish_chance = 75

/obj/projectile/bullet/shrapnel
	name = "flying shrapnel shard"
	damage = 14
	range = 20
	weak_against_armour = TRUE
	dismemberment = 5
	ricochets_max = 2
	ricochet_chance = 70
	shrapnel_type = /obj/item/shrapnel
	ricochet_incidence_leeway = 60
	hit_stunned_targets = TRUE
	bleed_force = BLEED_SURFACE
	//wound_bonus = 30
	embed_type = /datum/embedding/shrapnel

/datum/embedding/shrapnel
	embed_chance = 70
	ignore_throwspeed_threshold = TRUE
	fall_chance = 1
	stealthy_embed = TRUE

/obj/projectile/bullet/shrapnel/mega
	name = "flying shrapnel hunk"
	range = 45
	dismemberment = 15
	ricochets_max = 6
	ricochet_chance = 130
	ricochet_incidence_leeway = 0
	ricochet_decay_chance = 0.9
	bleed_force = BLEED_CUT

/obj/projectile/bullet/pellet/stingball
	name = "stingball pellet"
	damage = 3
	stamina = 8
	ricochets_max = 4
	ricochet_chance = 66
	ricochet_decay_chance = 1
	ricochet_decay_damage = 0.9
	ricochet_auto_aim_angle = 10
	ricochet_auto_aim_range = 2
	ricochet_incidence_leeway = 0
	embed_falloff_tile = -2
	shrapnel_type = /obj/item/shrapnel/stingball
	embed_type = /datum/embedding/stingball

/datum/embedding/stingball
	embed_chance = 55
	fall_chance = 2
	jostle_chance = 7
	ignore_throwspeed_threshold = TRUE
	pain_stam_pct = 0.7
	pain_mult = 3
	jostle_pain_mult = 3
	rip_time = 1.5 SECONDS

/obj/projectile/bullet/pellet/stingball/mega
	name = "megastingball pellet"
	ricochets_max = 6
	ricochet_chance = 110

/obj/projectile/bullet/pellet/stingball/on_ricochet(atom/A)
	hit_stunned_targets = TRUE // ducking will save you from the first wave, but not the rebounds
