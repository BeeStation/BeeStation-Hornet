/datum/bounty/item/chef
	abstract_type = /datum/bounty/item/chef

/datum/bounty/item/chef/birthday_cake
	name = "Birthday Cake"
	description = "Nanotrasen's birthday is coming up! Ship them a birthday cake to celebrate!"
	reward = 4000
	wanted_types = list(
		/obj/item/food/cake/birthday = TRUE,
		/obj/item/food/cakeslice/birthday = TRUE,
	)

/datum/bounty/reagent/chef/soup
	name = "Soup"
	description = "To quell the homeless uprising, Nanotrasen will be serving soup to all underpaid workers."

/datum/bounty/reagent/chef/soup/New()
	. = ..()
	required_volume = pick(10, 15, 20, 25)
	wanted_reagent = pick(subtypesof(/datum/reagent/consumable/nutriment/soup))
	reward = 3000
	// In the future there could be tiers of soup bounty corresponding to soup difficulty
	// (IE, stew is harder to make than tomato soup, so it should reward more)
	description += " Send us [required_volume] units of [initial(wanted_reagent.name)]."

/datum/bounty/item/chef/popcorn
	name = "Popcorn Bags"
	description = "Upper management wants to host a movie night. Ship bags of popcorn for the occasion."
	reward = 3000
	required_count = 3
	wanted_types = list(
		/obj/item/food/popcorn = TRUE,
	)

/datum/bounty/item/chef/onionrings
	name = "Onion Rings"
	description = "Nanotrasen is remembering Saturn day. Ship onion rings to show the station's support."
	reward = 3000
	required_count = 3
	wanted_types = list(
		/obj/item/food/onionrings = TRUE,
	)

/datum/bounty/item/chef/icecreamsandwich
	name = "Ice Cream Sandwiches"
	description = "Upper management has been screaming non-stop for ice cream. Please send some."
	reward = 4000
	required_count = 3
	wanted_types = list(
		/obj/item/food/icecreamsandwich = TRUE,
	)

/datum/bounty/item/chef/strawberryicecreamsandwich
	name = " Strawberry Ice Cream Sandwiches"
	description = "Upper management has been screaming non-stop for more flavourful ice cream. Please send some."
	reward = 5000
	required_count = 3
	wanted_types = list(
		/obj/item/food/strawberryicecreamsandwich = TRUE,
	)

/datum/bounty/item/chef/bread
	name = "Bread"
	description = "Problems with central planning have led to bread prices skyrocketing. Ship some bread to ease tensions."
	reward = 1000
	wanted_types = list(
		/obj/item/food/bread = TRUE,
		/obj/item/food/breadslice = TRUE,
		/obj/item/food/bun = TRUE,
		/obj/item/food/pizzabread = TRUE,
		/obj/item/food/rawpastrybase = TRUE,
	)

/datum/bounty/item/chef/pie
	name = "Pie"
	description = "3.14159? No! CentCom management wants edible pie! Ship a whole one."
	reward = 1047
	wanted_types = list(
		/obj/item/food/pie = TRUE,
	)

/datum/bounty/item/chef/salad
	name = "Salad or Rice Bowls"
	description = "CentCom management is going on a health binge. Your order is to ship salad or rice bowls."
	reward = 3000
	required_count = 3
	wanted_types = list(
		/obj/item/food/salad = TRUE,
	)

/datum/bounty/item/chef/carrotfries
	name = "Carrot Fries"
	description = "Night sight can mean life or death! A shipment of carrot fries is the order."
	reward = 3500
	required_count = 3
	wanted_types = list(
		/obj/item/food/carrotfries = TRUE,
	)

/datum/bounty/item/chef/superbite
	name = "Super Bite Burger"
	description = "Commander Tubbs thinks he can set a competitive eating world record. All he needs is a super bite burger shipped to him."
	reward = 12000
	wanted_types = list(
		/obj/item/food/burger/superbite = TRUE,
	)

/datum/bounty/item/chef/poppypretzel
	name = "Poppy Pretzel"
	description = "Central Command needs a reason to fire their HR head. Send over a poppy pretzel to force a failed drug test."
	reward = 3000
	wanted_types = list(
		/obj/item/food/poppypretzel = TRUE,
	)

/datum/bounty/item/chef/cubancarp
	name = "Cuban Carp"
	description = "To celebrate the birth of Castro XXVII, ship one cuban carp to CentCom."
	reward = 8000
	wanted_types = list(
		/obj/item/food/cubancarp = TRUE,
	)

/datum/bounty/item/chef/hotdog
	name = "Hot Dog"
	description = "Nanotrasen is conducting taste tests to determine the best hot dog recipe. Ship your station's version to participate."
	reward = 8000
	wanted_types = list(
		/obj/item/food/hotdog = TRUE,
	)

/datum/bounty/item/chef/eggplantparm
	name = "Eggplant Parmigianas"
	description = "A famous singer will be arriving at CentCom, and their contract demands that they only be served Eggplant Parmigiana. Ship some, please!"
	reward = 3500
	required_count = 3
	wanted_types = list(
		/obj/item/food/eggplantparm = TRUE,
	)

/datum/bounty/item/chef/muffin
	name = "Muffins"
	description = "The Muffin Man is visiting CentCom, but he's forgotten his muffins! Your order is to rectify this."
	reward = 3000
	required_count = 3
	wanted_types = list(
		/obj/item/food/muffin = TRUE,
	)

/datum/bounty/item/chef/chawanmushi
	name = "Chawanmushi"
	description = "Nanotrasen wants to improve relations with its sister company, Japanotrasen. Ship Chawanmushi immediately."
	reward = 8000
	wanted_types = list(
		/obj/item/food/chawanmushi = TRUE,
	)

/datum/bounty/item/chef/kebab
	name = "Kebabs"
	description = "Remove all kebab from station you are best food. Ship to CentCom to remove from the premises."
	reward = 3500
	required_count = 3
	wanted_types = list(
		/obj/item/food/kebab = TRUE,
	)

/datum/bounty/item/chef/soylentgreen
	name = "Soylent Green"
	description = "CentCom has heard wonderful things about the product 'Soylent Green', and would love to try some. If you endulge them, expect a pleasant bonus."
	reward = 5000
	wanted_types = list(
		/obj/item/food/soylentgreen = TRUE,
	)

/datum/bounty/item/chef/pancakes
	name = "Pancakes"
	description = "Here at Nanotrasen we consider employees to be family. And you know what families love? Pancakes. Ship a baker's dozen."
	reward = 5000
	required_count = 13
	wanted_types = list(
		/obj/item/food/pancakes = TRUE,
	)

/datum/bounty/item/chef/nuggies
	name = "Chicken Nuggets"
	description = "The vice president's son won't shut up about chicken nuggies. Would you mind shipping some?"
	reward = 4000
	required_count = 6
	wanted_types = list(
		/obj/item/food/nugget = TRUE,
	)

