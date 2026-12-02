// the Area Power Controller (APC), formerly Power Distribution Unit (PDU)
// one per area, needs wire connection to power network through a terminal

// controls power to devices in that area
// may be opened to change power cell
// three different channels (lighting/equipment/environ) - may each be set to on, off, or auto

/obj/machinery/power/apc
	name = "area power controller"
	desc = "A control terminal for the area's electrical systems."

	icon_state = "apc0"
	use_power = NO_POWER_USE
	req_one_access = list(ACCESS_ATMOSPHERICS, ACCESS_ENGINE)
	max_integrity = 200
	integrity_failure = 0.25
	damage_deflection = 10
	resistance_flags = FIRE_PROOF
	interaction_flags_machine = INTERACT_MACHINE_WIRES_IF_OPEN | INTERACT_MACHINE_ALLOW_SILICON | INTERACT_MACHINE_OPEN_SILICON
	interaction_flags_click = ALLOW_SILICON_REACH
	clicksound = 'sound/machines/terminal/terminal_select.ogg'
	layer = ABOVE_WINDOW_LAYER
	zmm_flags = ZMM_MANGLE_PLANES
	hud_possible = list(HACKED_APC_HUD)

	light_power = 0.85

	FASTDMM_PROP(\
		pixel_x = (dir == EAST ? 24 : (dir == WEST ? -24 : INSTANCE_VAR_DEFAULT)),\
		pixel_y = (dir == NORTH ? 24 : (dir == SOUTH ? -24 : INSTANCE_VAR_DEFAULT)),\
		dir_amount = 4\
	)

	var/lon_range = 2
	var/area/area

	///Mapper helper to tie an apc to another area
	var/areastring = null
	///Reference to our internal cell
	var/obj/item/stock_parts/cell/cell
	///Initial cell charge %
	var/start_charge = 100
	///Type of cell we start with
	var/cell_type = /obj/item/stock_parts/cell/high/plus	//Base cell has 150 kW. Enter the path of a different cell you want to use. cell determines charge rates, max capacity, ect. These can also be changed with other APC vars, but isn't recommended to minimize the risk of accidental usage of dirty editted APCs
	///State of the cover (closed, opened, removed)
	var/opened = APC_COVER_CLOSED
	/// Whether closing the replacement cover should restart the APC.
	var/restart_on_cover_close = FALSE
	///Is the APC shorted and not working?
	var/shorted = 0
	///State of the lighting channel (off, auto off, on, auto on)
	var/lighting = 3
	///State of the equipment channel (off, auto off, on, auto on)
	var/equipment = 3
	///State of the environmental channel (off, auto off, on, auto on)
	var/environ = 3
	///Is the apc working
	var/operating = TRUE
	///State of the apc charging (not charging, charging, fully charged)
	var/charging = APC_NOT_CHARGING
	///Can the APC charge?
	var/chargemode = TRUE
	///Ticks of sustained surplus thus far. gates the start of a charge cycle
	var/chargecount = 0
	///Load buffer
	var/longtermpower = 10
	///Is the apc interface locked?
	var/locked = TRUE
	///Is the apc cover locked?
	var/coverlocked = TRUE
	///Is the AI locked from using the APC
	var/aidisabled = 0

	///Reference to our cable terminal
	var/obj/machinery/power/terminal/terminal = null
	///Amount of power used by the lighting channel
	var/lastused_light = 0
	///Amount of power used by the equipment channel
	var/lastused_equip = 0
	///Amount of power used by the environmental channel
	var/lastused_environ = 0
	///Total amount of power used by the three channels
	var/lastused_total = 0
	///State of the apc external power (no power, low power, has power)
	var/main_status = APC_NO_POWER
	powernet = 0 // set so that APCs aren't found as powernet nodes //Hackish, Horrible, was like this before I changed it :(
	///Is the apc hacked by a malf ai?
	var/malfhack = 0 //New var for my changes to AI malf. --NeoFite
	///Reference to our ai hacker
	var/mob/living/silicon/ai/malfai = null //See above --NeoFite
	///State of the electronics inside (missing, installed, secured)
	var/has_electronics = APC_ELECTRONICS_MISSING
	///used for the Blackout malf module
	var/overload = 1
	///used for counting how many times it has been hit, used for Aliens at the moment
	var/beenhit = 0
	///Reference to the shunted ai inside
	var/mob/living/silicon/ai/occupier = null
	///Is there an AI being transferred out of us?
	var/transfer_in_progress = FALSE
	///Automatically name the APC after the area is in
	var/auto_name = FALSE
	///Time to allow the APC to regain some power and to turn the channels back online
	var/failure_timer = 0
	///Forces an update on the power use to ensure that the apc has enough power
	var/force_update = 0
	///Should the emergency lights be on?
	var/emergency_lights = FALSE
	///Should the nighshift lights be on?
	var/nightshift_lights = FALSE
	///Time when the nightshift where turned on last, to prevent spamming
	var/last_nightshift_switch = 0
	///Stores the flags for the icon state
	var/update_state = -1
	///Stores the flag for the overlays
	var/update_overlay = -1
	///Used to stop process from updating the icons too much
	var/icon_update_needed = FALSE
	///Reference to our remote control
	var/obj/machinery/computer/apc_control/remote_control = null

	///Represents a signel source of power alarms for this apc
	var/datum/alarm_handler/alarm_manager

	/// Used for apc helper called cut_ai_wire to make apc's wore responsible for ai connectione mended.
	var/cut_ai_wire = FALSE
	/// Used for apc helper called unlocked to make apc unlocked.
	var/unlocked = FALSE
	/// Used for apc helper called syndicate_access to make apc's required access syndicate_access.
	var/syndicate_access = FALSE
	/// Used for apc helper called away_general_access to make apc's required access away_general_access.
	var/away_general_access = FALSE
	/// Used for apc helper called no_charge to make apc's charge at 0% meter.
	var/no_charge = FALSE
	/// Used for apc helper called full_charge to make apc's charge at 100% meter.
	var/full_charge = FALSE

	//Clockcult - Has the reward for converting an APC been given?
	var/clock_cog_rewarded = FALSE
	//Clockcult - The integration cog inserted inside of us
	var/integration_cog = null

	/// Department ID of the rentoid
	var/department_ID
	/// Reference to our billing component, so we can shut down
	var/datum/component/bill_agent/generic/number_coef/power/bill_agent
	/// Rolling bill that ticks up between pay periods, so we're not generating a bill every tick for every usage
	var/rolling_bill = 0
	/// Time between bills
	var/bill_interval = BILLING_PERIOD_POWER
	COOLDOWN_DECLARE(add_power_bill)

	/// The time that our last hacked flicker was performed at
	COOLDOWN_DECLARE(last_hacked_flicker)

	armor_type = /datum/armor/power_apc

