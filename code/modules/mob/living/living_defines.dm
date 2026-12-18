/mob/living
	abstract_type = /mob/living
	see_invisible = SEE_INVISIBLE_LIVING
	sight = 0
	see_in_dark = 2
	hud_possible = list(HEALTH_HUD,STATUS_HUD,NANITE_HUD,DIAG_NANITE_FULL_HUD)
	zmm_flags = ZMM_NO_CACHE_ROOT
	pressure_resistance = 10
	chat_color = "#CCCCCC"	//The say color of the mob, for when ID say isn't available (simplemobs that are not /mob/living/carbon/human)

	hud_type = /datum/hud/living
	interaction_flags_click = ALLOW_RESTING
	interaction_flags_mouse_drop = ALLOW_RESTING

	///Tracks the scale of the mob transformation matrix in relation to its identity. Use update_transform(resize) to change it.
	var/current_size = RESIZE_DEFAULT_SIZE
	///How the mob transformation matrix is scaled on init.
	var/initial_size = RESIZE_DEFAULT_SIZE

	var/lastattacker = null
	var/lastattackerckey = null

	//Health and life related vars
	var/maxHealth = 100 //Maximum health that should be possible.
	var/health = 100 //A mob's health

	///The holder for stamina handling
	var/datum/stamina_container/stamina

	// Damage related vars, NOTE: THESE SHOULD ONLY BE MODIFIED BY PROCS
	/// Brutal damage caused by brute force (punching, being clubbed by a toolbox ect... this also accounts for pressure damage)
	var/bruteloss = 0
	/// Oxygen depravation damage (no air in lungs)
	var/oxyloss = 0
	/// Toxic damage caused by being poisoned or radiated
	var/toxloss = 0
	/// Burn damage caused by being way too hot, too cold or burnt.
	var/fireloss = 0
	/// Damage caused by being cloned or ejected from the cloner early. slimes also deal cloneloss damage to victims
	var/cloneloss = 0

	/// The movement intent of the mob
	var/datum/move_intent/move_intent = /datum/move_intent/run
	/// Move intents this mob can use
	var/list/move_intents = list(/datum/move_intent/walk, /datum/move_intent/run)

	/// When the mob goes from "normal" to crit
	var/crit_threshold = HEALTH_THRESHOLD_CRIT
	/// When the mob enters hard critical state and is fully incapacitated.
	var/hardcrit_threshold = HEALTH_THRESHOLD_FULLCRIT
	/// When the mob dies.
	var/death_threshold = HEALTH_THRESHOLD_DEAD

	/// Rate at which fire stacks should decay from this mob
	var/fire_stack_decay_rate = -0.05

	/// Generic bitflags for boolean conditions at the [/mob/living] level. Keep this for inherent traits of living types, instead of runtime-changeable ones.
	var/living_flags = NONE

	/// Flags that determine the potential of a mob to perform certain actions. Do not change this directly.
	var/mobility_flags = MOBILITY_FLAGS_DEFAULT

	var/resting = FALSE

	/// Variable to track the body position of a mob, regardless of the actual angle of rotation (usually matching it, but not necessarily).
	var/body_position = STANDING_UP
	/// Number of degrees of rotation of a mob. 0 means no rotation, up-side facing NORTH. 90 means up-side rotated to face EAST, and so on.
	VAR_PROTECTED/lying_angle = 0
	/// Value of lying lying_angle before last change. TODO: Remove the need for this.
	var/lying_prev = 0
	/// Does the mob rotate when lying
	var/rotate_on_lying = FALSE
	/// Used by the resist verb, likely used to prevent players from bypassing next_move by logging in/out.
	var/last_special = 0

	/// A message sent when the mob dies, with the *deathgasp emote
	var/death_message = ""
	/// A sound sent when the mob dies, with the *deathgasp emote
	var/death_sound

	/// Helper vars for quick access to firestacks, these should be updated every time firestacks are adjusted
	var/on_fire = FALSE
	var/fire_stacks = 0

	/**
	  * Allows mobs to move through dense areas without restriction. For instance, in space or out of holder objects.
	  *
	  * FALSE is off, [INCORPOREAL_MOVE_BASIC] is normal, [INCORPOREAL_MOVE_SHADOW] is for ninjas
	  * and [INCORPOREAL_MOVE_JAUNT] is blocked by holy water/salt
	  */
	var/incorporeal_move = FALSE

	/// Lazylist of surgery speed modifiers - id to number - 2 = 2x faster, 0.5x = 0.5x slower
	var/list/mob_surgery_speed_mods

	/// Used by [living/Bump()][/mob/living/proc/Bump] and [living/PushAM()][/mob/living/proc/PushAM] to prevent potential infinite loop.
	var/now_pushing = null

	/// The mob's latest time-of-death
	var/timeofdeath = 0
	/// The mob's latest time-of-death, as a station timestamp instead of world.time
	var/station_timestamp_timeofdeath

	/// Sets AI behavior that allows mobs to target and dismember limbs with their basic attack.
	var/limb_destroyer = FALSE

	var/mob_size = MOB_SIZE_HUMAN
	/// List of biotypes the mob belongs to. Used by diseases and reagents mainly.
	var/mob_biotypes = MOB_ORGANIC
	/// More or less efficiency to metabolize helpful/harmful reagents and regulate body temperature..
	var/metabolism_efficiency = 1
	/// does the mob have distinct limbs?(arms,legs, chest,head)
	var/has_limbs = FALSE

	///How many legs does this mob have by default. This shouldn't change at runtime.
	var/default_num_legs = 2
	///How many legs does this mob currently have. Should only be changed through set_num_legs()
	var/num_legs = 2
	///How many usable legs this mob currently has. Should only be changed through set_usable_legs()
	var/usable_legs = 2

	///How many hands does this mob have by default. This shouldn't change at runtime.
	var/default_num_hands = 2
	///How many hands hands does this mob currently have. Should only be changed through set_num_hands()
	var/num_hands = 2
	///How many usable hands does this mob currently have. Should only be changed through set_usable_hands()
	var/usable_hands = 2

	var/list/pipes_shown = list()
	var/last_played_vent = 0
	/// The last direction we moved in a vent. Used to make holding two directions feel nice
	var/last_vent_dir = 0
	/// Cell tracker datum we use to manage the pipes around us, for faster ventcrawling
	/// Should only exist if you're in a pipe
	var/datum/cell_tracker/pipetracker
	/// Cooldown for welded vent movement messages to prevent spam
	COOLDOWN_DECLARE(welded_vent_message_cd)

	var/smoke_delay = 0 //used to prevent spam with smoke reagent reaction on mob.

	var/bubble_icon = "default" //what icon the mob uses for speechbubbles
	///if this exists AND the normal sprite is bigger than 32x32, this is the replacement icon state (because health doll size limitations). the icon will always be screen_gen.dmi
	var/health_doll_icon

	var/last_bumped = 0
	///if a mob's name should be appended with an id when created e.g. Mob (666)
	var/unique_name = FALSE
	///the id a mob gets when it's created
	var/identifier = 0

	///these will be yielded from butchering with a probability chance equal to the butcher item's effectiveness
	var/list/butcher_results = null
	///these will always be yielded from butchering
	var/list/guaranteed_butcher_results = null
	///effectiveness prob. is modified negatively by this amount; positive numbers make it more difficult, negative ones make it easier
	var/butcher_difficulty = 0

	//LETTING SIMPLE ANIMALS ATTACK? WHAT COULD GO WRONG. Defaults to zero so Ian can still be cuddly
	var/melee_damage = 0

	/// How much blood the mob currently has.
	/// Don't read directly, use get_blood_volume() and get_blood_volume(apply_modifiers = TRUE).
	/// Don't write directly either, use set_blood_volume() and adjust_blood_volume().
	/// Also don't initialize this. Initialize default_blood_volume instead.
	var/blood_volume = 0
	/// The default blood volume of the mob. Used primarily for healing bloodloss.
	var/default_blood_volume = 0

	var/list/status_effects //a list of all status effects the mob has

	var/list/implants = null

	var/datum/language/selected_default_language

	var/last_words	//used for database logging

	var/can_be_held = FALSE	//whether this can be picked up and held.
	/// The w_class of the holder when held.
	var/held_w_class = WEIGHT_CLASS_NORMAL
	var/worn_slot_flags = NONE //if it can be held, can it be equipped to any slots? (think pAI's on head)

	var/ventcrawl_layer = PIPING_LAYER_DEFAULT
	var/losebreath = 0

	var/mobchatspan = "unknown"	//The span to use when this mob talks in chat for the name tag

	//List of active diseases
	var/list/diseases = list() // list of all diseases in a mob
	var/list/disease_resistances = list()

	var/slowed_by_drag = TRUE //Whether the mob is slowed down when dragging another prone mob

	/// List of changes to body temperature, used by disease symptoms like fever
	var/list/body_temp_changes = list()

	var/is_busy = FALSE //Used for random actions that take time. ex: curbstomping. We need to make sure we can only do one of these at a time.

	//this stuff is here to make it simple for admins to mess with custom held sprites
	var/icon/held_lh = 'icons/mob/inhands/pets_held_lh.dmi'//icons for holding mobs
	var/icon/held_rh = 'icons/mob/inhands/pets_held_rh.dmi'
	var/icon/head_icon = 'icons/mob/clothing/head/pets_head.dmi' //what it looks like on your head
	var/held_state = ""//icon state for the above

	///If combat mode is on or not
	var/combat_mode = FALSE
	/// Is combat indicator enabled for this mob?
	var/combat_indicator = FALSE
	/// When is the next time this mob will be able to use flick_emote for combat indicator?
	COOLDOWN_DECLARE(nextcombatpopup)
	var/combat_notice_cooldown = 7 SECONDS

	/// Is this mob allowed to be buckled/unbuckled to/from things?
	var/can_buckle_to = TRUE

	//is mob player controllable
	var/playable = FALSE
	var/flavor_text = FLAVOR_TEXT_NONE

	///The height offset of a mob's maptext due to their current size.
	var/body_maptext_height_offset = 0

	/// What our current gravity state is. Used to avoid duplicate animates and such
	var/gravity_state = null

	//If we are currently leaning on something, and what that object is
	var/atom/leaned_object

	/// Lazylists of pixel offsets this mob is currently using
	/// Modify this via add_offsets and remove_offsets,
	/// NOT directly (and definitely avoid modifying offsets directly)
	VAR_PRIVATE/list/offsets

	///How effectively this mob uses tools
	var/tool_proficiency = 1

	/// how many tiles can this mob reach with their hands? 1 tile is adjacent.
	var/reach_length = 1
