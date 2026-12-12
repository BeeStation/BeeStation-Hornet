/mob/living/simple_animal/hostile/netherworld
	name = "creature"
	desc = "A sanity-destroying otherthing from the netherworld."
	icon_state = "otherthing"
	icon_living = "otherthing"
	icon_dead = "otherthing-dead"
	health = 80
	maxHealth = 80
	obj_damage = 100
	melee_damage = 35
	attack_verb_continuous = "slashes"
	attack_verb_simple = "slash"
	attack_sound = 'sound/weapons/bladeslice.ogg'
	attack_vis_effect = ATTACK_EFFECT_SLASH // I always thought they bit. Guess I was wrong.
	speak_emote = list("screams")
	gold_core_spawnable = HOSTILE_SPAWN
	atmos_requirements = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_tox" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	minbodytemp = 0
	faction = list(FACTION_NETHER)
	hardattacks = TRUE
	discovery_points = TECHWEB_TIER_2_POINTS

/mob/living/simple_animal/hostile/netherworld/migo
	name = "mi-go"
	desc = "A pinkish, fungoid crustacean-like creature with numerous pairs of clawed appendages and a head covered with waving antennae."
	speak_emote = list(
		"screams",
		"clicks",
		"chitters",
		"barks",
		"moans",
		"growls",
		"meows",
		"reverberates",
		"roars",
		"squeaks",
		"rattles",
		"exclaims",
		"yells",
		"remarks",
		"mumbles",
		"jabbers",
		"stutters",
		"seethes"
	)
	icon_state = "mi-go"
	icon_living = "mi-go"
	icon_dead = "mi-go-dead"
	attack_verb_continuous = "lacerates"
	attack_verb_simple = "lacerate"
	speed = -0.5
	var/static/list/migo_sounds
	death_message = "wails as its form turns into a pulpy mush."
	death_sound = 'sound/mobs/non-humanoids/hiss/hiss6.ogg'