/datum/armor/power_apc
	melee = 20
	bullet = 20
	laser = 10
	energy = 100
	bomb = 30
	fire = 90
	acid = 50

/obj/machinery/power/apc/New(turf/loc, ndir, building=0)
	. = ..()

	wires = new /datum/wires/apc(src)
	if (building)
		area = get_area(src)
		opened = APC_COVER_OPENED
		operating = FALSE
		name = "\improper [get_area_name(area, TRUE)] APC"
		set_machine_stat(machine_stat | MAINT)
		update_appearance()
		addtimer(CALLBACK(src, PROC_REF(update)), 5)
		dir = ndir

	// offset APC_PIXEL_OFFSET pixels in direction of dir
	// this allows the APC to be embedded in a wall, yet still inside an area
	var/offset_old
	switch(dir)
		if(NORTH)
			offset_old = pixel_y
			pixel_y = APC_PIXEL_OFFSET
		if(SOUTH)
			offset_old = pixel_y
			pixel_y = -APC_PIXEL_OFFSET
		if(EAST)
			offset_old = pixel_x
			pixel_x = APC_PIXEL_OFFSET
		if(WEST)
			offset_old = pixel_x
			pixel_x = -APC_PIXEL_OFFSET
	if(offset_old != APC_PIXEL_OFFSET && !building)
		log_mapping("APC: ([src]) at [AREACOORD(src)] with dir ([dir] | [uppertext(dir2text(dir))]) has pixel_[dir & (WEST|EAST) ? "x" : "y"] value [offset_old] - should be [dir & (SOUTH|EAST) ? "-" : ""][APC_PIXEL_OFFSET]. Use the directional/ helpers!")

