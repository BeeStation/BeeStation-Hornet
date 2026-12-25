/datum/component/riding
	/// Optional native-direction mask for asymmetric vehicle layering.
	var/mutable_appearance/brandish_foreground
	/// Whether this component's seat poses can be fit as a single seat.
	var/brandish_fit_offsets = TRUE

/datum/component/riding/proc/on_brandish_perspective_changed()
	SIGNAL_HANDLER
	var/atom/movable/seat = parent
	update_parent_layer_and_offsets(seat.dir)

/// Multi-tile seats and upright canvases with multiple seats keep their legacy placement.
/datum/component/riding/proc/uses_brandish_riding_offsets()
	var/atom/movable/seat = parent
	return GLOB.brandish_perspective_enabled && brandish_fit_offsets && seat.bound_width <= ICON_SIZE_X && seat.bound_height <= ICON_SIZE_Y

/// Fit R(camera) * (x, y) + (w, z) to the four screen-relative artwork poses.
/// Return null if any heading lacks a complete pair of coordinates.
/datum/component/riding/proc/fit_brandish_riding_offsets(list/directional_offsets, dir, origin_x, origin_y)
	var/list/north_view = directional_offsets?["[dir]"]
	var/list/east_view = directional_offsets?["[turn(dir, 90)]"]
	var/list/south_view = directional_offsets?["[turn(dir, 180)]"]
	var/list/west_view = directional_offsets?["[turn(dir, -90)]"]
	if(length(north_view) < 2 || length(east_view) < 2 || length(south_view) < 2 || length(west_view) < 2)
		return

	// Cache by pose values, not table identity. Callers adjust the returned
	// height for lying riders, so never expose the stored list.
	var/static/list/fitted_cache = list()
	var/cache_key = "[north_view[1]],[north_view[2]]|[east_view[1]],[east_view[2]]|[south_view[1]],[south_view[2]]|[west_view[1]],[west_view[2]]|[origin_x],[origin_y]"
	var/list/cached = fitted_cache[cache_key]
	if(cached)
		return cached.Copy()
	// Mean of the four poses is screen-fixed. The mean after applying
	// each inverse camera rotation gives the world offset because
	// the four rotated copies of the fixed term sum to zero.
	var/world_x = (north_view[1] + east_view[2] - south_view[1] - west_view[2]) / 4
	var/world_y = (north_view[2] - east_view[1] - south_view[2] + west_view[1]) / 4
	var/screen_x = (north_view[1] + east_view[1] + south_view[1] + west_view[1]) / 4 - origin_x
	var/screen_y = (north_view[2] + east_view[2] + south_view[2] + west_view[2]) / 4 - origin_y
	var/list/fitted = list(round(world_x, 1), round(world_y, 1), round(screen_x, 1), round(screen_y, 1))
	if((fitted[1] - world_x == 0.5 || fitted[2] - world_y == 0.5) && (fitted[3] != screen_x || fitted[4] != screen_y))
		var/list/poses = list(north_view, east_view, south_view, west_view)
		resolve_riding_rounding_ties(fitted, poses, world_x, world_y, screen_x, screen_y, origin_x, origin_y)
	fitted_cache[cache_key] = fitted
	return fitted.Copy()

/// Half-pixel world ties have two equally good least-squares solutions.
/// Keep the screen rounding fixed across headings and prefer the world pair
/// that adds the least error to the worst-affected view.
/datum/component/riding/proc/resolve_riding_rounding_ties(list/fitted, list/poses, world_x, world_y, screen_x, screen_y, origin_x, origin_y)
	var/list/x_candidates = list(fitted[1])
	var/list/y_candidates = list(fitted[2])
	if(fitted[1] - world_x == 0.5)
		x_candidates += fitted[1] - 1
	if(fitted[2] - world_y == 0.5)
		y_candidates += fitted[2] - 1
	var/static/list/view_headings = list(NORTH, EAST, SOUTH, WEST)
	var/best_increase = INFINITY
	for(var/x in x_candidates)
		for(var/y in y_candidates)
			var/max_increase = 0
			for(var/index in 1 to length(view_headings))
				var/heading = view_headings[index]
				var/list/pose = poses[index]
				var/list/continuous = camera_world_to_screen(world_x, world_y, heading)
				var/list/rounded = camera_world_to_screen(x, y, heading)
				var/dx = continuous[1] + screen_x + origin_x - pose[1]
				var/dy = continuous[2] + screen_y + origin_y - pose[2]
				var/rounded_dx = rounded[1] + fitted[3] + origin_x - pose[1]
				var/rounded_dy = rounded[2] + fitted[4] + origin_y - pose[2]
				max_increase = max(max_increase, sqrt(rounded_dx ** 2 + rounded_dy ** 2) - sqrt(dx ** 2 + dy ** 2))
			if(max_increase < best_increase)
				best_increase = max_increase
				fitted[1] = x
				fitted[2] = y

/datum/component/riding/proc/on_brandish_seat_icon_updated(atom/movable/seat)
	SIGNAL_HANDLER
	if(!seat.has_buckled_mobs() || (!brandish_foreground && !uses_brandish_riding_offsets()))
		return
	var/list/directional_offsets = get_parent_offsets_and_layers()
	var/list/offsets = directional_offsets?["[seat.dir]"]
	apply_brandish_seat_layer(offsets, icon_update = TRUE)

/// An icon refresh only owns the layer while adding or removing a mask.
/// Movement also applies the seat's ordinary directional layer.
/datum/component/riding/proc/apply_brandish_seat_layer(list/offsets, icon_update = FALSE)
	var/atom/movable/seat = parent
	var/had_mask = !!brandish_foreground
	var/has_layer = length(offsets) >= 3
	if(update_brandish_foreground(has_layer))
		seat.layer = OBJ_LAYER
	else if(has_layer && (!icon_update || had_mask))
		seat.layer = offsets[3]
	else if(icon_update && had_mask)
		seat.layer = initial(seat.layer)

/// Only authored masks can replace a direction-specific layer. Vehicles with
/// existing native covers (e.g. wheelchair and speedbike) keep those overlays.
/datum/component/riding/proc/update_brandish_foreground(has_layer_override)
	var/atom/movable/seat = parent
	if(has_layer_override && isobj(seat) && uses_brandish_riding_offsets())
		var/mutable_appearance/foreground = GLOB.brandish_assets.foreground_for(seat.icon, seat.icon_state, ABOVE_MOB_LAYER)
		if(foreground && icon_exists(foreground.icon, foreground.icon_state))
			if(brandish_foreground?.icon != foreground.icon || brandish_foreground?.icon_state != foreground.icon_state)
				clear_brandish_foreground()
				brandish_foreground = foreground
			if(!(brandish_foreground.appearance in seat.overlays))
				seat.add_overlay(brandish_foreground)
			return TRUE
	clear_brandish_foreground()
	return FALSE

/datum/component/riding/proc/clear_brandish_foreground()
	if(!brandish_foreground)
		return
	var/atom/movable/seat = parent
	seat.cut_overlay(brandish_foreground)
	brandish_foreground = null
