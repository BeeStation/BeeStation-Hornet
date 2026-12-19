/// Cardinal camera transforms. World positions and sprite-local offsets are
/// separate: pixel_x/y rotate, pixel_w/z remain screen-relative.
/proc/camera_world_to_screen(x, y, facing = NORTH)
	switch(facing)
		if(EAST)
			return list(-y, x)
		if(SOUTH)
			return list(-x, -y)
		if(WEST)
			return list(y, -x)
	return list(x, y)

/proc/camera_screen_to_world(x, y, facing = NORTH)
	switch(facing)
		if(EAST)
			return list(y, -x)
		if(SOUTH)
			return list(-x, -y)
		if(WEST)
			return list(-y, x)
	return list(x, y)

/// ICON_X/Y are screen axes even when a surface uses a rotated icon bank.
/// Use this for a click offset that will be stored in world pixel_x/y. Offsets
/// inside upright artwork should instead remain in screen pixel_w/z.
/proc/camera_click_offset(list/modifiers, facing = NORTH, atom/world_origin, client/viewer)
	// A turf-anchored effect can use the actual map click, including oversized
	// sprite origins and camera offsets. Sprite-local children omit this pair.
	if(world_origin && viewer)
		var/list/vector = viewer.camera_click_vector(modifiers, world_origin)
		if(vector)
			return vector
	if(isnull(LAZYACCESS(modifiers, ICON_X)) || isnull(LAZYACCESS(modifiers, ICON_Y)))
		return
	return camera_screen_to_world(text2num(modifiers[ICON_X]) - ICON_SIZE_X / 2, text2num(modifiers[ICON_Y]) - ICON_SIZE_Y / 2, facing)

/// HUD transforms do not receive the map's rotation. Project the world angle
/// for the viewer that owns the screen object, without changing shared atoms.
/proc/camera_world_angle_to_screen(angle, facing = NORTH)
	return angle - dir2angle(facing)

/// Facing of the map as `viewer` sees it. Brandish and the normal-view
/// direction trait both rotate through client.dir; anything else is NORTH.
/proc/camera_facing_of(mob/viewer)
	return viewer?.client?.dir || NORTH

/// Direction that a world direction appears as on the viewer's screen.
/// turn() is counter-clockwise while dir2angle() is clockwise, so the
/// world-to-screen rotation is a positive turn. Diagonals rotate with it.
/proc/camera_world_dir_to_screen(direction, facing = NORTH)
	if(!direction || !facing || facing == NORTH)
		return direction
	return turn(direction, dir2angle(facing))

/// World direction for a direction the viewer chose on screen (UI arrows).
/proc/camera_screen_dir_to_world(direction, facing = NORTH)
	if(!direction || !facing || facing == NORTH)
		return direction
	return turn(direction, -dir2angle(facing))

/// Bitmask of cardinals: rotate each set bit from screen to world.
/proc/camera_screen_dirs_to_world(directions, facing = NORTH)
	if(!directions || !facing || facing == NORTH)
		return directions
	. = NONE
	for(var/cardinal in GLOB.cardinals)
		if(directions & cardinal)
			. |= camera_screen_dir_to_world(cardinal, facing)

/// Bitmask of cardinals: rotate each set bit from world to screen.
/proc/camera_world_dirs_to_screen(directions, facing = NORTH)
	if(!directions || !facing || facing == NORTH)
		return directions
	. = NONE
	for(var/cardinal in GLOB.cardinals)
		if(directions & cardinal)
			. |= camera_world_dir_to_screen(cardinal, facing)

/// screen-loc pixel coordinates measured from the map's bottom-left corner.
/proc/camera_screen_pixels(list/modifiers)
	var/location = LAZYACCESS(modifiers, SCREEN_LOC)
	if(!location)
		return
	var/list/axes = splittext(location, ",")
	if(length(axes) != 2)
		return
	var/list/x = splittext(axes[1], ":")
	var/list/y = splittext(axes[2], ":")
	if(length(x) != 2 || length(y) != 2)
		return
	return list((text2num(x[1]) - 1) * ICON_SIZE_X + text2num(x[2]), (text2num(y[1]) - 1) * ICON_SIZE_Y + text2num(y[2]))

/// World-space pixel vector from a turf centre to a map click.
/client/proc/camera_click_vector(list/modifiers, atom/origin = mob)
	var/list/point = camera_screen_pixels(modifiers)
	var/turf/eye_turf = get_turf(eye)
	var/turf/origin_turf = get_turf(origin)
	if(!point || !eye_turf || !origin_turf)
		return
	var/list/size = view_to_pixels(screen_view())
	var/list/vector = camera_screen_to_world(point[1] - size[1] / 2 + pixel_w, point[2] - size[2] / 2 + pixel_z, dir)
	vector[1] += (eye_turf.x - origin_turf.x) * ICON_SIZE_X + pixel_x
	vector[2] += (eye_turf.y - origin_turf.y) * ICON_SIZE_Y + pixel_y
	return vector

/// Combined sprite offset for world-aligned exporters (photos, flattened icons).
/proc/appearance_pixel_offset(image/appearance)
	return list(appearance.pixel_x + appearance.pixel_w, appearance.pixel_y + appearance.pixel_z)