/obj/machinery/power/apc/Initialize(mapload)
	. = ..()
	prepare_huds()
	var/datum/atom_hud/hacked_apc/apc_hud = GLOB.huds[DATA_HUD_HACKED_APC]
	apc_hud.add_atom_to_hud(src)
	// Billing
	var/area/A = get_area(src)
	department_ID = A?.power_bill_department_ID
	bill_agent = AddComponent(/datum/component/bill_agent/generic/number_coef/power, ACCOUNT_ENG_ID, TRUE, BILL_TAG_POWER) //TODO: Engineering gets paid by default, not good for customs setups - Racc
	COOLDOWN_START(src, add_power_bill, bill_interval)

/obj/machinery/power/apc/Destroy()
	if(malfai && operating)
		malfai.malf_picker.processing_time = clamp(malfai.malf_picker.processing_time - 10,0,1000)
	disconnect_from_area()
	QDEL_NULL(alarm_manager)
	if(occupier)
		malfvacate(TRUE)
	if(wires)
		QDEL_NULL(wires)
	if(cell)
		QDEL_NULL(cell)
	if(terminal)
		disconnect_terminal()
	if(cell)
		component_parts -= cell
		QDEL_NULL(cell)
	return ..()

/obj/machinery/power/apc/proc/assign_to_area(area/target_area = get_area(src))
	if(area == target_area)
		return

	disconnect_from_area()
	area = target_area
	area.power_light = TRUE
	area.power_equip = TRUE
	area.power_environ = TRUE
	area.power_change()
	area.apc = src
	auto_name = TRUE

	update_name()

/obj/machinery/power/apc/update_name(updates)
	. = ..()
	if(auto_name)
		name = "\improper [get_area_name(area, TRUE)] APC"

/obj/machinery/power/apc/proc/disconnect_from_area()
	if(isnull(area))
		return

	area.power_light = FALSE
	area.power_equip = FALSE
	area.power_environ = FALSE
	area.power_change()
	area.apc = null
	area = null

/obj/machinery/power/apc/should_atmos_process(datum/gas_mixture/air, exposed_temperature)
	return (exposed_temperature > 2000)

/obj/machinery/power/apc/atmos_expose(datum/gas_mixture/air, exposed_temperature)
	take_damage(min(exposed_temperature/100, 10), BURN)



/obj/machinery/power/apc/handle_atom_del(atom/A)
	if(A == cell)
		set_cell(null)
		charging = APC_NOT_CHARGING
		update_appearance()
		updateUsrDialog()

/obj/machinery/power/apc/Initialize(mapload)
	. = ..()
	alarm_manager = new(src)
	component_parts = list()

	if(!mapload)
		return
	has_electronics = APC_ELECTRONICS_SECURED
	// is starting with a power cell installed, create it and set its charge level
	if(cell_type)
		set_cell(new cell_type)
		cell.charge = start_charge * cell.maxcharge / 100

	var/area/our_area = loc.loc

	//if area isn't specified use current
	if(areastring)
		area = get_area_instance_from_text(areastring)
		if(!area)
			area = our_area
			stack_trace("Bad areastring path for [src], [areastring]")
	else if(isarea(our_area) && areastring == null)
		area = our_area

	if(auto_name)
		name = "\improper [get_area_name(area, TRUE)] APC"

	if(area)
		if(area.apc)
			log_mapping("Duplicate APC created at [AREACOORD(src)] [area.type]. Original at [AREACOORD(area.apc)] [area.type].")
		area.apc = src

	update_appearance()

	make_terminal()

	AddElement(/datum/element/atmos_sensitive)

	addtimer(CALLBACK(src, PROC_REF(update)), 5)

