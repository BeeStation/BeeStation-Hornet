/// Most options listed to the model at once. Larger lists are cut, so an adapter with more options needs a search tool.
#define AI_API_CYBORG_MAX_LISTED_OPTIONS 60

/**
 * Reads and sets the mode of one family of cyborg module items.
 *
 * Many module items pick their mode through a radial menu or an input window, which a cyborg without a client
 * never gets an answer from. An adapter does what the item's own handler does once the choice is made, from an
 * option name taken from the item's own lists. To support a new item, add a subtype and list its types in handled_types.
 */
/datum/ai_api_cyborg_item_adapter
	/// Item types this adapter handles, matched with is_type_in_list. An adapter without any is never used.
	var/list/handled_types = list()

/// Returns the names of the options the item offers right now, in the order the model sees them. Empty if it offers none.
/datum/ai_api_cyborg_item_adapter/proc/get_options(obj/item/item, mob/living/silicon/robot/borg)
	return list()

/// Returns the name of the option the item is set to, or null if it has none.
/datum/ai_api_cyborg_item_adapter/proc/get_current_option(obj/item/item, mob/living/silicon/robot/borg)
	return null

/// Sets the option, which must be one of get_options(), the way the item's own handler does. Returns TRUE if it was set.
/datum/ai_api_cyborg_item_adapter/proc/set_option(obj/item/item, mob/living/silicon/robot/borg, option)
	return FALSE

/// All adapters, one instance each.
GLOBAL_LIST_INIT(ai_api_cyborg_item_adapters, init_ai_api_cyborg_item_adapters())

/// Returns one instance of every adapter type that handles any item.
/proc/init_ai_api_cyborg_item_adapters()
	var/list/adapters = list()
	for(var/adapter_type in subtypesof(/datum/ai_api_cyborg_item_adapter))
		var/datum/ai_api_cyborg_item_adapter/adapter = new adapter_type()
		if(length(adapter.handled_types))
			adapters += adapter
	return adapters

/// Returns the adapter for the item, or null if the item has no options the model needs a tool for.
/proc/ai_api_cyborg_get_item_adapter(obj/item/item)
	for(var/datum/ai_api_cyborg_item_adapter/adapter as anything in GLOB.ai_api_cyborg_item_adapters)
		if(is_type_in_list(item, adapter.handled_types))
			return adapter
	return null
