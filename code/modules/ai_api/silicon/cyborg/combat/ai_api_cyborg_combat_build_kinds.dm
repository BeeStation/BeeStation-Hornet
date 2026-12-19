/**
 * The things a cyborg can build with its stacks. Each kind names the stack it uses and the structure its stack recipe
 * makes. The recipes themselves are the game's own: a kind only looks them up, it never makes anything.
 */
/datum/ai_api_cyborg_build_kind
	/// Name the model uses, in the "what" argument.
	var/name
	/// Plural noun for results.
	var/noun
	/// Type of the stack to build with. Barricades have none: any stack with a barricade recipe does.
	var/stack_type
	/// The structure the stack recipe makes, or a base type of it.
	var/result_type
	/// TRUE if the structure is plated into a wall afterwards.
	var/plates_wall = FALSE
	/// TRUE if the structure comes unanchored and is fastened to the floor with a screwdriver.
	var/anchors = FALSE
	/// TRUE if it is laid on open space from a neighbouring tile, not built standing on the tile.
	var/over_space = FALSE

/// Returns the stack the cyborg builds this with, or null if its module has none.
/datum/ai_api_cyborg_build_kind/proc/find_stack(mob/living/silicon/robot/borg)
	for(var/obj/item/stack/stack in borg.model?.modules)
		if(stack_type ? istype(stack, stack_type) : !!find_recipe(stack))
			return stack
	return null

/// Returns the recipe of the stack that makes the structure, or null.
/datum/ai_api_cyborg_build_kind/proc/find_recipe(obj/item/stack/stack)
	return search_recipes(stack.get_recipes())

/// Returns the first recipe in the list, or in lists inside it, that makes the structure.
/datum/ai_api_cyborg_build_kind/proc/search_recipes(list/recipes)
	for(var/entry in recipes)
		if(istype(entry, /datum/stack_recipe_list))
			var/datum/stack_recipe_list/sub_list = entry
			var/datum/stack_recipe/inner = search_recipes(sub_list.recipes)
			if(inner)
				return inner
			continue
		var/datum/stack_recipe/recipe = entry
		if(istype(recipe) && ispath(recipe.result_type, result_type))
			return recipe
	return null

/// Returns how many units of the stack one tile costs.
/datum/ai_api_cyborg_build_kind/proc/get_cost(obj/item/stack/stack)
	var/datum/stack_recipe/recipe = find_recipe(stack)
	return (recipe ? recipe.req_amount : 1) + (plates_wall ? AI_API_BORG_BUILD_WALL_PLATING_SHEETS : 0)

/// Returns TRUE if the tile already has what this kind builds.
/datum/ai_api_cyborg_build_kind/proc/is_built(turf/tile)
	return plates_wall ? iswallturf(tile) : !!(locate(result_type) in tile)

/datum/ai_api_cyborg_build_kind/wall
	name = "wall"
	noun = "walls"
	stack_type = /obj/item/stack/sheet/iron
	result_type = /obj/structure/girder
	plates_wall = TRUE

/datum/ai_api_cyborg_build_kind/girder
	name = "girder"
	noun = "girders"
	stack_type = /obj/item/stack/sheet/iron
	result_type = /obj/structure/girder

/datum/ai_api_cyborg_build_kind/grille
	name = "grille"
	noun = "grilles"
	stack_type = /obj/item/stack/rods
	result_type = /obj/structure/grille

/datum/ai_api_cyborg_build_kind/window
	name = "window"
	noun = "windows"
	stack_type = /obj/item/stack/sheet/glass
	result_type = /obj/structure/window/fulltile/unanchored
	anchors = TRUE

/datum/ai_api_cyborg_build_kind/reinforced_window
	name = "reinforced_window"
	noun = "reinforced windows"
	stack_type = /obj/item/stack/sheet/rglass
	result_type = /obj/structure/window/reinforced/fulltile/unanchored
	anchors = TRUE

/datum/ai_api_cyborg_build_kind/barricade
	name = "barricade"
	noun = "barricades"
	result_type = /obj/structure/barricade

/// Floor over open space: rods make a lattice, a tile on the lattice makes plating.
/datum/ai_api_cyborg_build_kind/plating
	name = "plating"
	noun = "plating tiles"
	stack_type = /obj/item/stack/tile/iron
	result_type = /turf/open/floor/plating
	over_space = TRUE

/datum/ai_api_cyborg_build_kind/plating/is_built(turf/tile)
	return !isspaceturf(tile)

/datum/ai_api_cyborg_build_kind/plating/get_cost(obj/item/stack/stack)
	return 1

/// Returns the build kinds as an assoc list of name to kind.
/proc/ai_api_cyborg_build_kinds()
	var/static/list/kinds
	if(!kinds)
		kinds = list()
		for(var/kind_type in subtypesof(/datum/ai_api_cyborg_build_kind))
			var/datum/ai_api_cyborg_build_kind/kind = new kind_type
			kinds[kind.name] = kind
	return kinds
