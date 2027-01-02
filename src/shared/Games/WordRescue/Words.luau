--!strict
-- Everyday words for Word Rescue, each under the hint shown above it.
-- 4 to 9 letters, lower case, and no word twice.
local GROUPS: { { string } } = {
	{
		"Animal",
		"tiger lion zebra giraffe monkey rabbit donkey horse sheep goat camel otter beaver badger "
			.. "squirrel hedgehog dolphin whale shark octopus turtle penguin parrot eagle falcon pigeon "
			.. "peacock flamingo ostrich kangaroo koala panda walrus seal lizard snake frog toad spider "
			.. "beetle butterfly ladybird snail hamster kitten puppy gorilla cheetah leopard jaguar "
			.. "elephant hippo crocodile raccoon skunk moose reindeer buffalo weasel ferret lobster salmon "
			.. "trout jellyfish starfish swan goose turkey rooster chicken robin sparrow ",
	},
	{
		"Food",
		"bread cheese butter yogurt pancake waffle pizza burger sandwich noodles pasta soup salad "
			.. "biscuit cookie muffin cupcake doughnut pudding jelly honey cereal porridge sausage "
			.. "omelette toast crackers popcorn pretzel chocolate toffee caramel custard dumpling pickle "
			.. "mustard ketchup gravy pastry croissant bagel lasagne meatball nachos curry risotto sorbet "
			.. "trifle ",
	},
	{
		"Fruit or veg",
		"apple banana orange lemon grape mango peach pear plum cherry melon papaya apricot coconut "
			.. "pineapple kiwi avocado raspberry blueberry carrot potato tomato onion garlic pepper "
			.. "cucumber lettuce spinach cabbage broccoli celery pumpkin radish turnip parsnip mushroom "
			.. "aubergine courgette leek beetroot olive fennel ",
	},
	{
		"Around the house",
		"table chair sofa pillow blanket curtain carpet mirror window door ladder bucket broom "
			.. "kettle toaster fridge freezer oven spoon fork knife plate bowl teapot saucepan wardrobe "
			.. "drawer shelf lamp clock candle towel soap bathtub shower cushion mattress stairs chimney "
			.. "vase basket scissors hammer ",
	},
	{
		"Clothing",
		"shirt trousers jacket sweater jumper scarf glove mitten sock shoe boot sandal slipper "
			.. "helmet dress skirt shorts pyjamas raincoat cardigan waistcoat hoodie beanie belt button "
			.. "zipper pocket collar sleeve apron uniform trainers ",
	},
	{
		"Nature",
		"forest mountain river valley desert island ocean beach volcano glacier canyon meadow "
			.. "jungle swamp pond lake waterfall pebble boulder flower daisy tulip sunflower acorn blossom "
			.. "branch leaf bamboo cactus moss fern garden cliff cave hill stream reef ",
	},
	{
		"Weather",
		"rain snow cloud thunder lightning storm breeze drizzle frost hail sleet blizzard rainbow "
			.. "sunshine hurricane tornado monsoon drought puddle icicle mist ",
	},
	{
		"Transport",
		"bicycle scooter tractor lorry train tram subway ferry canoe kayak yacht rocket glider "
			.. "airplane balloon submarine sledge wagon taxi ambulance caravan motorbike raft rowboat "
			.. "sailboat trolley ",
	},
	{
		"Music",
		"guitar piano violin trumpet flute drum cello harp banjo ukulele clarinet trombone triangle "
			.. "xylophone organ bagpipes recorder whistle melody rhythm chorus ",
	},
	{
		"Sport",
		"football tennis cricket hockey rugby golf boxing cycling swimming rowing sailing surfing "
			.. "skiing skating archery karate judo netball baseball badminton climbing running diving "
			.. "fencing bowling racket goalpost ",
	},
	{
		"Job",
		"doctor nurse teacher farmer baker butcher chef pilot sailor painter plumber builder "
			.. "dentist actor singer dancer author artist gardener librarian postman waiter florist tailor "
			.. "barber mechanic engineer scientist ",
	},
	{
		"School",
		"pencil crayon ruler eraser notebook backpack library classroom lesson homework desk chalk "
			.. "marker stapler glue paper folder compass globe atlas alphabet number science history ",
	},
}

export type Entry = { word: string, hint: string }

local Words: { Entry } = {}
for _, group in GROUPS do
	for word in string.gmatch(group[2], "%a+") do
		table.insert(Words, { word = word, hint = group[1] })
	end
end

return Words
