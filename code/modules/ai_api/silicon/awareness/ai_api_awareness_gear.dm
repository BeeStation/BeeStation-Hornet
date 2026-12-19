/// Max visible worn items named in a gear line.
#define AI_API_GEAR_MAX_WORN 5
/// Max held items named in a gear line.
#define AI_API_GEAR_MAX_HELD 2
/// Force at or above which a held item counts as a weapon.
#define AI_API_GEAR_WEAPON_FORCE 10

/// Returns the clothing a camera can see on a person, as a list of items. Skips what a hat or suit hides.
/datum/ai_api_tool/awareness/proc/get_visible_gear(mob/living/carbon/human/person)
	var/hidden = 0
	if(person.head)
		hidden |= person.head.flags_inv
	if(person.wear_suit)
		hidden |= person.wear_suit.flags_inv
	var/list/worn = list(person.wear_suit, person.head)
	if(!(hidden & HIDEMASK))
		worn += person.wear_mask
	if(!(hidden & HIDEEYES))
		worn += person.glasses
	if(!(hidden & HIDEGLOVES))
		worn += person.gloves
	worn -= null
	return worn

/// Returns the tactical flags of a person's visible gear as a list of short texts: space-proof, internals on, fireproof, insulated, flash-proof, armoured.
/datum/ai_api_tool/awareness/proc/get_gear_flags(mob/living/carbon/human/person)
	var/list/flags = list()
	var/obj/item/clothing/suit = person.wear_suit
	var/obj/item/clothing/head = person.head
	if(istype(suit) && istype(head) && (suit.clothing_flags & STOPSPRESSUREDAMAGE) && (head.clothing_flags & STOPSPRESSUREDAMAGE))
		flags += "space-proof"
	if(person.internal)
		flags += "internals on"
	if(istype(suit) && suit.max_heat_protection_temperature >= FIRE_SUIT_MAX_TEMP_PROTECT)
		flags += "fireproof"
	var/flash_proof = FALSE
	var/armoured = FALSE
	for(var/obj/item/clothing/piece in get_visible_gear(person))
		if(piece.flash_protect >= FLASH_PROTECTION_FLASH)
			flash_proof = TRUE
		if(piece == person.gloves && piece.siemens_coefficient <= 0)
			flags += "insulated gloves"
		if((piece == suit || piece == head) && piece.get_armor_rating(MELEE) >= 25)
			armoured = TRUE
	if(flash_proof)
		flags += "flash-proof"
	if(armoured)
		flags += "armoured"
	return flags

/// Returns whether a held item is a weapon: a gun, an energy weapon, a baton, or anything hitting hard.
/datum/ai_api_tool/awareness/proc/is_weapon(obj/item/held)
	return istype(held, /obj/item/gun) || istype(held, /obj/item/melee) || held.force >= AI_API_GEAR_WEAPON_FORCE

/**
 * Returns one short line of what a camera can see a person wearing and holding, with tactical flags.
 * Example: "gear: space suit, space helmet, gas mask; space-proof, internals on; holding: laser gun". Null for non-humans.
 * Hidden things (pockets, backpack, what a suit covers) are never named.
 */
/datum/ai_api_tool/awareness/proc/describe_gear(mob/living/carbon/human/person)
	if(!ishuman(person))
		return null
	var/list/names = list()
	for(var/obj/item/piece in get_visible_gear(person))
		if(length(names) >= AI_API_GEAR_MAX_WORN)
			break
		names += strip_markup(piece.name)
	var/list/held_names = list()
	for(var/obj/item/held in person.held_items)
		if(length(held_names) < AI_API_GEAR_MAX_HELD)
			held_names += strip_markup(held.name) + (is_weapon(held) ? " (weapon)" : "")
	var/list/parts = list()
	if(length(names))
		parts += "gear: [names.Join(", ")]"
	var/list/flags = get_gear_flags(person)
	if(length(flags))
		parts += flags.Join(", ")
	if(length(held_names))
		parts += "holding: [held_names.Join(", ")]"
	return parts.Join("; ")

#undef AI_API_GEAR_MAX_WORN
#undef AI_API_GEAR_MAX_HELD
#undef AI_API_GEAR_WEAPON_FORCE
