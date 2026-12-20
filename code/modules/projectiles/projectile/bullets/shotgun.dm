/obj/projectile/bullet/shotgun_slug
	name = "12g shotgun slug"
	damage = 35 // single slug, high damage, low armour penetration, 3 slugs to crit unarmoured
	armour_penetration = 25

/obj/projectile/bullet/shotgun_gold
	name = "golden shotgun slug"
	damage = 28
	armour_penetration = 20

/obj/projectile/bullet/shotgun_bronze
	name = "bronze shotgun slug"
	damage = 5
	paralyze = 10
	stamina = 15
	stutter = 5
	armour_penetration = -15

/obj/projectile/bullet/shotgun_honk
	embed_type = null
	name = "honk shotgun slug"
	icon_state = "banana"
	damage = 1 // 1 damage because comedy.
	knockdown = 100
	armour_penetration = -5
	bleed_force = 0

/obj/projectile/bullet/shotgun_beanbag
	embed_type = null
	name = "beanbag slug"
	damage = 5
	disorient_length = 2 SECONDS
	disorient_damage = 60
	disorient_status_length = 4 SECONDS
	jitter = 5
	armour_penetration = -10
	bleed_force = BLEED_TINY

/obj/projectile/bullet/incendiary/shotgun
	name = "incendiary slug"
	damage = 15

/obj/projectile/bullet/incendiary/shotgun/dragonsbreath
	name = "dragonsbreath pellet"
	damage = 4

/obj/projectile/bullet/shotgun_stunslug
	embed_type = null
	name = "stunslug"
	damage = 5
	paralyze = 25
	stamina = 25
	stutter = 5
	jitter = 5
	range = 8
	icon_state = "spark"
	color = COLOR_YELLOW

/obj/projectile/bullet/pellet
	damage_falloff_tile = -0.75
	ricochets_max = 1
	ricochet_chance = 50
	ricochet_decay_chance = 0.9
	bleed_force = BLEED_SCRATCH

/obj/projectile/bullet/pellet/shotgun_buckshot/armour_piercing
	embed_type = null
	name = "armour-piercing buckshot pellet"
	damage = 6
	damage_falloff_tile = -0.5
	armour_penetration = 60

/obj/projectile/bullet/pellet/shotgun_buckshot // Seperated to AP and normal buckshot
	name = "buckshot pellet"
	damage = 8
	damage_falloff_tile = -0.5
	armour_penetration = 20

// Disorient pellets keep flying once their damage is gone, so they can't use damage_falloff_tile

/obj/projectile/bullet/pellet/shotgun_rubbershot
	name = "rubbershot pellet"
	damage = 3
	damage_falloff_tile = 0
	embed_type = null
	disorient_length = 0.5 SECONDS
	disorient_damage = 12
	disorient_status_length = 4 SECONDS
	disorient_stack_status = FALSE
	ricochets_max = 2
	ricochet_chance = 80
	ricochet_incidence_leeway = 60
	ricochet_decay_chance = 0.75
	armour_penetration = -15
	bleed_force = BLEED_TINY

/obj/projectile/bullet/pellet/shotgun_rubbershot/Range()
	..()
	// The damage wears off first, then the disorient
	if(damage > 0)
		damage = max(damage - 0.5, 0)
	else if(disorient_damage > 0)
		disorient_damage -= 0.5

/obj/projectile/bullet/pellet/shotgun_incapacitate
	name = "incapacitating pellet"
	damage = 4
	damage_falloff_tile = 0
	embed_type = null
	disorient_length = 0.5 SECONDS
	disorient_damage = 15
	disorient_status_length = 4 SECONDS
	disorient_stack_status = FALSE

/obj/projectile/bullet/pellet/shotgun_incapacitate/Range()
	..()
	if(damage > 0)
		damage = max(damage - 0.75, 0)
	if(disorient_damage > 0)
		disorient_damage -= 0.5

/obj/projectile/bullet/pellet/shotgun_metal
	damage = 8
	range = 6
	ricochets_max = 0
	shrapnel_type = /obj/item/shrapnel/bullet/shotgun

/obj/projectile/bullet/pellet/shotgun_glass
	damage_falloff_tile = -0.5
	damage = 6
	range = 8
	ricochets_max = 0
	shrapnel_type = /obj/item/shrapnel/bullet/shotgun/glass
	embed_type = /datum/embedding/glass_shrapnel

/datum/embedding/glass_shrapnel
	embed_chance = 60
	fall_chance = 2
	jostle_chance = 10
	ignore_throwspeed_threshold = TRUE
	pain_stam_pct = 0.3
	pain_mult = 2
	jostle_pain_mult = 3
	rip_time = 0.8 SECONDS

/obj/projectile/bullet/pellet/shotgun_glass/Initialize(mapload)
	. = ..()

	if(prob(20)) //Each 'pellet' has a 20 percent chance to not shrapnel/attempt embedding
		set_embed(null)

// Mech Scattershot

/obj/projectile/bullet/scattershot
	damage = 18
	bleed_force = BLEED_SURFACE

//Breaching Ammo

/obj/projectile/bullet/shotgun_breaching
	name = "12g breaching round"
	desc = "A breaching round designed to destroy minor objects and windows with only a few shots, but is ineffective against other targets."
	hitsound = 'sound/weapons/sonic_jackhammer.ogg'
	damage = 10 //does shit damage to everything except doors and windows
	bleed_force = BLEED_SURFACE

/obj/projectile/bullet/shotgun_breaching/on_hit(atom/target)
	if(isstructure(target) || ismachinery(target))
		damage = 500
	if (isturf(target))
		damage = 150 // 3 shots for normal walls 8 for rwalls
	..()
