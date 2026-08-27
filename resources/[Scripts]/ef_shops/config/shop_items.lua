---@class ShopItem
---@field id? number internal id number, do not set
---@field name? string item name as referenced in ox_inventory
---@field price number base price of the item
---@field defaultStock? integer the amount of items available in the shop by default
---@field category? string the category of the item in the shop (e.g. 'Snacks', 'Tools', 'Firearms', 'Ammunition', 'Drinks')
---@field license? string the license required to purchase the item
---@field jobs? table<string, number> map of group names to min grade required to access the shop
---@field metadata? table | string metadata for item

---@type table<string, table<string | number, ShopItem>>
local ITEMS = {
	normal = {
		water = { price = 5, defaultStock = 100, category = 'Getränke' },
		sprunk = { price = 8, defaultStock = 100, category = 'Getränke' },
		ecola = { price = 8, defaultStock = 100, category = 'Getränke' },
		orangotang = { price = 8, defaultStock = 100, category = 'Getränke' },
		coffee = { price = 10, defaultStock = 100, category = 'Getränke' },
		tea = { price = 10, defaultStock = 100, category = 'Getränke' },
		sandwich = { price = 12, defaultStock = 100, category = 'Lebensmittel' },
		eggsandwich = { price = 12, defaultStock = 100, category = 'Lebensmittel' },
		tunasandwich = { price = 15, defaultStock = 100, category = 'Lebensmittel' },
		burger = { price = 15, defaultStock = 100, category = 'Lebensmittel' },
		lighter = { price = 10, defaultStock = 50, category = 'Werkzeuge' },
		binoculars = { price = 50, defaultStock = 10, category = 'Werkzeuge' },
		bottle = { price = 5, defaultStock = 200, category = 'Werkzeuge' },
		bandage = { price = 35, defaultStock = 50, category = 'Medizin' },
		painkillers = { price = 20, defaultStock = 50, category = 'Medizin' },
		firstaid = { price = 100, defaultStock = 10, category = 'Medizin' },
		toothbrush = { price = 15, defaultStock = 100, category = 'Hygiene' },
		soap = { price = 5, defaultStock = 100, category = 'Hygiene' },
		deodorant = { price = 12, defaultStock = 100, category = 'Hygiene' },
	},
	bar = {
		water = { price = 5, defaultStock = 100, category = 'Getränke' },
		beer = { price = 10, defaultStock = 200, category = 'Getränke' },
		beer_am = { price = 10, defaultStock = 100, category = 'Getränke' },
		beer_logger = { price = 10, defaultStock = 100, category = 'Getränke' },
		beer_patriot = { price = 10, defaultStock = 100, category = 'Getränke' },
		wine = { price = 40, defaultStock = 50, category = 'Getränke' },
		wine_red = { price = 40, defaultStock = 50, category = 'Getränke' },
		wine_white = { price = 40, defaultStock = 50, category = 'Getränke' },
		vodka = { price = 75, defaultStock = 50, category = 'Getränke' },
		rum = { price = 80, defaultStock = 50, category = 'Getränke' },
		tequila = { price = 85, defaultStock = 50, category = 'Getränke' },
		whiskey = { price = 95, defaultStock = 50, category = 'Getränke' },
		whiskey_macbeth = { price = 95, defaultStock = 50, category = 'Getränke' },
		lighter = { price = 10, defaultStock = 50, category = 'Werkzeuge' },
	},
	hardware = {
		{ name = 'cleaningkit', price = 25, defaultStock = 100, category = 'Werkzeuge' },
		{ name = 'repairkit', price = 250, defaultStock = 50, category = 'Werkzeuge' },
		{ name = 'tirekit', price = 250, defaultStock = 50, category = 'Werkzeuge' },
		{ name = 'carjack', price = 100, defaultStock = 20, category = 'Werkzeuge' },
		{ name = 'advancedrepairkit', price = 500, defaultStock = 20, category = 'Werkzeuge' },
		{ name = 'binoculars', price = 50, defaultStock = 10, category = 'Werkzeuge' },
		{ name = 'bottle', price = 5, defaultStock = 200, category = 'Werkzeuge' },
		{ name = 'lighter', price = 15, defaultStock = 200, category = 'Werkzeuge' },
		{ name = 'plate',             price = 500,  defaultStock = 50,         category = 'Werkzeuge' },
		{ name = 'screwdriver',       price = 150,  defaultStock = 50,         category = 'Werkzeuge' },
		{ name = 'firework1',         price = 100,  defaultStock = 100,        category = 'Feuerwerk' },
		{ name = 'firework2',         price = 100,  defaultStock = 100,        category = 'Feuerwerk' },
		{ name = 'firework3',         price = 100,  defaultStock = 100,        category = 'Feuerwerk' },
		{ name = 'firework4',         price = 100,  defaultStock = 100,        category = 'Feuerwerk' },
		{ name = 'weed_nutrition',     price = 80,   defaultStock = 50,         category = 'Gartenarbeit' },
		{ name = 'scissors',           price = 30,   defaultStock = 100,        category = 'Gartenarbeit' },
		{ name = 'gasmask',            price = 150,  defaultStock = 50,         category = 'Werkzeuge' },
	},
	weapons = {
		{ name = 'WEAPON_KNIFE',      price = 120,  defaultStock = 20,         category = 'Selbstverteidigung' },
		{ name = 'WEAPON_BAT',        price = 80,   defaultStock = 20,         category = 'Selbstverteidigung' },
		{ name = 'WEAPON_PISTOL',     price = 2500, defaultStock = 5,          license = "weapon",        category = 'Schusswaffen' },
		{ name = 'WEAPON_SNSPISTOL',  price = 1800, defaultStock = 5,          license = "weapon",        category = 'Schusswaffen' },
		{ name = 'ammo-9',            price = 15,   defaultStock = 500,        license = "weapon",        category = 'Munition' },
		{ name = 'ammo-45',           price = 20,   defaultStock = 500,        license = "weapon",        category = 'Munition' },
		{ name = 'parachute',         price = 450,  defaultStock = 10,         category = 'Werkzeuge' },
		{ name = 'armour',            price = 500,  defaultStock = 10,         license = "weapon",        category = 'Schutzwesten' },
	},
	electronics = {
		{ name = 'phone',             price = 350, defaultStock = 100, category = 'Elektronik' },
		{ name = 'radio',             price = 250, defaultStock = 100, category = 'Elektronik' },
		{ name = 'wireless_earbuds',  price = 150, defaultStock = 100, category = 'Elektronik' },
		{ name = 'powerbank',         price = 100, defaultStock = 100, category = 'Elektronik' },
		{ name = 'phone_sim',         price = 50,  defaultStock = 100, category = 'Elektronik' },
	},
	blackmarket = {
		{ name = 'lockpick',          price = 150,  defaultStock = 50,         category = 'Werkzeuge' },
		{ name = 'advancedlockpick',  price = 450,  defaultStock = 20,         category = 'Werkzeuge' },
		{ name = 'carlockpick',       price = 150,  defaultStock = 50,         category = 'Werkzeuge' },
		{ name = 'caradvancedlockpick', price = 450,  defaultStock = 20,         category = 'Werkzeuge' },
		{ name = 'vehiclegps',        price = 800,  defaultStock = 20,         category = 'Werkzeuge' },
		{ name = 'vehicletracker',    price = 1500, defaultStock = 10,         category = 'Werkzeuge' },
		{ name = 'screwdriverset',    price = 50,   defaultStock = 100,        category = 'Werkzeuge' },
		{ name = 'electronickit',     price = 600,  defaultStock = 15,         category = 'Werkzeuge' },
		{ name = 'drill',             price = 4500, defaultStock = 5,          category = 'Raubüberfall' },
		{ name = 'thermite',          price = 2000, defaultStock = 10,         category = 'Raubüberfall' },
		{ name = 'WEAPON_KNUCKLE',    price = 600,  defaultStock = 10,         category = 'Illegale Waffen' },
		{ name = 'WEAPON_DAGGER',     price = 1200, defaultStock = 5,          category = 'Illegale Waffen' },
		{ name = 'WEAPON_SWITCHBLADE', price = 250, defaultStock = 15,         category = 'Illegale Waffen' },
		{ name = 'WEAPON_MACHETE',     price = 400, defaultStock = 10,         category = 'Illegale Waffen' },
		{ name = 'WEAPON_HEAVYPISTOL', price = 4500, defaultStock = 3,          category = 'Illegale Waffen' },
		{ name = 'WEAPON_MICROSMG',    price = 9500, defaultStock = 2,          category = 'Illegale Waffen' },
		{ name = 'WEAPON_MACHINEPISTOL', price = 7500, defaultStock = 2,        category = 'Illegale Waffen' },
		{ name = 'ammo-9',            price = 30,   defaultStock = 300,        category = 'Illegale Munition' },
		{ name = 'ammo-45',           price = 40,   defaultStock = 300,        category = 'Illegale Munition' },
		{ name = 'acetone', price = 200, defaultStock = 50, category = 'Drogen-Zutaten' },
		{ name = 'bartsheet', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'bluntwrap', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'dextrobluntwrap', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'dualpress', price = 2500, defaultStock = 50, category = 'Drogen-Ausrüstung' },
		{ name = 'empty_weed_bag', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'ephedrine', price = 200, defaultStock = 50, category = 'Drogen-Zutaten' },
		{ name = 'gratefuldeadsheet', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'heroinlabkit', price = 2500, defaultStock = 50, category = 'Drogen-Ausrüstung' },
		{ name = 'leanbluntwrap', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'lsdlabkit', price = 2500, defaultStock = 50, category = 'Drogen-Ausrüstung' },
		{ name = 'pineapplesheet', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'quadpress', price = 2500, defaultStock = 50, category = 'Drogen-Ausrüstung' },
		{ name = 'singlepress', price = 2500, defaultStock = 50, category = 'Drogen-Ausrüstung' },
		{ name = 'smileyfacesheet', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'triplepress', price = 2500, defaultStock = 50, category = 'Drogen-Ausrüstung' },
		{ name = 'weed_ak47_seed', price = 750, defaultStock = 50, category = 'Drogen-Samen' },
		{ name = 'weed_amnesia_seed', price = 750, defaultStock = 50, category = 'Drogen-Samen' },
		{ name = 'weed_ogkush_seed', price = 750, defaultStock = 50, category = 'Drogen-Samen' },
		{ name = 'weed_purplehaze_seed', price = 750, defaultStock = 50, category = 'Drogen-Samen' },
		{ name = 'weed_skunk_seed', price = 750, defaultStock = 50, category = 'Drogen-Samen' },
		{ name = 'weed_whitewidow_seed', price = 750, defaultStock = 50, category = 'Drogen-Samen' },
		{ name = 'weed_nutrition', price = 80, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'weed_spray', price = 120, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'scissors', price = 30, defaultStock = 100, category = 'Drogen-Zubehör' },
		{ name = 'weed_lab_key', price = 50000, defaultStock = 5, category = 'Drogen-Ausrüstung' },
		{ name = 'wildcherrysheet', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
		{ name = 'yinyangsheet', price = 50, defaultStock = 50, category = 'Drogen-Zubehör' },
	},
	mechanic = {
		car_brakes = { price = 2500, defaultStock = 100, category = 'Fahrzeugteile' },
		car_radiator = { price = 3000, defaultStock = 100, category = 'Fahrzeugteile' },
		car_axle = { price = 5000, defaultStock = 100, category = 'Fahrzeugteile' },
		car_clutch = { price = 4000, defaultStock = 100, category = 'Fahrzeugteile' },
		car_engineblock = { price = 8000, defaultStock = 50, category = 'Fahrzeugteile' },
		motor_oil = { price = 250, defaultStock = 200, category = 'Schmierstoffe' },
		oil_filter = { price = 150, defaultStock = 200, category = 'Fahrzeugteile' },
		oil_pan = { price = 500, defaultStock = 50, category = 'Werkzeuge' },
		oil_absorbent = { price = 50, defaultStock = 300, category = 'Schmierstoffe' },
		car_body = { price = 3500, defaultStock = 100, category = 'Fahrzeugteile' },
		car_fueltank = { price = 3000, defaultStock = 100, category = 'Fahrzeugteile' },
		obd_scanner = { price = 5000, defaultStock = 10, category = 'Werkzeuge' },
		car_transmission = { price = 6000, defaultStock = 100, category = 'Fahrzeugteile' },
		car_suspension = { price = 4500, defaultStock = 100, category = 'Fahrzeugteile' },
		car_battery = { price = 1500, defaultStock = 100, category = 'Fahrzeugteile' },
		car_alternator = { price = 2200, defaultStock = 100, category = 'Fahrzeugteile' },
		car_sparkplugs = { price = 800, defaultStock = 100, category = 'Fahrzeugteile' },
		car_exhaust = { price = 2500, defaultStock = 100, category = 'Fahrzeugteile' },
		car_steering = { price = 3200, defaultStock = 100, category = 'Fahrzeugteile' },
		car_electronics = { price = 5000, defaultStock = 50, category = 'Fahrzeugteile' },
		car_fuelpump = { price = 1800, defaultStock = 100, category = 'Fahrzeugteile' },
		car_turbo = { price = 7500, defaultStock = 50, category = 'Fahrzeugteile' },
		car_drivebelt = { price = 900, defaultStock = 100, category = 'Fahrzeugteile' },
		car_airfilter = { price = 600, defaultStock = 100, category = 'Fahrzeugteile' },
		car_waterpump = { price = 2100, defaultStock = 100, category = 'Fahrzeugteile' },
		car_tire = { price = 400, defaultStock = 100, category = 'Fahrzeugteile' },
	},
}

local newFormatItems = {}
for category, categoryItems in pairs(ITEMS) do
	local newCategoryItems = {}

	for item, data in pairs(categoryItems) do
		if not data.name then
			data.name = tostring(item)
		end

		newCategoryItems[#newCategoryItems + 1] = data
	end

	table.sort(newCategoryItems, function(a, b)
		return a.name < b.name
	end)

	newFormatItems[category] = newCategoryItems
end

return newFormatItems
