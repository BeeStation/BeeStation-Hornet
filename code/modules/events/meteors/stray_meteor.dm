/datum/round_event_control/stray_meteor
	name = "Stray Meteor"
	typepath = /datum/round_event/stray_meteor
	weight = 15 //Number subject to change based on how often meteors actually collide with the station
	min_players = 15
	max_occurrences = 3
	earliest_start = 20 MINUTES

	///The selected meteor type if chosen through admin setup.
	var/chosen_meteor

/datum/round_event_control/stray_meteor/admin_setup(mob/admin)
	if(!check_rights(R_FUN))
		return
	chosen_meteor = tgui_input_list(admin, "Leave blank to choose randomly", "Force Meteor", subtypesof(/obj/effect/meteor))

/datum/round_event/stray_meteor
	announceWhen = 1

/datum/round_event/stray_meteor/start()
	var/datum/round_event_control/stray_meteor/event_control = control
	if(event_control.chosen_meteor)
		var/list/chosen_meteor_list = list()
		chosen_meteor_list[event_control.chosen_meteor] = 1
		spawn_meteor(chosen_meteor_list)
	else
		spawn_meteor(GLOB.meteors_stray)

/datum/round_event/stray_meteor/announce(fake)
	var/sensor_name
	if(length(GLOB.meteor_list))
		//If we accidentally pick a meteor not spawned by the event, we're still technically not wrong
		var/obj/effect/meteor/detected_meteor = pick(GLOB.meteor_list)
		sensor_name = detected_meteor.signature
	else if(fake)
		var/obj/effect/meteor/fake_meteor = pick(GLOB.meteors_stray)
		sensor_name = fake_meteor::signature

	if(!sensor_name)
		return

	priority_announce("Our [sensor_name] sensors have detected an incoming signature approaching [GLOB.station_name]. Please brace for impact.", "Meteor Alert")