/obj/machinery/power/apc/add_context_self(datum/screentip_context/context, mob/user)
	context.add_alt_click_action("Unlock interface")
	if (context.accept_silicons())
		context.add_ctrl_click_action("Toggle Power")

	if(machine_stat & BROKEN)
		if(opened != APC_COVER_REMOVED)
			context.add_left_click_tool_action("Pry Off Cover", TOOL_CROWBAR)
	else
		if(has_electronics && opened != APC_COVER_REMOVED && get_integrity() < max_integrity)
			context.add_left_click_tool_action("Repair Cover", TOOL_WELDER)
		if(opened == APC_COVER_REMOVED && has_electronics && terminal)
			context.add_left_click_item_action("Replace Cover", /obj/item/wallframe/apc)
		if(opened == APC_COVER_OPENED && !integration_cog && has_electronics != APC_ELECTRONICS_INSTALLED)
			context.add_left_click_tool_action("Close Cover", TOOL_CROWBAR)

/obj/machinery/power/apc/examine(mob/user)
	. = ..()
	if(machine_stat & BROKEN)
		if(opened != APC_COVER_REMOVED)
			. += "The broken cover can be pried off with a crowbar."
		else if(has_electronics && terminal)
			. += "The missing cover can be replaced using a new APC frame."
		return
	if(opened)
		if(has_electronics && terminal)
			. += "The cover is [opened==APC_COVER_REMOVED?"removed":"open"] and the power cell is [ cell ? "installed" : "missing"]."
		else
			. += "It's [ !terminal ? "not" : "" ] wired up.\n"+\
			"The electronics are[!has_electronics?"n't":""] installed."

		var/is_hallucinating = FALSE
		if(isliving(user))
			var/mob/living/living_user = user
			is_hallucinating = !!living_user.has_status_effect(/datum/status_effect/hallucination)
		if(integration_cog || (is_hallucinating && prob(20)))
			. += "A small cogwheel is inside of it."

	else
		if (machine_stat & MAINT)
			. += "The cover is closed. Something is wrong with it. It doesn't work."
		else if (malfhack)
			. += "The cover is broken. It may be hard to force it open."
		else
			. += "The cover is closed."

	. += span_notice("Alt-Click the APC to [locked ? "unlock" : "lock"] the interface.")

	if(issilicon(user))
		. += span_notice("Ctrl-Click the APC to switch the breaker [ operating ? "off" : "on"].")

/obj/machinery/power/apc/click_alt(mob/user)
	if(!isturf(loc))
		return NONE
	togglelock(user)
	return CLICK_ACTION_SUCCESS

/obj/machinery/power/apc/deconstruct(disassembled = TRUE)
	if(!(flags_1 & NODECONSTRUCT_1))
		if(!(machine_stat & BROKEN))
			set_broken()
		if(opened != APC_COVER_REMOVED)
			opened = APC_COVER_REMOVED
			coverlocked = FALSE
			visible_message(span_warning("The APC cover is knocked down!"))
			update_appearance()
	qdel(src)

/obj/machinery/power/apc/ui_state(mob/user)
	if(isAI(user))
		var/mob/living/silicon/ai/AI = user
		if(AI.apc_override == src)
			return GLOB.conscious_state
	if(iseminence(user) && integration_cog)
		return GLOB.conscious_state
	return GLOB.default_state

/obj/machinery/power/apc/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)

	if(!ui)
		ui = new(user, src, "Apc")
		ui.open()
		ui.set_autoupdate(TRUE) // Power level, reboot timer

/obj/machinery/power/apc/ui_data(mob/user)
	var/list/data = list(
		"locked" = locked,
		"failTime" = failure_timer,
		"isOperating" = operating,
		"externalPower" = main_status,
		"powerCellStatus" = cell ? cell.percent() : null,
		"cellcharge" = cell ? display_power(cell.charge) : null,
		"chargeMode" = chargemode,
		"chargingStatus" = charging,
		"totalLoad" = display_power_persec(lastused_total),
		"coverLocked" = coverlocked,
		"siliconUser" = user.has_unlimited_silicon_privilege || user.using_power_flow_console(),
		"malfStatus" = get_malf_status(user),
		"emergencyLights" = !emergency_lights,
		"nightshiftLights" = nightshift_lights,

		"powerChannels" = list(
			list(
				"title" = "Equipment",
				"powerLoad" = display_power_persec(lastused_equip),
				"status" = equipment,
				"topicParams" = list(
					"auto" = list("eqp" = 3),
					"on"   = list("eqp" = 2),
					"off"  = list("eqp" = 1)
				)
			),
			list(
				"title" = "Lighting",
				"powerLoad" = display_power_persec(lastused_light),
				"status" = lighting,
				"topicParams" = list(
					"auto" = list("lgt" = 3),
					"on"   = list("lgt" = 2),
					"off"  = list("lgt" = 1)
				)
			),
			list(
				"title" = "Environment",
				"powerLoad" = display_power_persec(lastused_environ),
				"status" = environ,
				"topicParams" = list(
					"auto" = list("env" = 3),
					"on"   = list("env" = 2),
					"off"  = list("env" = 1)
				)
			)
		)
	)
	return data

