--!strict
-- The animals: "Name|clue|clue|clue|clue|clue", clues from hard to easy, 36 letters
-- at most so each fits one line on a small phone. Groups supply the wrong names;
-- the three lists inside each group run from well known to little known.
return {
	-- big wild mammals
	{
		{
			"Lion|Males sleep most of the day|My group is called a pride|Males grow a thick mane|I live on the African savanna|I roar and am called king of beasts",
			"Elephant|I listen to rumbles with my feet|I spray dust to shield my skin|I am the heaviest animal on land|My ivory tusks are long teeth|I drink by using my long trunk",
			"Giraffe|I sleep very little, often standing|My long tongue is very dark|My neck has seven bones, like yours|I browse leaves high in the trees|I am the tallest animal on land",
			"Zebra|I can sleep standing up|I am a close cousin of the donkey|No two of us look exactly alike|I graze in herds in Africa|I have black and white stripes",
			"Tiger|I am a strong swimmer|I mostly hunt alone at night|I am the largest wild cat|I live in the forests of Asia|I am orange with black stripes",
			"Kangaroo|My big tail helps me balance|A group of us is called a mob|My baby rides in a pouch|I live in Australia|I hop on huge back legs",
		},
		{
			"Panda|A wrist bone of mine acts as a thumb|I spend many hours a day eating|My newborn is tiny and pink|I come from mountains in China|I am a black and white bear",
			"Gorilla|I build a fresh nest to sleep in|My nose print is one of a kind|Older males get silver backs|I live in African forests|I am the largest ape; I beat my chest",
			"Camel|I have three eyelids on each eye|I can close my nostrils|I can drink very fast after a trek|I carry people across deserts|I have one or two humps",
			"Rhino|I see poorly but hear well|I wallow in mud to stay cool|My skin is very thick and grey|I can charge surprisingly fast|I have one or two horns on my nose",
			"Hippo|I make my own pinkish sun lotion|I cannot really swim; I trot along|I have huge tusk-like teeth|I rest in African rivers all day|I am round, grey and yawn very wide",
			"Cheetah|I chirp and purr but cannot roar|My claws do not fully pull back|Black tear lines run from my eyes|I am a slim spotted cat|I am the fastest runner on land",
			"Wolf|My packs are mostly families|I can smell prey from very far|I am the wild cousin of dogs|I hunt deer in a pack|I howl to call to my family",
		},
		{
			"Hyena|My females are bigger than males|I can crunch and digest bones|My back slopes down to my tail|I am a spotted hunter in Africa|My call sounds like laughing",
			"Moose|I can dive to eat water plants|A flap of skin hangs from my throat|I live in cold northern forests|Males grow wide, flat antlers|I am the largest deer",
			"Orangutan|I use big leaves as umbrellas|I rest in nests high in trees|I live in Borneo and Sumatra|My arms are much longer than my legs|I am a shaggy orange ape",
			"Bison|I can jump a fence despite my size|I roll in dust to shake off bugs|I have a big hump on my shoulders|I roam North American prairies|I am a huge shaggy wild ox",
			"Leopard|I often drag my meal up a tree|My spots are called rosettes|Some of us are almost all black|I live in Africa and Asia|I am a spotted big cat that climbs",
			"Reindeer|My eyes change colour in winter|My hooves click when I walk|Both males and females grow antlers|I live in the Arctic north|In stories I pull a sleigh",
		},
	},
	-- smaller wild mammals
	{
		{
			"Fox|I hear mice moving under snow|I often visit towns at night|My home is called a den|I am a wild cousin of the dog|I am reddish with a bushy tail",
			"Squirrel|My front teeth never stop growing|I forget some food I have buried|I make a nest called a drey|I leap from branch to branch|I hoard nuts and have a bushy tail",
			"Rabbit|I can see almost all around me|I thump my foot to warn others|My home is called a warren|I hop and have a fluffy white tail|I have long ears and love to nibble",
			"Monkey|I groom my friends to bond|I live in a group called a troop|Some of us grip with our tails|I swing through the treetops|I am cheeky and love bananas",
			"Bat|I often live for over 20 years|I find my way using echoes|I hang upside down to rest|I come out at night|I am the only mammal that truly flies",
			"Hedgehog|I snuffle loudly as I hunt|I sleep through cold winters|I eat beetles and caterpillars|I roll into a ball when scared|I am small and covered in spines",
		},
		{
			"Koala|My fingerprints look much like yours|I sleep about 18 hours a day|I carry my baby in a pouch|I eat eucalyptus leaves|I am a grey tree hugger in Australia",
			"Sloth|I can hold my breath a very long time|Green algae can grow in my fur|I climb down about once a week|I hang from branches by long claws|I am famous for moving very slowly",
			"Raccoon|I can turn my back feet to climb down|I feel my food with clever paws|I often raid rubbish bins|I have a ringed tail|I wear a black mask around my eyes",
			"Skunk|I often eat bees and grubs|I may stamp my feet as a warning|Some of us do handstands to threaten|I am black with white stripes|I spray a terrible smell",
			"Otter|I have some of the thickest fur|I may hold paws while I sleep|I crack shells open with stones|I am a playful swimmer in rivers|My home by the water is a holt",
			"Beaver|My front teeth are orange|I slap the water to warn others|I live in a home called a lodge|I have a wide flat tail|I fell trees to build dams",
			"Mole|My fur can lie in any direction|My eyes are tiny|I eat lots of earthworms|My front paws are like shovels|I dig tunnels and leave little hills",
		},
		{
			"Platypus|I sense prey with electric signals|Males have a venom spur on the leg|I am a mammal that lays eggs|I have webbed feet and a flat tail|I have a bill like a duck",
			"Armadillo|My babies are often identical fours|I can walk along a river bed|I dig for ants and grubs|I come from the Americas|I wear bony armour like a shell",
			"Meerkat|Dark eye patches cut the sun's glare|I can eat some scorpions|I live in a mob in southern Africa|We take turns keeping watch|I stand up tall on my back legs",
			"Porcupine|My baby is called a porcupette|I am a large rodent|I rattle my tail as a warning|Some of us climb trees very well|I am covered in long sharp quills",
			"Anteater|I have no teeth at all|I walk on my knuckles|My tongue flicks very fast|I have a long bushy tail|My long snout hoovers up insects",
			"Lemur|We often let the females lead|I sunbathe with my arms spread|I leap between trees with a long tail|Many of us have big bright eyes|I only live wild in Madagascar",
		},
	},
	-- farm animals and pets
	{
		{
			"Cow|I have one stomach with four parts|I chew the same food twice|I can sleep lying or dozing upright|I give lots of milk on farms|I say moo",
			"Pig|I have a great sense of smell|I am clever and can learn tricks|I roll in mud to cool down|My tail is often curly|I say oink",
			"Sheep|My pupils are shaped like rectangles|I can remember many faces|I stick close to my flock|My coat is shorn for wool|I say baa",
			"Horse|I cannot be sick|I can sleep standing up|My baby is called a foal|I wear metal shoes|People ride me and I neigh",
			"Dog|My nose print is one of a kind|I cool down by panting|I can learn many words|I love walks and fetching sticks|I bark and wag my tail",
			"Cat|I cannot taste sweet things|My whiskers help me judge gaps|I sleep most of the day|I often land on my feet|I purr and say meow",
		},
		{
			"Goat|I have no top front teeth|My pupils are flat bars|I am a brilliant climber|I will nibble almost anything|Males often have beards and horns",
			"Chicken|I see colours better than you do|I dust bathe to stay clean|I peck at seeds in the yard|I lay eggs people eat for breakfast|I cluck",
			"Duck|I can sleep with one eye open|I oil my feathers to stay dry|I dabble with my tail in the air|I have webbed feet and a flat bill|I say quack",
			"Donkey|I can remember places for years|I am known for being stubborn|I am a strong pack carrier|I have very long ears|I say hee-haw",
			"Hamster|I can run miles in one night|I am mostly awake at night|I have a very short tail|I stuff food in my cheek pouches|I am a small pet who loves a wheel",
		},
		{
			"Turkey|A flap of skin hangs over my beak|I can see in colour very well|Wild ones roost in trees|Males fan out their tail feathers|I say gobble gobble",
			"Alpaca|I hum to others in my herd|I may spit when I am annoyed|I come from the Andes mountains|I am smaller than my llama cousin|I am kept for my soft fleece",
			"Ferret|A group of us is called a business|I sleep very deeply|I do a bouncy war dance when happy|I have a long bendy body|I am a pet cousin of the polecat",
			"Parrot|I have two toes forward, two back|Some of us live over 60 years|I use my curved beak to climb|I am often bright and colourful|I can copy human speech",
			"Goldfish|I can see some light that you cannot|I have no eyelids|I can learn feeding times|I often live in a tank or pond|I am a small orange pet fish",
		},
	},
	-- birds
	{
		{
			"Penguin|I drink sea water and sneeze out salt|Many of us huddle to keep warm|I slide along on my tummy|I am black and white and waddle|A bird that swims but cannot fly",
			"Owl|My eyes cannot move in their sockets|I fly almost without a sound|I can turn my head very far round|I hunt mostly at night|I say twit twoo",
			"Eagle|My nest is called an eyrie|I can see far better than you|I have strong hooked talons|I soar high on broad wings|I am a huge bird of prey",
			"Flamingo|I feed with my head upside down|My food gives me my colour|I often rest on one leg|I wade on very long thin legs|I am a bright pink bird",
			"Peacock|My train is shed and regrown yearly|I have a loud wailing call|I wear a little crest on my head|My tail feathers have eye spots|I spread a huge shimmering fan",
			"Swan|My baby is called a cygnet|I can be fierce near my nest|I often keep one mate for years|I have a long curved neck|I am a large white bird on lakes",
		},
		{
			"Ostrich|My eye is bigger than my brain|I have only two toes on each foot|I lay the largest eggs of any bird|I cannot fly but run very fast|I am the biggest bird alive",
			"Toucan|I tuck my tail over my head to sleep|I nest in holes in trees|I love fruit|I live in tropical American forests|I have a huge colourful beak",
			"Hummingbird|I cannot really walk|I can fly backwards|My wings make a buzzing sound|I sip nectar from flowers|I am the tiniest kind of bird",
			"Woodpecker|My tongue wraps round my skull|Stiff tail feathers prop me up|I dig grubs out of bark|I climb straight up tree trunks|I drum on wood with my beak",
			"Pigeon|I make a kind of milk for my chicks|I can find my way home from far off|I bob my head as I walk|I am very common in town squares|I coo",
			"Crow|I can remember human faces|I can use sticks as tools|A group of us is called a murder|I am all black and very clever|I say caw",
			"Seagull|I can drink salty water|I stamp the ground to bring up worms|I have webbed feet|I am white and grey by the coast|I may snatch your chips at the beach",
		},
		{
			"Pelican|I often fish in a team|Some of us dive from high up|I am a big water bird|I have a very long bill|I scoop fish in my throat pouch",
			"Puffin|I nest in burrows on cliffs|I can carry many small fish at once|I flap my wings to swim|I am black and white with orange feet|My bright beak looks like a clown's",
			"Vulture|My stomach acid is very strong|Many of us have bald heads|I circle on warm rising air|I have a hooked beak|I eat animals that have already died",
			"Kingfisher|I dig a tunnel nest in a river bank|I have a long dagger beak|I perch quietly above streams|I am bright blue and orange|I dive headfirst to catch small fish",
			"Kiwi|My nostrils are at the tip of my bill|My egg is huge for my size|I have tiny wings and cannot fly|I come from New Zealand|I share my name with a fuzzy fruit",
		},
	},
	-- sea life
	{
		{
			"Shark|I can sense tiny electric signals|My skin feels like sandpaper|My skeleton is made of cartilage|I keep growing new rows of teeth|I am a fish with a famous back fin",
			"Dolphin|I rest one half of my brain at a time|I call my friends by whistles|I breathe through a blowhole|I leap and play near boats|I am a clever, friendly grey swimmer",
			"Octopus|I have three hearts|I can squeeze through tiny gaps|I change colour to hide|I squirt ink to escape|I have eight arms",
			"Whale|I am a mammal that sings|I can stay underwater a long time|I blow a spout when I surface|I have a thick layer of blubber|The blue one is the largest animal",
			"Crab|I can regrow a lost leg|I wear my skeleton outside|I have ten legs|I often walk sideways|I pinch with my two claws",
			"Jellyfish|Some of us can glow|I have no brain or heart|My body is mostly water|I drift along like a soft bell|My trailing tentacles can sting",
		},
		{
			"Seahorse|I have no stomach|My eyes can look two ways at once|I grip seaweed with my tail|The fathers carry the babies|My head looks like a tiny pony",
			"Starfish|I have no brain and no blood|I push my stomach out to eat|I move on hundreds of tube feet|I can regrow a lost arm|I usually have five arms",
			"Seal|I can sleep underwater|I have whiskers that track fish|I have ear holes but no ear flaps|I wriggle on my belly on land|My fluffy babies are called pups",
			"Walrus|My skin can turn pink in the sun|I use my whiskers to find clams|I live in the Arctic|I am huge with flippers|I have two long tusks and a moustache",
			"Lobster|I taste with my legs|I can live for many decades|I hide in rocks on the sea floor|I have two big claws and a long tail|I turn bright red when cooked",
			"Sea Turtle|I shed salty tears|I return to my birth beach|I bury my eggs in sand|I swim with long flippers|I am a reptile with a shell at sea",
		},
		{
			"Stingray|My mouth is on my underside|I am related to sharks|I often hide under the sand|I am flat and flap like wings|I have a barb on my whip tail",
			"Pufferfish|My teeth are fused like a beak|Males of one kind draw sand circles|Many of us are very poisonous|I gulp water when in danger|I blow up into a spiky ball",
			"Squid|I have three hearts and blue blood|Some of us have eyes like plates|I shoot backwards with a water jet|I squirt ink|I have eight arms and two tentacles",
			"Manatee|I replace my teeth all my life|I am a distant cousin of elephants|I graze on sea grass|I live in warm shallow water|I am often called a sea cow",
			"Eel|I can swim backwards|Some of us travel oceans to breed|I often hide in cracks|I am a fish that looks like a snake|Some of my namesakes can give shocks",
			"Swordfish|I warm my eyes to see better|Adults have no teeth|I am a very fast ocean fish|I have a tall fin on my back|My long flat bill looks like a blade",
		},
	},
	-- reptiles and amphibians
	{
		{
			"Crocodile|I swallow stones|I cannot stick out my tongue|I carry my babies in my mouth|My teeth show with my mouth shut|I am a huge snappy reptile",
			"Snake|I smell with my forked tongue|I have no eyelids|I shed my skin in one piece|I swallow my food whole|I have no legs and I hiss",
			"Frog|I drink through my skin|I push food down with my eyes|I start life as a tadpole|I have long jumping legs|I say ribbit",
			"Tortoise|Some of us live over 100 years|I have no teeth|I plod on sturdy legs|I live on land, not in the sea|I hide inside my shell",
		},
		{
			"Chameleon|My eyes move separately|My toes are joined like tongs|My tongue shoots out very far|My tail curls round branches|I am famous for changing colour",
			"Gecko|I clean my eyes with my tongue|I can drop my tail to escape|Many of us chirp at night|I am a small lizard|I can walk up glass",
			"Iguana|I have a third eye on my head|I sneeze out extra salt|A flap of skin hangs under my chin|I bask on branches and eat leaves|I am a big lizard with a spiny back",
			"Toad|I swallow the skin that I shed|I walk or make short hops|I lay eggs in long strings|I like damp shady gardens|I am like a frog with dry bumpy skin",
			"Rattlesnake|I sense heat with pits on my face|My young are born alive|My fangs fold away|I am a venomous snake|I shake the tip of my tail as warning",
		},
		{
			"Cobra|Some of us eat other snakes|I can spread my neck ribs|I raise the front of my body|I am a venomous snake of hot lands|I flare a wide hood",
			"Salamander|I can regrow a lost leg|Many of us breathe through our skin|I like cool damp places|I am an amphibian with a tail|I look like a lizard with moist skin",
			"Komodo Dragon|I smell prey from far with my tongue|I have a venomous bite|I live on a few Indonesian islands|I can bring down a deer|I am the largest lizard alive",
			"Axolotl|I can regrow parts of my heart|I stay young looking all my life|I come from lakes near Mexico City|I have feathery gills on my head|I am a water creature that smiles",
		},
	},
	-- bugs and other small creatures
	{
		{
			"Bee|I have five eyes|I dance to show where food is|I live with a queen|I collect pollen from flowers|I make honey",
			"Ant|I leave a scent trail|I have two stomachs|I can lift many times my weight|I live in a colony with a queen|I am tiny and march to your picnic",
			"Spider|Some of us float away on silk|I have blood that is bluish|I usually have eight eyes|I have eight legs|I spin a web",
			"Butterfly|I taste with my feet|I sip through a curled straw|I was once a caterpillar|I rest with my wings held up|I have big colourful wings",
			"Ladybird|I ooze yellow liquid when scared|I sleep through winter in clusters|I eat lots of greenfly|I am a small round beetle|I am red with black spots",
			"Snail|I have thousands of tiny teeth|I can sleep for very long spells|I leave a silvery trail|My eyes sit on stalks|I carry a spiral shell",
		},
		{
			"Grasshopper|My ears are on my tummy|I sing by rubbing leg on wing|I chew grass and leaves|I have short feelers|I leap huge distances in meadows",
			"Dragonfly|My young live underwater|My eyes cover most of my head|I can hover and fly backwards|I dart about over ponds|I have four long clear wings",
			"Firefly|My young often eat snails|I am really a kind of beetle|I come out on summer evenings|I flash to find a mate|My tail end glows in the dark",
			"Worm|I have five pairs of simple hearts|I breathe through my skin|I make soil healthy|I come up when it rains|I am long, pink and have no legs",
			"Mosquito|Only the females of my kind bite|My young wriggle in still water|I find you by your breath|I whine in your ear at night|My bite leaves an itchy bump",
			"Fly|I taste with my feet|My young are called maggots|I have only one pair of wings|I rub my front legs together|I buzz round your food",
		},
		{
			"Scorpion|I glow under ultraviolet light|I carry my babies on my back|I have eight legs|I have two pincers|My curled tail has a sting",
			"Caterpillar|I have far more muscles than you|I have six true legs and some stubby|I munch leaves all day|I build a chrysalis or cocoon|One day I will grow wings",
			"Praying Mantis|I may have only one ear|I can turn my head to look behind|I sit very still to ambush|I am a green or brown insect|I fold my front legs as if in prayer",
			"Centipede|I usually hide under stones|I have one pair of legs per segment|I am a fast hunter|My first legs inject venom|My name suggests a hundred legs",
			"Moth|My feelers are often feathery|Some adults of my kind never eat|I rest with my wings spread flat|I mostly fly at night|I am drawn to lamps",
		},
	},
}
