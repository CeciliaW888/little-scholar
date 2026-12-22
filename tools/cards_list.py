"""The 48 collectable cards: id, art, name, rarity and a true animal fact.

make_art.py turns this list into art/cards/*.png and lib/cards_data.lua, so
the pictures and the app can never disagree about which cards exist.
"""

# id: (picture in tools/art_cache, name, rarity, fact)
CARDS = {
    "chick": ("baby_chick", "Chirpy the Chick", "common", "A chick can cheep to its mum while it is still inside the egg."),
    "bird": ("bird", "Sky the Bluebird", "common", "Birds are the only animals that have feathers."),
    "duck": ("duck", "Puddles the Duck", "common", "Ducks spread a special oil on their feathers to keep them waterproof."),
    "frog": ("frog", "Hopper the Frog", "common", "Many frogs drink water through their skin instead of their mouth."),
    "snail": ("snail", "Shelly the Snail", "common", "A snail's shell grows bigger along with the snail."),
    "ladybird": ("lady_beetle", "Dotty the Ladybird", "common", "One ladybird can eat thousands of tiny plant pests in its life."),
    "bee": ("honeybee", "Buzz the Bee", "common", "Honeybees dance to tell each other where the flowers are."),
    "butterfly": ("butterfly", "Flutter the Butterfly", "common", "Butterflies taste with their feet."),
    "fish": ("fish", "Splash the Fish", "common", "Fish breathe with gills that take oxygen out of the water."),
    "reef_fish": ("tropical_fish", "Coral the Reef Fish", "common", "More than 1500 kinds of fish live on the Great Barrier Reef."),
    "hamster": ("hamster", "Nibbles the Hamster", "common", "Hamsters carry food in stretchy pouches in their cheeks."),
    "rabbit": ("rabbit", "Hops the Rabbit", "common", "A rabbit's front teeth never stop growing."),
    "chipmunk": ("chipmunk", "Chip the Chipmunk", "common", "Chipmunks store food in underground rooms for winter."),
    "hedgehog": ("hedgehog", "Spike the Hedgehog", "common", "A hedgehog has thousands of spines and rolls into a ball for safety."),
    "pig": ("pig", "Rosie the Pig", "common", "Pigs are clever and can learn to come when their name is called."),
    "sheep": ("ewe", "Woolly the Sheep", "common", "Australia has more sheep than people."),
    "turtle": ("turtle", "Shelby the Turtle", "common", "Sea turtles have lived on Earth since the time of the dinosaurs."),
    "cat": ("cat", "Whiskers the Cat", "uncommon", "Cats can sleep for up to 16 hours a day."),
    "dog": ("dog", "Buddy the Dog", "uncommon", "Every dog's nose print is different, like a fingerprint."),
    "penguin": ("penguin", "Waddles the Penguin", "uncommon", "The smallest penguin in the world, the little penguin, lives in southern Australia."),
    "fox": ("fox", "Rusty the Fox", "uncommon", "Foxes wrap their bushy tails around themselves like a blanket."),
    "raccoon": ("raccoon", "Bandit the Raccoon", "uncommon", "Raccoons feel things with their front paws almost like fingers."),
    "koala": ("koala", "Kip the Koala", "uncommon", "Koalas can sleep up to 20 hours a day."),
    "kangaroo": ("kangaroo", "Bounce the Kangaroo", "uncommon", "A red kangaroo can jump about 8 metres in one hop."),
    "otter": ("otter", "Ollie the Otter", "uncommon", "Sea otters hold hands while they sleep so they don't drift apart."),
    "seal": ("seal", "Sammy the Seal", "uncommon", "Seals can take short naps underwater."),
    "crab": ("crab", "Pinch the Crab", "uncommon", "Most crabs walk sideways because of the way their legs bend."),
    "octopus": ("octopus", "Inky the Octopus", "uncommon", "An octopus has three hearts and blue blood."),
    "parrot": ("parrot", "Polly the Parrot", "uncommon", "Some parrots can learn more than 100 words."),
    "owl": ("owl", "Hoot the Owl", "uncommon", "An owl can turn its head about three quarters of the way around."),
    "panda": ("panda", "Bamboo the Panda", "rare", "A giant panda can spend more than 12 hours a day eating bamboo."),
    "sloth": ("sloth", "Snooze the Sloth", "rare", "Sloths move so slowly that tiny green plants grow in their fur."),
    "flamingo": ("flamingo", "Pinky the Flamingo", "rare", "Flamingos turn pink from the food they eat."),
    "dolphin": ("dolphin", "Echo the Dolphin", "rare", "Dolphins call each other with special whistles, like names."),
    "giraffe": ("giraffe", "Tall Tom the Giraffe", "rare", "A giraffe's tongue is almost half a metre long."),
    "zebra": ("zebra", "Stripes the Zebra", "rare", "No two zebras have exactly the same stripes."),
    "deer": ("deer", "Dash the Deer", "rare", "A male deer grows a new set of antlers every year."),
    "llama": ("llama", "Lulu the Llama", "rare", "Llamas hum to talk to each other."),
    "beaver": ("beaver", "Bucky the Beaver", "rare", "Beavers build dams out of sticks and mud to make their own ponds."),
    "lion": ("lion", "Leo the Lion", "epic", "A lion's roar can be heard about 8 kilometres away."),
    "tiger": ("tiger", "Raja the Tiger", "epic", "Unlike most cats, tigers love to swim."),
    "elephant": ("elephant", "Ellie the Elephant", "epic", "Elephants can recognise themselves in a mirror."),
    "polar_bear": ("polar_bear", "Frost the Polar Bear", "epic", "A polar bear's fur looks white, but its skin is black."),
    "eagle": ("eagle", "Swoop the Eagle", "epic", "Eagles can spot a rabbit from more than a kilometre away."),
    "whale": ("spouting_whale", "Big Blue the Whale", "epic", "The blue whale is the biggest animal that has ever lived."),
    "unicorn": ("unicorn", "Starlight the Unicorn", "legendary", "The unicorn is the national animal of Scotland."),
    "dragon": ("dragon", "Ember the Dragon", "legendary", "The Komodo dragon is a real lizard that can grow 3 metres long."),
    "phoenix": ("phoenix_bird", "Sunny the Phoenix", "legendary", "In old stories, the phoenix is born again from its own ashes."),
}

CARD_ART = {card_id: entry[0] for card_id, entry in CARDS.items()}