/obj/machinery/power/apc/proc/report()
	return "[area.name] : [equipment]/[lighting]/[environ] ([lastused_equip+lastused_light+lastused_environ]) : [cell? cell.percent() : "N/C"] ([charging])"

/obj/machinery/power/apc/proc/set_cell(obj/item/stock_parts/cell/new_cell)
	if(cell)
		component_parts -= cell
	cell = new_cell
	if(cell)
		component_parts |= cell

/// Used for unlocked apc helper, which unlocks the apc.
/obj/machinery/power/apc/proc/unlock()
	locked = FALSE

/// Used for syndicate_access apc helper, which sets apc's required access to syndicate_access.
/obj/machinery/power/apc/proc/give_syndicate_access()
	req_one_access = list(ACCESS_SYNDICATE)

///Used for away_general_access apc helper, which set apc's required access to away_general_access.
/obj/machinery/power/apc/proc/give_away_general_access()
	req_one_access = list(ACCESS_AWAY_GENERAL)

/// Used for no_charge apc helper, which sets apc charge to 0%.
/obj/machinery/power/apc/proc/set_no_charge()
	cell.charge = 0

/// Used for full_charge apc helper, which sets apc charge to 100%.
/obj/machinery/power/apc/proc/set_full_charge()
	cell.charge = cell.maxcharge

/obj/machinery/power/apc/ui_status(mob/user)
	. = ..()
	if (!QDELETED(remote_control) && user == remote_control.operator)
		. = UI_INTERACTIVE

/obj/machinery/power/apc/ui_act(action, params)
	if(..() || !can_use(usr, 1))
		return

	switch(action)
		if("reboot")
			if(failure_timer)
				failure_timer = 0
				update_appearance()
				update()
				. = TRUE

	if(locked && !usr.has_unlimited_silicon_privilege)
		return

	switch(action)
		if("lock")
			if(usr.has_unlimited_silicon_privilege)
				if((obj_flags & EMAGGED) || (machine_stat & (BROKEN|MAINT)))
					to_chat(usr, "The APC does not respond to the command.")
				else
					locked = !locked
					update_appearance()
					usr.animate_interact(src)
					. = TRUE
		if("cover")
			coverlocked = !coverlocked
			usr.animate_interact(src)
			. = TRUE
		if("breaker")
			toggle_breaker(usr)
			usr.animate_interact(src)
			. = TRUE
		if("toggle_nightshift")
			toggle_nightshift_lights()
			. = TRUE
		if("charge")
			chargemode = !chargemode
			if(!chargemode)
				charging = APC_NOT_CHARGING
				update_appearance()
			usr.animate_interact(src)
			. = TRUE
		if("channel")
			if(params["eqp"])
				equipment = setsubsystem(text2num(params["eqp"]))
				update_appearance()
				update()
			else if(params["lgt"])
				lighting = setsubsystem(text2num(params["lgt"]))
				update_appearance()
				update()
			else if(params["env"])
				environ = setsubsystem(text2num(params["env"]))
				update_appearance()
				update()
			else
				return FALSE
			usr.animate_interact(src)
			. = TRUE
		if("overload")
			if(usr.has_unlimited_silicon_privilege)
				overload_lighting()
				usr.animate_interact(src)
				. = TRUE
		if("hack")
			if(get_malf_status(usr))
				malfhack(usr)
				. = TRUE
		if("occupy")
			if(get_malf_status(usr))
				malfoccupy(usr)
				. = TRUE
		if("deoccupy")
			if(get_malf_status(usr))
				malfvacate()
				. = TRUE
		if("emergency_lighting")
			emergency_lights = !emergency_lights
			usr.animate_interact(src)
			for(var/obj/machinery/light/L in area)
				if(!initial(L.no_emergency)) //If there was an override set on creation, keep that override
					L.no_emergency = emergency_lights
					INVOKE_ASYNC(L, TYPE_PROC_REF(/obj/machinery/light, update), FALSE)
				CHECK_TICK
			. = TRUE

	if(.)
		wires.ui_update() // I don't know why this would be here, but I'm too scared to remove it

