/obj/projectile/bullet
	name = "bullet"
	icon_state = "bullet"
	damage = 60
	damage_type = BRUTE
	nodamage = FALSE
	armor_flag = BULLET
	hitsound_wall = /datum/sound_effect/ricochet
	impact_effect_type = /obj/effect/temp_visual/impact_effect
	bleed_force = BLEED_DEEP_WOUND
	shrapnel_type = /obj/item/shrapnel/bullet
	embed_type = /datum/embedding/bullet
	wound_bonus = 0
	wound_falloff_tile = -5
	embed_falloff_tile = -3

/datum/embedding/bullet
	embed_chance = 20
	fall_chance = 2
	jostle_chance = 0
	ignore_throwspeed_threshold = TRUE
	pain_stam_pct = 0.5
	pain_mult = 3
	rip_time = 1 SECONDS
	stealthy_embed = TRUE