/mob/living/simple_animal/hostile/netherworld/migo/Initialize(mapload)
	. = ..()
	migo_sounds = list(
		'sound/items/bubblewrap.ogg',
		'sound/items/change_jaws.ogg',
		'sound/items/crowbar.ogg',
		'sound/items/drink.ogg',
		'sound/items/deconstruct.ogg',
		'sound/items/carhorn.ogg',
		'sound/items/change_drill.ogg',
		'sound/items/dodgeball.ogg',
		'sound/items/eatfood.ogg',
		'sound/items/megaphone.ogg',
		'sound/items/screwdriver.ogg',
		'sound/items/weeoo1.ogg',
		'sound/items/wirecutter.ogg',
		'sound/items/welder.ogg',
		'sound/items/zip.ogg',
		'sound/items/rped.ogg',
		'sound/items/ratchet.ogg',
		'sound/items/polaroid1.ogg',
		'sound/items/pshoom.ogg',
		'sound/items/airhorn.ogg',
		'sound/items/geiger/high1.ogg',
		'sound/items/geiger/high2.ogg',
		'sound/mobs/non-humanoids/beepsky/creep.ogg',
		'sound/mobs/non-humanoids/beepsky/iamthelaw.ogg',
		'sound/mobs/non-humanoids/ed209/ed209_20sec.ogg',
		'sound/mobs/non-humanoids/hiss/hiss3.ogg',
		'sound/mobs/non-humanoids/hiss/hiss6.ogg',
		'sound/mobs/non-humanoids/medbot/patchedup.ogg',
		'sound/mobs/non-humanoids/medbot/feelbetter.ogg',
		'sound/mobs/humanoids/human/manlaugh1.ogg',
		'sound/mobs/humanoids/human/womanlaugh.ogg',
		'sound/weapons/sear.ogg',
		'sound/effects/antag/clockcultalr.ogg',
		'sound/effects/antag/ling_aler.ogg',
		'sound/effects/antag/tatoralert.ogg',
		'sound/effects/antag/monkey.ogg',
		'sound/mecha/nominal.ogg',
		'sound/mecha/weapdestr.ogg',
		'sound/mecha/critdestr.ogg',
		'sound/mecha/imag_enh.ogg',
		'sound/effects/adminhelp.ogg',
		'sound/effects/alert.ogg',
		'sound/effects/attackblob.ogg',
		'sound/effects/bamf.ogg',
		'sound/effects/blobattack.ogg',
		'sound/effects/break_stone.ogg',
		'sound/effects/bubbles.ogg',
		'sound/effects/bubbles2.ogg',
		'sound/effects/clang.ogg',
		'sound/effects/clockcult_gateway_disrupted.ogg',
		'sound/effects/footstep/clownstep2.ogg',
		'sound/effects/curse1.ogg',
		'sound/effects/dimensional_rend.ogg',
		'sound/effects/doorcreaky.ogg',
		'sound/effects/empulse.ogg',
		'sound/effects/explosion/explosion_distant.ogg',
		'sound/effects/explosion/explosionfar.ogg',
		'sound/effects/explosion/explosion1.ogg',
		'sound/effects/grillehit.ogg',
		'sound/effects/genetics.ogg',
		'sound/effects/heart_beat.ogg',
		'sound/effects/hyperspace_begin.ogg',
		'sound/effects/hyperspace_end.ogg',
		'sound/effects/his_grace_awaken.ogg',
		'sound/effects/pai_boot.ogg',
		'sound/effects/phasein.ogg',
		'sound/effects/picaxe1.ogg',
		'sound/effects/ratvar_reveal.ogg',
		'sound/effects/sparks/sparks1.ogg',
		'sound/effects/smoke.ogg',
		'sound/effects/splat.ogg',
		'sound/effects/snap.ogg',
		'sound/effects/tendril_destroyed.ogg',
		'sound/effects/supermatter.ogg',
		'sound/effects/desecration/desecration-01.ogg',
		'sound/effects/desecration/desecration-02.ogg',
		'sound/effects/desecration/desecration-03.ogg',
		'sound/misc/bloblarm.ogg',
		'sound/misc/airraid.ogg',
		'sound/misc/bang.ogg',
		'sound/misc/highlander.ogg',
		'sound/misc/interference.ogg',
		'sound/misc/notice1.ogg',
		'sound/misc/notice2.ogg',
		'sound/misc/sadtrombone.ogg',
		'sound/misc/slip.ogg',
		'sound/misc/splort.ogg',
		'sound/weapons/armbomb.ogg',
		'sound/weapons/beam_sniper.ogg',
		'sound/weapons/chainsaw_hit.ogg',
		'sound/weapons/emitter.ogg',
		'sound/weapons/emitter2.ogg',
		'sound/weapons/blade1.ogg',
		'sound/weapons/bladeslice.ogg',
		'sound/weapons/blastcannon.ogg',
		'sound/weapons/blaster.ogg',
		'sound/weapons/bulletflyby3.ogg',
		'sound/weapons/circsawhit.ogg',
		'sound/weapons/cqchit2.ogg',
		'sound/weapons/drill.ogg',
		'sound/weapons/genhit1.ogg',
		'sound/weapons/handcuffs.ogg',
		'sound/weapons/homerun.ogg',
		'sound/weapons/kinetic_accel.ogg',
		'sound/machines/clockcult/steam_whoosh.ogg',
		'sound/machines/fryer/deep_fryer_emerge.ogg',
		'sound/machines/airlock.ogg',
		'sound/machines/airlock_alien_prying.ogg',
		'sound/machines/airlockclose.ogg',
		'sound/machines/airlockforced.ogg',
		'sound/machines/airlockopen.ogg',
		'sound/machines/alarm.ogg',
		'sound/machines/blender.ogg',
		'sound/machines/boltsdown.ogg',
		'sound/machines/boltsup.ogg',
		'sound/machines/buzz-sigh.ogg',
		'sound/machines/buzz-two.ogg',
		'sound/machines/chime.ogg',
		'sound/machines/cryo_warning.ogg',
		'sound/machines/defib_charge.ogg',
		'sound/machines/defib_failed.ogg',
		'sound/machines/defib_ready.ogg',
		'sound/machines/defib_zap.ogg',
		'sound/machines/deniedbeep.ogg',
		'sound/machines/ding.ogg',
		'sound/machines/disposalflush.ogg',
		'sound/machines/door_close.ogg',
		'sound/machines/door_open.ogg',
		'sound/machines/engine_alert1.ogg',
		'sound/machines/engine_alert2.ogg',
		'sound/machines/hiss.ogg',
		'sound/machines/honkbot_evil_laugh.ogg',
		'sound/machines/juicer.ogg',
		'sound/machines/ping.ogg',
		'sound/ambience/misc/signal.ogg',
		'sound/machines/synth_no.ogg',
		'sound/machines/synth_yes.ogg',
		'sound/machines/terminal/terminal_alert.ogg',
		'sound/machines/triple_beep.ogg',
		'sound/machines/twobeep.ogg',
		'sound/machines/ventcrawl.ogg',
		'sound/machines/warning-buzzer.ogg',
		'sound/ai/default/outbreak5.ogg',
		'sound/ai/default/outbreak7.ogg',
		'sound/ai/default/poweroff.ogg',
		'sound/ai/default/radiation.ogg',
		'sound/ai/default/shuttlecalled.ogg',
		'sound/ai/default/shuttledock.ogg',
		'sound/ai/default/shuttlerecalled.ogg',
		'sound/ai/default/aimalf.ogg'
	) //hahahaha fuck you code divers // No, fuck you cunt!