/obj/machinery/power/apc/ui_close(mob/user, datum/tgui/tgui)
	if(isAI(user))
		var/mob/living/silicon/ai/AI = user
		if(AI.apc_override == src)
			AI.apc_override = null

/obj/machinery/power/apc/process()
	if(icon_update_needed)
		update_appearance()
	if(machine_stat & (BROKEN|MAINT))
		return
	if(!area || !area.requires_power)
		return
	if(failure_timer)
		failure_timer--
		force_update = TRUE
		return
	if ((malfhack || (obj_flags & EMAGGED)) && COOLDOWN_FINISHED(src, last_hacked_flicker))
		flicker_hacked_icon()
	// Billing shut off
	// TODO: This is a terrible way of doing this, should preserve the settings. - Racc
	// TODO: Move this to a check proc inside the agent - racc
	if(!bill_agent?.check_forgiveness() && operating && department_ID)
		say("Outstanding invoices, shutting down...")
		operating = FALSE
		update()
	if(bill_agent?.check_forgiveness() && !operating && department_ID)
		operating = TRUE
		update()
	// Vars for the power usage of the different channels
	var/light_power_req = area.power_usage[AREA_USAGE_LIGHT] + area.power_usage[AREA_USAGE_STATIC_LIGHT]
	var/equip_power_req = area.power_usage[AREA_USAGE_EQUIP] + area.power_usage[AREA_USAGE_STATIC_EQUIP]
	var/environ_power_req = area.power_usage[AREA_USAGE_ENVIRON] + area.power_usage[AREA_USAGE_STATIC_ENVIRON]

	//dont use any power from that channel if we shut that power channel off
	lastused_light = APC_CHANNEL_IS_ON(lighting) ? light_power_req : 0
	lastused_equip = APC_CHANNEL_IS_ON(equipment) ? equip_power_req : 0
	lastused_environ = APC_CHANNEL_IS_ON(environ) ? environ_power_req : 0
	area.clear_usage()

	lastused_total = lastused_light + lastused_equip + lastused_environ

	if(!operating)	//If the APC is off, lets not have it draw?
		lastused_total = 0

	//store states to update icon if any change
	var/last_lt = lighting
	var/last_eq = equipment
	var/last_en = environ
	var/last_ch = charging

	// Resolve external power state every tick
	if(!avail())
		main_status = APC_NO_POWER
	else if(!surplus())
		main_status = APC_LOW_POWER
	else
		main_status = APC_HAS_POWER

	// Charging builds the load buffer
	if(charging && longtermpower < APC_LONGTERM_POWER_MAX)
		longtermpower += 1
	else if(longtermpower > APC_LONGTERM_POWER_MIN)
		longtermpower -= 2

	// The following math salad handles channel activation based on cell percent and if its charge plus surplus can meet the channels demand
	if (cell)
		lighting = update_channel(lighting, light_power_req,
			(cell.percent() > 65 && (surplus() + cell.charge - (environ_power_req + equip_power_req)) > light_power_req),
			(environ_power_req + equip_power_req),
			TRUE) // only lighting triggers alarms

		equipment = update_channel(equipment, equip_power_req,
			(cell.percent() >= 15 && (surplus() + cell.charge - environ_power_req) > equip_power_req), environ_power_req, FALSE)

		environ = update_channel(environ, environ_power_req,
			(cell.percent() > 15 && (surplus() + cell.charge) > environ_power_req), 0, FALSE)
	else
		lighting = autoset(lighting, AUTOSET_FORCE_OFF)
		equipment = autoset(equipment, AUTOSET_FORCE_OFF)
		environ = autoset(environ, AUTOSET_FORCE_OFF)

	if(cell && !shorted) //need to check to make sure the cell is still there since rigged cells can randomly explode after use().
		var/surplus_used = min(surplus(), lastused_total)	//Here we're using the powernet to meet demand
		var/remaining_load = lastused_total - surplus_used
		add_load(surplus_used)
		if(remaining_load)	// Here we're using cell charge to meet demand (if any and whatever is left even if all)
			charging = APC_NOT_CHARGING
			chargecount = 0
			main_status = APC_LOW_POWER
			cell.use(min(remaining_load, cell.charge))

		else if(surplus() >= cell.chargerate && cell.charge != cell.maxcharge && chargemode) // Here we're charging the cell (if theres enough power to do so)
			// Wait for the surplus to hold
			if(chargecount < APC_CHARGE_CONFIRM_TICKS)
				chargecount++
				charging = APC_NOT_CHARGING
			else
				charging = APC_CHARGING
				cell.give(cell.chargerate)
				add_load(cell.chargerate) // add the load used to recharge the cell
		else
			chargecount = 0
		update_appearance()

	if(cell && !shorted) //need to check to make sure the cell is still there since rigged cells can randomly explode after give().

		if(integration_cog)
			alarm_manager.clear_alarm(ALARM_POWER)

		// show cell as fully charged if so
		if(cell.charge >= cell.maxcharge)
			cell.charge = cell.maxcharge
			charging = APC_FULLY_CHARGED

		//=====Clock Cult=====
		if(integration_cog && cell.charge >= cell.maxcharge/2)
			var/power_delta = clamp(cell.charge - 20, 0, 20)
			GLOB.clockcult_power += power_delta
			cell.charge -= power_delta

	else // wanted to redo this but cell-less APC needs a big refactor everywhere else so this stays for now
		charging = APC_NOT_CHARGING
		equipment = autoset(equipment, AUTOSET_FORCE_OFF)
		lighting = autoset(lighting, AUTOSET_FORCE_OFF)
		environ = autoset(environ, AUTOSET_FORCE_OFF)
		alarm_manager.send_alarm(ALARM_POWER)

	// update icon & area power if anything changed
	if(last_lt != lighting || last_eq != equipment || last_en != environ || force_update)
		force_update = FALSE
		queue_icon_update()
		update()
	else if(last_ch != charging)
		queue_icon_update()

	// Billing
	if(!department_ID || !bill_agent?.department_ID)
		return
	if(COOLDOWN_FINISHED(src, add_power_bill) && rolling_bill > 0)
		COOLDOWN_START(src, add_power_bill, bill_interval)
		SEND_SIGNAL(src, COMSIG_BILLING_BILL_AGENT_GENERIC, department_ID, rolling_bill, "Electricity Bill", "[department_ID] has used [display_power(rolling_bill)] through [src] since its last billing period.")
		rolling_bill = 0
	else
		rolling_bill += lastused_total


/obj/machinery/power/apc/proc/update_channel(current, req, threshold, autoset_threshold, alarm_channel)
	// No power AND cant meet demand even with surplus - force off
	if(cell.percent() == 0 && (surplus() + cell.charge - autoset_threshold) < req)
		if(alarm_channel)
			alarm_manager.send_alarm(ALARM_POWER)
		return autoset(current, AUTOSET_FORCE_OFF)

	// Threshold met - allow ON
	if(threshold)
		if(alarm_channel)
			alarm_manager.clear_alarm(ALARM_POWER)
		return autoset(current, AUTOSET_ON)

	// Threshold not met, rely on buffer
	if(longtermpower >= 0)
		return current

	// Otherwise - OFF
	if(alarm_channel)
		alarm_manager.send_alarm(ALARM_POWER)
	return autoset(current, AUTOSET_OFF)

/*Power module, used for APC construction*/
/obj/item/electronics/apc
	name = "power control module"
	icon_state = "power_mod"
	custom_price = 5
	desc = "Heavy-duty switching circuits for power control."
