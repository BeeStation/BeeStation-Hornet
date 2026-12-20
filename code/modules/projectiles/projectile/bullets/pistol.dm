// 9mm (Stechkin APS)

/obj/projectile/bullet/c9mm
	name = "9mm bullet"
	damage = 20
	embed_type = /datum/embedding/bullet/c9mm

/datum/embedding/bullet/c9mm
	embed_chance = 15
	fall_chance = 3
	jostle_chance = 4
	ignore_throwspeed_threshold = TRUE
	pain_stam_pct = 0.4
	pain_mult = 5
	jostle_pain_mult = 6
	rip_time = 1 SECONDS

/obj/projectile/bullet/c9mm_ap
	shrapnel_type = null
	embed_type = null
	name = "9mm armor-piercing bullet"
	damage = 15
	armour_penetration = 40

/obj/projectile/bullet/incendiary/c9mm
	name = "9mm incendiary bullet"
	damage = 10
	fire_stacks = 1

/obj/projectile/bullet/c9mm_hp
	name = "9mm hollow-point bullet"
	damage = 25
	armour_penetration = 30


// 10mm (Stechkin)

/obj/projectile/bullet/c10mm
	name = "10mm bullet"
	damage = 30

/obj/projectile/bullet/c10mm/improv
	name = "10mm bullet"
	damage = 27

/obj/projectile/bullet/c10mm_ap
	shrapnel_type = null
	embed_type = null
	name = "10mm armor-piercing bullet"
	damage = 27
	armour_penetration = 40

/obj/projectile/bullet/c10mm_hp
	name = "10mm hollow-point bullet"
	damage = 40
	armour_penetration = -50

/obj/projectile/bullet/incendiary/c10mm
	name = "10mm incendiary bullet"
	damage = 15
	fire_stacks = 2

// x200law (Secoff, NT proprietary)

/obj/projectile/bullet/x200law
	name = "x200 LAW bullet"
	damage = 22
	armour_penetration = -100
	bleed_force = BLEED_CUT