/mob/living/simple_animal/hostile/netherworld/migo/send_speech(message_raw, message_range, obj/source, bubble_type, list/spans, datum/language/message_language, list/message_mods, forced)
	. = ..()
	if(stat != CONSCIOUS)
		return
	playsound(src, pick(migo_sounds), 50, TRUE)

/mob/living/simple_animal/hostile/netherworld/migo/Life(delta_time = SSMOBS_DT, times_fired)
	..()
	if(stat)
		return
	if(DT_PROB(5, delta_time))
		var/chosen_sound = pick(migo_sounds)
		playsound(src, chosen_sound, 50, TRUE)

/mob/living/simple_animal/hostile/netherworld/blankbody
	name = "blank body"
	desc = "This looks human enough, but its flesh has an ashy texture, and it's face is featureless save an eerie smile."
	icon_state = "blank-body"
	icon_living = "blank-body"
	icon_dead = "blank-dead"
	gold_core_spawnable = NO_SPAWN
	health = 100
	maxHealth = 100
	melee_damage = 10
	attack_verb_continuous = "punches"
	attack_verb_simple = "punch"
	death_message = "falls apart into a fine dust."

/obj/structure/spawner/nether
	name = "netherworld link"
	desc = null //see examine()
	icon_state = "nether"
	max_integrity = 50
	spawn_time = 600 //1 minute
	max_mobs = 15
	icon = 'icons/mob/nest.dmi'
	spawn_text = "crawls through"
	mob_types = list(/mob/living/simple_animal/hostile/netherworld/migo, /mob/living/simple_animal/hostile/netherworld, /mob/living/simple_animal/hostile/netherworld/blankbody)
	faction = list(FACTION_NETHER)

/obj/structure/spawner/nether/Initialize(mapload)
	.=..()
	START_PROCESSING(SSprocessing, src)

/obj/structure/spawner/nether/examine(mob/user)
	. = ..()
	if(isskeleton(user) || iszombie(user))
		. += "A direct link to another dimension full of creatures very happy to see you. [span_nicegreen("You can see your house from here!")]"
	else
		. += "A direct link to another dimension full of creatures not very happy to see you. [span_warning("Entering the link would be a very bad idea.")]"

/obj/structure/spawner/nether/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(isskeleton(user) || iszombie(user))
		to_chat(user, span_notice("You don't feel like going home yet..."))
	else
		user.visible_message(span_warning("[user] is violently pulled into the link!"), \
							span_userdanger("Touching the portal, you are quickly pulled through into a world of unimaginable horror!"))
		contents.Add(user)

/obj/structure/spawner/nether/process(delta_time)
	for(var/mob/living/M in contents)
		if(M)
			playsound(src, 'sound/magic/demon_consume.ogg', 50, 1)
			M.adjustBruteLoss(60 * delta_time)
			new /obj/effect/gibspawner/generic(get_turf(M), M)
			if(M.stat == DEAD)
				var/mob/living/simple_animal/hostile/netherworld/blankbody/blank
				blank = new(loc)
				blank.name = "[M]"
				blank.desc = "It's [M], but [M.p_their()] flesh has an ashy texture, and [M.p_their()] face is featureless save an eerie smile."
				src.visible_message(span_warning("[M] reemerges from the link!"))
				qdel(M)
