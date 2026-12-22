"""Build data/english/year1..6.json and data/thinking/year1..6.json.

Line format:  question | right answer | wrong | wrong | wrong | explanation
Spelling:     right | wrong | wrong | wrong | example sentence
Reading:      a line starting with # is the passage for the questions under it.

The lists below are the original bank: difficulty (1-3) comes from position.
Files in content/ (english_yN.txt, thinking_yN.txt) add more, grouped under
"@unit level" headers, where level is normal, medium or challenge.
generate_thinking.py adds machine-made, self-checked Thinking skills items.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UNITS = ["Sounds", "Spelling", "Words", "Grammar", "Reading"]
THINKING_UNITS = ["Patterns", "Codes", "Logic", "Arguments", "Analogies", "Problems"]
LEVELS = {"normal": 1, "medium": 2, "challenge": 3}
CONTENT = Path(__file__).resolve().parent / "content"

YEARS = {}

YEARS[1] = {
"Sounds": r"""
Which word starts with the same sound as "sun"?|sock|fan|top|milk|Sun and sock both start with s.
Which word starts with the same sound as "ball"?|bat|dog|pen|cup|Ball and bat both start with b.
Which word ends with the same sound as "cat"?|hat|cap|can|car|Cat and hat both end with t.
Which word rhymes with "dog"?|frog|dig|cat|duck|Dog and frog both end in -og.
Which word rhymes with "cake"?|lake|cup|kick|cook|Cake and lake both end in -ake.
Which word rhymes with "night"?|light|nine|net|name|Night and light both end in -ight.
Which word starts with "sh"?|ship|chip|sip|skip|Ship starts with the sound sh.
Which word starts with "ch"?|chair|share|car|three|Chair starts with the sound ch.
Which word ends with "ng"?|ring|rich|rip|rib|Ring ends with the sound ng.
Which word has the long "ee" sound?|tree|bed|ten|red|Tree has a long ee sound.
How many syllables (beats) are in "banana"?|3|1|2|4|Ba-na-na has 3 beats.
How many syllables (beats) are in "rabbit"?|2|1|3|4|Rab-bit has 2 beats.
""",
"Spelling": r"""
said|sed|sayd|siad|"Come here," said Mum.
they|thay|thei|tey|They are my friends.
have|hav|haev|hve|I have a red hat.
went|wennt|wnet|wentt|We went to the park.
like|liek|lik|lyke|I like apples.
play|plai|pley|paly|Let's play a game.
house|howse|hous|huose|My house is blue.
because|becos|becuase|becorse|I smiled because I was happy.
friend|freind|frend|frand|Sam is my friend.
school|skool|scool|shcool|We walk to school.
little|littel|litle|lital|The kitten is little.
where|wher|whare|wheer|Where is my shoe?
""",
"Words": r"""
What is the opposite of "hot"?|cold|warm|big|sunny|Cold is the opposite of hot.
What is the opposite of "up"?|down|on|over|high|Down is the opposite of up.
What is the opposite of "happy"?|sad|glad|kind|funny|Sad is the opposite of happy.
Which word means the same as "big"?|large|tiny|thin|short|Large means big.
Which word means the same as "quick"?|fast|slow|late|soft|Fast means quick.
Which word is an animal?|horse|table|spoon|shirt|A horse is an animal.
Which word is a colour?|purple|apple|jump|seven|Purple is a colour.
Which word is something you wear?|jumper|carrot|window|pencil|You wear a jumper.
What is a baby dog called?|puppy|kitten|calf|chick|A baby dog is a puppy.
What is a baby kangaroo called?|joey|puppy|foal|lamb|A baby kangaroo is a joey.
Where would you find lots of books to borrow?|library|bakery|garage|pool|You can borrow books from a library.
Which word means "very cold"?|freezing|boiling|dusty|quiet|Freezing means very cold.
""",
"Grammar": r"""
Which letter is a capital letter?|B|b|d|p|B is a capital letter.
What goes at the end of this sentence?\nThe dog ran home|. (full stop)|? (question mark)|, (comma)|nothing|A telling sentence ends with a full stop.
What goes at the end of this sentence?\nWhere is my bag|? (question mark)|. (full stop)|, (comma)|nothing|An asking sentence ends with a question mark.
Choose the best word.\nI ___ a book.|read|reads|reading|to read|We say "I read".
Choose the best word.\nThe cat ___ on the mat.|sits|sit|sitting|to sit|One cat sits.
Which word is a doing word (verb)?|run|chair|blue|happy|Run is something you do.
Which word is a naming word (noun)?|table|jump|soft|quickly|A table is a thing, so it is a noun.
One dog, two ___|dogs|dog|doges|dogging|We add s to show more than one.
One fox, two ___|foxes|foxs|fox|foxies|We add es after x.
Which sentence is written correctly?|My name is Tom.|my name is Tom.|My name is tom.|My name is Tom|Start with a capital, use a capital for a name, and end with a full stop.
Yesterday I ___ to the beach.|went|go|goes|going|Yesterday is in the past, so we use went.
Which word describes the ball?\nThe red ball rolled away.|red|ball|rolled|away|Red tells us what the ball looks like.
""",
"Reading": r"""
#Pip is a small green frog. Pip lives in a pond. He likes to sit on a big leaf and eat flies.
What colour is Pip?|green|brown|red|blue|The story says Pip is a small green frog.
Where does Pip live?|in a pond|in a tree|in a house|in a shoe|The story says Pip lives in a pond.
What does Pip eat?|flies|leaves|fish|apples|He likes to eat flies.
#Mia lost her yellow hat. She looked under the bed. She looked in the car. Then she saw her dog Max. Max was asleep on the hat!
What did Mia lose?|her hat|her dog|her car|her bed|Mia lost her yellow hat.
Where did Mia look first?|under the bed|in the car|at school|in the bath|First she looked under the bed.
Where was the hat?|under the dog|under the bed|in the car|on Mia's head|Max was asleep on the hat, so it was under him.
#It was raining. Ben put on his boots and his coat. He jumped in a big puddle. Splash! Ben laughed. Then he did it again.
What was the weather like?|wet|sunny|snowy|hot|It was raining, so it was wet.
What did Ben do in the puddle?|He jumped.|He slept.|He swam.|He fished.|He jumped in a big puddle.
How did Ben feel?|happy|angry|scared|sleepy|Ben laughed and did it again, so he was happy.
#A wombat is an Australian animal. It has short legs and strong claws. It digs a long hole called a burrow. Wombats sleep in the day and eat grass at night.
What is a burrow?|a hole|a claw|a kind of grass|a baby wombat|The text says the hole is called a burrow.
When do wombats eat?|at night|at lunch time|in the morning|never|Wombats eat grass at night.
What helps a wombat dig?|strong claws|long legs|big ears|a long tail|Strong claws are good for digging.
""",
}

YEARS[2] = {
"Sounds": r"""
Which word rhymes with "chair"?|bear|cheer|chart|hear|Chair and bear end with the same sound.
Which word rhymes with "blue"?|shoe|blow|show|bun|Blue and shoe end with the same sound.
Which word has the same middle sound as "rain"?|cake|ran|run|ring|Rain and cake both have a long a sound.
Which word has the same middle sound as "boat"?|home|hot|boot|bought|Boat and home both have a long o sound.
Which word starts with a silent letter?|knee|kite|king|kick|The k in knee is silent.
Which word has a soft "c" that sounds like s?|city|cat|cup|cold|The c in city sounds like s.
How many syllables are in "elephant"?|3|2|4|1|El-e-phant has 3 syllables.
Which word starts with the same sound as "phone"?|fish|pot|pen|hop|The ph in phone sounds like f.
Which word has the same vowel sound as "bird"?|turn|bid|ride|barn|The ir in bird and the ur in turn sound the same.
Which word has the same vowel sound as "cow"?|cloud|crow|cool|coat|Cow and cloud have the same ow sound.
Which word does NOT rhyme with "day"?|key|they|weigh|play|Key sounds like "kee".
Which letter is silent in "lamb"?|b|l|a|m|We say "lam". The b is silent.
""",
"Spelling": r"""
again|agen|agian|agane|Let's do it again.
people|peeple|poeple|peopel|Many people came.
would|wuld|woud|wood've|Would you like one?
water|worter|watter|wata|I drink water.
many|meny|manny|mainy|How many do you have?
before|befour|befor|bifore|Wash your hands before lunch.
animal|aminal|animel|annimal|A koala is an animal.
birthday|birfday|brithday|berthday|Happy birthday!
favourite|favrite|favourit|faverite|Blue is my favourite colour.
beautiful|beutiful|beautifull|butiful|What a beautiful sunset!
different|diffrent|diferent|differant|We have different bags.
thought|thort|thougt|thawt|I thought about it.
""",
"Words": r"""
What is the opposite of "early"?|late|soon|first|quick|Late is the opposite of early.
What is the opposite of "empty"?|full|small|open|light|Full is the opposite of empty.
What is the opposite of "noisy"?|quiet|loud|angry|busy|Quiet is the opposite of noisy.
Which word means nearly the same as "begin"?|start|finish|stop|wait|Start means begin.
Which word means nearly the same as "scared"?|frightened|brave|tired|hungry|Frightened means scared.
Which two words make "rainbow"?|rain + bow|ra + inbow|rainb + ow|rai + nbow|Rainbow is a compound word: rain + bow.
Which word is a compound word?|sunflower|garden|yellow|flower|Sunflower is sun + flower.
Add "un" to "happy". What does "unhappy" mean?|not happy|very happy|happy again|almost happy|Un- means not.
Which word fits?\nThe sky is ___ today.|blue|blew|blow|bloom|Blue is the colour. Blew is what the wind did.
Which word fits?\nI can ___ the sea.|see|sea|seed|seat|See is what eyes do. Sea is the water.
Someone who writes books is an ___|author|actor|artist|athlete|An author writes books.
Which word comes first in the dictionary?|apple|banana|carrot|date|A comes before b, c and d.
""",
"Grammar": r"""
Choose the best word.\nWe ___ playing outside.|are|is|am|be|We are. He is. I am.
Choose the best word.\nShe ___ to school every day.|walks|walk|walking|to walk|She walks. They walk.
Which word is an adjective (describing word)?\nThe fluffy kitten slept.|fluffy|kitten|slept|the|Fluffy describes the kitten.
Which word is the verb?\nThe bird sang a song.|sang|bird|song|the|Sang is what the bird did.
One baby, two ___|babies|babys|babyes|baby|Change y to i and add es.
One child, two ___|children|childs|childes|childrens|Children is a special plural.
Yesterday we ___ a cake.|made|make|makes|making|Made is the past tense of make.
Which word needs a capital letter?\nwe visited perth on a hot day.|perth|visited|hot|day|Perth is the name of a place.
"I am" can be shortened to ___|I'm|Im|I'am|Iam|The apostrophe shows where the a was.
Which joining word fits best?\nI wore a coat ___ it was cold.|because|but|or|so that|Because gives the reason.
Which sentence is a question?|Can you swim?|I can swim.|Swim to me!|You swim well.|A question asks something.
Where do the commas go?|I bought milk, eggs and bread.|I, bought milk eggs and bread.|I bought, milk eggs, and bread.|I bought milk eggs and, bread.|Commas separate things in a list.
""",
"Reading": r"""
#Noah planted a seed in a pot. He gave it water every day. For a week, nothing happened. Noah did not give up. On the ninth day, a tiny green shoot popped out of the soil.
What did Noah give the seed?|water|milk|food|a blanket|He gave it water every day.
What popped out of the soil?|a green shoot|a worm|a flower|a stone|A tiny green shoot popped out.
Which word best describes Noah?|patient|lazy|angry|careless|He kept caring for the seed and did not give up.
#Echidnas are covered in sharp spines. When an echidna is scared, it curls into a ball. It has a long sticky tongue for catching ants. A baby echidna is called a puggle.
What does an echidna do when it is scared?|curls into a ball|climbs a tree|runs fast|sings|It curls into a ball.
What is a puggle?|a baby echidna|a sharp spine|a kind of ant|a sticky tongue|A baby echidna is called a puggle.
Why is a sticky tongue useful?|It helps catch ants.|It keeps it warm.|It helps it swim.|It scares dogs.|The ants stick to the tongue.
#"Hurry up, Zara!" called Dad. Zara grabbed her bag and ran to the bus stop. She looked down. One shoe was red and one shoe was blue! Zara giggled. "It is a new fashion," she said.
Where did Zara run?|to the bus stop|to the beach|to her room|to the shop|She ran to the bus stop.
What was funny?|Her shoes did not match.|She forgot her bag.|Dad was asleep.|The bus was blue.|One shoe was red and one was blue.
Why did Zara put on the wrong shoes?|She was in a hurry.|She had no other shoes.|Dad told her to.|She lost her bag.|Dad called "Hurry up", so she was rushing.
#To make a fruit stick, first wash the fruit. Next, ask an adult to help you cut it. Then push the pieces onto a stick. Last, put it in the fridge to get cold.
What do you do first?|wash the fruit|cut the fruit|get a stick|open the fridge|The first step is to wash the fruit.
Who should help you cut?|an adult|a baby|a pet|nobody|The text says to ask an adult.
What kind of text is this?|instructions|a poem|a letter|a story about a pet|It tells you the steps for making something.
""",
}

YEARS[3] = {
"Sounds": r"""
Which word has a silent "w"?|write|water|window|winter|We say "rite". The w is silent.
How many syllables are in "adventure"?|3|2|4|5|Ad-ven-ture has 3 syllables.
Which word rhymes with "eight"?|late|height|light|eat|Eight sounds like "ate", which rhymes with late.
Which word has the same vowel sound as "shook"?|put|shoot|moon|hut|Shook and put have the same short oo sound.
In which word does "ea" sound like the "e" in "bed"?|bread|bead|beach|team|Bread sounds like "bred".
Which word has a silent "t"?|castle|carton|master|winter|We say "cas-sel". The t is silent.
Which letters make the "f" sound in "laugh"?|gh|au|la|ug|The gh in laugh sounds like f.
Which word has a soft "g" that sounds like j?|giant|garden|goat|glass|The g in giant sounds like j.
Which word sounds exactly the same as "flower"?|flour|floor|flavour|flow|Flour is used for baking. They sound the same.
Which word has 4 syllables?|caterpillar|butterfly|spider|dragonfly|Cat-er-pil-lar has 4 syllables.
In which word does "ch" sound like k?|school|chair|cheese|lunch|The ch in school sounds like k.
Which word does NOT rhyme with "bough" (a tree branch)?|cough|cow|now|how|Bough rhymes with cow. Cough sounds like "coff".
""",
"Spelling": r"""
caught|cort|cought|caugt|I caught the ball.
enough|enuff|enouth|enogh|We have enough food.
believe|beleive|belive|beleeve|I believe you.
surprise|suprise|surprize|serprise|What a surprise!
probably|probaly|probly|probebly|It will probably rain.
important|importent|inportant|importint|Sleep is important.
through|throo|thruogh|throught|We walked through the gate.
island|iland|ilsand|eyeland|Tasmania is an island.
library|libary|libery|librery|I borrow books from the library.
calendar|calender|calandar|calinder|Mark it on the calendar.
February|Febuary|Februery|Feburary|February comes after January.
separate|seperate|seprate|separete|Put them in separate bags.
""",
"Words": r"""
Which word means nearly the same as "enormous"?|huge|tiny|narrow|quiet|Huge and enormous both mean very big.
What is the opposite of "ancient"?|modern|old|broken|dusty|Ancient means very old. Modern means new.
What does "re-" mean in "rebuild"?|again|not|before|under|Rebuild means build again.
What does "careless" mean?|without care|full of care|caring again|very careful|-less means without.
Which word fits?\nThe children put on ___ hats.|their|there|they're|thier|Their shows the hats belong to them.
Which word fits?\nI have ___ much homework.|too|to|two|tow|Too means more than enough.
Which word is a better choice than "said" for a very soft voice?|whispered|shouted|roared|cheered|To whisper is to speak very softly.
A group of sheep is called a ___|flock|pack|school|swarm|We say a flock of sheep.
"It's raining cats and dogs" means ___|it is raining heavily|pets are falling|it is sunny|the pets are wet|It is a saying for very heavy rain.
Which word means "to look at closely"?|examine|ignore|whistle|wander|To examine is to look closely.
Which phrase is a simile?|as brave as a lion|the brave lion|lions are brave|be brave|A simile compares using as or like.
Which word comes first in the dictionary?|grape|grass|great|green|Compare letter by letter: gra-p comes before gra-s.
""",
"Grammar": r"""
Which word is an adverb (tells how)?\nThe snail moved slowly.|slowly|snail|moved|the|Slowly tells how the snail moved.
Which word is a pronoun?\nTom lost his key, so he called Mum.|he|Tom|key|called|He stands in place of Tom.
Choose the best word.\nThe boys ___ late yesterday.|were|was|is|are|More than one boy, in the past: were.
Choose the best word.\nI have ___ my lunch.|eaten|ate|eat|eated|After have, we use eaten.
"Do not" can be shortened to ___|don't|do'nt|dont|don,t|The apostrophe takes the place of the missing o.
One leaf, two ___|leaves|leafs|leafes|leavs|Change f to v and add es.
Which shows that the bike belongs to Amy?|Amy's bike|Amys bike|Amys' bike|Amy bike's|Add an apostrophe and s to the owner's name.
Which sentence uses speech marks correctly?|"Look out!" yelled Sam.|Look out! "yelled Sam."|"Look out! yelled Sam."|Look "out!" yelled Sam.|Speech marks go around the words that are spoken.
Which joining word fits best?\nI wanted to swim, ___ the pool was closed.|but|because|or|so|But joins two ideas that go against each other.
Choose the best word.\nThis is the ___ cake I have ever eaten.|best|goodest|most good|better|Good, better, best.
Which is a complete sentence?|The dog barked loudly.|Under the old bridge.|Running very fast.|The big brown dog.|It has someone (the dog) doing something (barked).
Which word is a preposition (tells where)?\nThe cat hid behind the couch.|behind|cat|hid|couch|Behind tells where the cat hid.
""",
"Reading": r"""
#Every winter, humpback whales swim north along the coast of Australia. They leave the icy water near Antarctica to have their babies in warm water. In spring they swim back south with their calves. The whole trip can be 10 000 kilometres.
Why do the whales swim north?|to have babies in warm water|to find ice|to race ships|to sleep all winter|They have their babies in warm water.
What is a calf in this text?|a baby whale|a baby cow|part of a leg|a warm sea|The calves are the whales' babies.
When do they swim back south?|in spring|in winter|at night|in autumn|In spring they swim back south.
#Leo stared at the diving board. His legs shook. "You don't have to," said his sister. Leo climbed the ladder, took a deep breath and closed his eyes. Splash! When he came up, he was grinning. "Again!" he shouted.
How did Leo feel at first?|nervous|bored|sleepy|angry|His legs shook, which shows he was nervous.
How did Leo feel at the end?|proud and excited|sad|lonely|cross|He was grinning and wanted to go again.
What is the main idea?|Trying something scary can feel great.|Pools are too deep.|Sisters are bossy.|Never climb ladders.|Leo was scared, tried it, and loved it.
#Dear Grandma, Thank you for the paint set. I have already painted three pictures. The best one is a picture of your garden. I will give it to you when we visit on Sunday. Love, Aisha
Why did Aisha write this letter?|to say thank you|to ask for money|to say sorry|to tell a joke|It starts with "Thank you for the paint set."
What will Aisha give Grandma?|a picture of the garden|a paint set|three flowers|a letter from Mum|She will give her the picture of the garden.
When will Aisha see Grandma?|Sunday|Saturday|today|next year|They will visit on Sunday.
#Bees are busy workers. A bee visits flowers to collect a sweet juice called nectar. As it moves, it carries yellow dust, called pollen, from flower to flower. This helps plants make seeds and fruit. Without bees, we would have fewer apples and almonds.
What is nectar?|a sweet juice|yellow dust|a kind of bee|a seed|The text says nectar is a sweet juice.
How do bees help plants?|They carry pollen between flowers.|They water them.|They eat the leaves.|They plant seeds in soil.|Moving pollen helps plants make seeds and fruit.
Why might there be fewer apples without bees?|Plants need pollen moved to make fruit.|Bees plant apple trees.|Apples are made of honey.|Bees scare birds away.|Pollen must move between flowers for fruit to grow.
""",
}

YEARS[4] = {
"Sounds": r"""
Which word has a silent "h"?|honest|happy|hungry|hotel|We say "on-est". The h is silent.
How many syllables are in "information"?|4|3|5|2|In-for-ma-tion has 4 syllables.
Which word ends with the same sound as "station"?|ocean|statue|steak|stair|Both end with a "shun" sound.
Which word sounds exactly the same as "piece"?|peace|pies|pace|press|Peace and piece are homophones.
Which word has a silent "g"?|gnome|grape|finger|goal|We say "nome". The g is silent.
In which word does "y" sound like a short "i"?|gym|sky|yellow|baby|Gym sounds like "jim".
Which word rhymes with "though"?|snow|through|tough|cow|Though rhymes with snow.
Which word has the same vowel sound as "caught"?|port|cat|coat|count|Caught and port have the same "or" sound.
In which word does "ch" sound like "sh"?|chef|chest|chorus|cheese|Chef sounds like "shef".
Which word has the stress on the second syllable?|today|table|summer|kitchen|We say to-DAY.
Which word has a silent "b"?|doubt|double|robot|bubble|We say "dowt". The b is silent.
Which word does NOT have the "ur" sound in "nurse"?|beard|earth|word|bird|Beard sounds like "beerd".
""",
"Spelling": r"""
weird|wierd|weard|weerd|That is a weird noise.
height|hight|heigth|hieght|Measure your height.
business|buisness|busness|bussiness|She runs a small business.
knowledge|knowlege|nowledge|knowladge|Reading builds knowledge.
disappear|dissappear|disapear|dissapear|Watch the coin disappear.
environment|enviroment|enviornment|envirenment|Look after the environment.
receive|recieve|receeve|reseive|Did you receive my letter?
centimetre|centermetre|centimeater|sentimetre|It is one centimetre long.
difficult|dificult|difficalt|diffacult|The puzzle was difficult.
experience|experiance|expirience|exsperience|It was a great experience.
necessary|neccessary|necesary|neccesary|Is it necessary to shout?
government|goverment|govermant|governmant|The government makes laws.
""",
"Words": r"""
Which word means nearly the same as "exhausted"?|very tired|very hungry|excited|early|Exhausted means very tired.
What is the opposite of "generous"?|selfish|kind|rich|careful|Generous people share. Selfish people do not.
What does "mis-" mean in "misunderstand"?|wrongly|again|before|fully|To misunderstand is to understand wrongly.
Which word fits?\nThe cold weather will ___ our plans.|affect|effect|infect|reflect|Affect is the verb. Effect is usually the noun.
Which word fits?\n___ going to be late!|You're|Your|Yore|You|You're is short for you are.
What does "reluctant" mean?|not wanting to|very happy to|able to|about to|If you are reluctant, you do not really want to do it.
Which sentence uses a metaphor?|The classroom was a zoo.|The classroom was noisy.|The class visited a zoo.|The room was like a zoo.|A metaphor says one thing is another, without like or as.
Which phrase uses alliteration?|seven silly snakes|a long snake|the snake slept|snakes and lizards|Alliteration repeats the first sound.
To "break the ice" means to ___|help people start talking|smash something|feel cold|make a mistake|It means to help people feel relaxed with each other.
Which word comes from "sign"?|signature|singer|sight|single|A signature is the way you sign your name.
Which word means "happening once a year"?|annual|daily|monthly|rare|An annual event happens every year.
Which word is strongest?|furious|annoyed|cross|grumpy|Furious means extremely angry.
""",
"Grammar": r"""
Which word is the conjunction (joining word)?\nWe stayed inside although it was sunny.|although|stayed|inside|sunny|Although joins the two parts.
Choose the best word.\nNeither of them ___ ready.|is|are|were|be|Neither means not one, so we use is.
Which is the correct past tense?\nShe has ___ a letter.|written|wrote|write|writed|After has, we use written.
Which shows one dog with many toys?|the dog's toys|the dogs toys|the dogs' toys'|the dog toy's|One owner: add 's.
Where should the comma go?|After lunch, we played chess.|After, lunch we played chess.|After lunch we, played chess.|After lunch we played, chess.|Use a comma after the opening words.
Which sentence is in the future tense?|We will visit Hobart.|We visited Hobart.|We are in Hobart.|We were visiting Hobart.|Will shows the future.
Which is a noun group?|the three tiny birds|flew away quickly|very slowly|jumped and ran|It names a thing (birds) and describes it.
Which word is an adverb?\nShe carefully opened the old box.|carefully|opened|old|box|Carefully tells how she opened it.
Which sentence is correct?|Sam and I went home.|Me and Sam went home.|Sam and me went home.|I and Sam went home.|Take Sam out: "I went home" sounds right.
Which sentence is a command?|Close the door.|The door is closed.|Is the door closed?|What a big door!|A command tells someone what to do.
Choose the best word.\nThe girl ___ won the race is my cousin.|who|which|what|whose|Use who for people.
Which sentence has correct speech punctuation?|"I'm hungry," said Ava.|"I'm hungry" said Ava.|"I'm hungry," Said Ava.|"I'm hungry, said Ava."|The comma goes inside the speech marks, and said has a small s.
""",
"Reading": r"""
#Uluru is a huge sandstone rock in the centre of Australia. It is 348 metres high, and most of it is hidden underground. It is a sacred place for the Anangu people, who have cared for it for thousands of years. At sunset the rock seems to glow red.
What is Uluru made of?|sandstone|ice|gold|clay bricks|The text says it is a huge sandstone rock.
What does "sacred" mean here?|very special and respected|scary|made of sand|hidden|A sacred place is deeply important to people.
Which is a fact from the text?|Uluru is 348 metres high.|Uluru is the prettiest rock.|Everyone should visit.|Red is the best colour.|A fact can be checked. The others are opinions.
#The old house at the end of Fern Street had been empty for years. Its windows were like tired eyes. Ruby pushed the gate and it screamed on its rusty hinges. Something moved behind the curtain. Ruby's heart thumped. Then a ginger cat leapt onto the sill and yawned.
What made the gate "scream"?|rusty hinges|Ruby|the cat|the wind|It screamed on its rusty hinges.
Which words are a simile?|like tired eyes|a ginger cat|for years|the old house|Like tired eyes compares windows to eyes.
What was behind the curtain?|a cat|a person|a ghost|nothing|A ginger cat leapt onto the sill.
#Should our school have a vegetable garden? I think we should. First, students would learn how food grows. Second, the canteen could use the vegetables. Some people say it is too much work, but if each class helps for ten minutes a week, the job will be easy.
What is the writer trying to do?|persuade people|tell a story|give a recipe|describe a holiday|The writer gives reasons to change people's minds.
How does the writer answer the "too much work" problem?|Each class helps a little.|Teachers do it all.|Buy vegetables instead.|Make the garden smaller.|Each class would help for ten minutes a week.
Who could use the vegetables?|the canteen|the library|the bus driver|the zoo|The canteen could use them.
#A boomerang is a curved piece of wood. Aboriginal people have made boomerangs for thousands of years. Not all of them come back! Many were heavy and were used for hunting. The returning kind is lighter and spins through the air in a circle.
What is surprising in this text?|Not all boomerangs come back.|Boomerangs are curved.|They are made of wood.|They can spin.|Many people think every boomerang returns.
What were heavy boomerangs used for?|hunting|cooking|writing|swimming|Many were heavy and were used for hunting.
How is the returning kind different?|It is lighter.|It is heavier.|It is square.|It is made of metal.|The returning kind is lighter.
""",
}

YEARS[5] = {
"Sounds": r"""
Which word has a silent "p"?|receipt|recipe|repeat|carpet|We say "re-seet". The p is silent.
How many syllables are in "refrigerator"?|5|4|6|3|Re-frig-er-a-tor has 5 syllables.
Which word sounds the same as "principle"?|principal|prince|principally|print|They are homophones with different meanings.
Which word rhymes with "bruise"?|lose|rose|rise|loose|Bruise and lose both end with an "ooze" sound.
Which word has a silent "n"?|autumn|under|return|nature|We say "aw-tum". The n is silent.
Which word sounds the same as "allowed"?|aloud|alloyed|alone|loud|Aloud means out loud.
In which word does "ough" sound like "uff"?|rough|dough|bought|through|Rough sounds like "ruff".
Which word has the stress on the first syllable?|photograph|photographer|photography|photographic|We say PHO-to-graph.
In which word does "ei" have the same sound as in "vein"?|reign|ceiling|height|their|Reign sounds like "rain".
Which word has a silent "s"?|aisle|listen|insect|lesson|Aisle sounds like "isle" or "I'll".
Which word sounds the same as "stationary"?|stationery|station|statue|stationed|Stationery is paper and pens.
In which word does "ch" sound like k?|orchestra|orchard|archer|bench|Orchestra sounds like "or-kes-tra".
""",
"Spelling": r"""
definitely|definately|definitly|defiantely|I will definitely come.
rhythm|rythm|rhythem|rythym|Clap to the rhythm.
embarrass|embarass|embaras|embarras|Don't embarrass me!
accommodate|accomodate|acommodate|acomodate|The room can accommodate six.
argument|arguement|argumant|arguemant|They had an argument.
occurred|occured|ocurred|ocured|It occurred last night.
immediately|immediatly|imediately|immedietly|Come here immediately.
restaurant|restaraunt|resturant|restarant|We ate at a restaurant.
temperature|temprature|temperture|tempriture|The temperature is 30 degrees.
parliament|parliment|parlament|parlaiment|Parliament meets in Canberra.
privilege|priviledge|privelege|privlege|It is a privilege to be here.
conscience|concience|consience|conshence|My conscience is clear.
""",
"Words": r"""
What does "transparent" mean?|see-through|very heavy|moving|colourful|You can see through something transparent.
What is the opposite of "expand"?|shrink|grow|stretch|explain|Expand means get bigger. Shrink means get smaller.
Which prefix makes "possible" mean "not possible"?|im-|un-|dis-|non-|The word is impossible.
"Tele" means far. What does a telescope help you do?|see far away|hear music|measure heat|write quickly|Tele (far) + scope (look).
Which word fits?\nThe school ___ gave a speech.|principal|principle|princess|prints|The principal leads the school. A principle is a rule or belief.
Which sentence uses personification?|The wind whispered my name.|The wind was strong.|The wind was like ice.|It was windy at noon.|Whispering is something a person does.
What does "inevitable" mean?|certain to happen|impossible|easy to see|very old|Something inevitable cannot be avoided.
Which word is closest in meaning to "persevere"?|keep trying|give up|look around|show off|To persevere is to keep going when it is hard.
"The ball is in your court" means ___|it is your turn to decide|you must play tennis|you lost something|you won the game|The next step is up to you.
Which word has a negative feeling?|stingy|thrifty|careful|sensible|Stingy suggests someone is mean with money.
Which word means "to make something seem bigger than it is"?|exaggerate|examine|exchange|exclude|To exaggerate is to stretch the truth.
What does "bi-" mean in "bicycle" and "biannual"?|two|one|three|half|A bicycle has two wheels.
""",
"Grammar": r"""
Which sentence is in the passive voice?|The cake was eaten by Tim.|Tim ate the cake.|Tim is eating the cake.|Tim will eat the cake.|In the passive, the thing acted on comes first.
Which shows many students owning one room?|the students' room|the student's room|the students room|the students room's|Many owners ending in s: add the apostrophe after the s.
Which part is the main clause?\nWhen the bell rang, everyone cheered.|everyone cheered|when the bell rang|the bell|when|A main clause makes sense by itself.
Choose the best word.\nThe list of names ___ on the desk.|is|are|were|be|The list is one thing, so we use is.
Which word is an abstract noun?|courage|table|river|teacher|You cannot touch courage. It is an idea.
Which sentence uses brackets correctly?|My aunt (a pilot) lives in Cairns.|My aunt a (pilot lives) in Cairns.|(My aunt) a pilot lives in Cairns.|My aunt a pilot (lives in Cairns).|Brackets hold extra information.
Choose the best words.\nIf I ___ more time, I would help.|had|have|has|having|If I had ..., I would ...
Which is correct?|There are fewer cars today.|There are less cars today.|There is fewer cars today.|There is less cars today.|Use fewer for things you can count.
Which sentence is correct?|Its tail is wagging.|It's tail is wagging.|Its' tail is wagging.|It tail is wagging.|Its shows owning. It's means it is.
Which sentence uses a colon correctly?|Bring these: a hat, a towel and lunch.|Bring: these a hat, a towel and lunch.|Bring these a hat: a towel and lunch.|Bring these a hat, a towel: and lunch.|A colon can introduce a list.
Which word is a modal verb (shows how certain)?\nWe might go camping.|might|we|go|camping|Might shows it is possible, not certain.
What is the adjectival clause?\nThe boy who lost his hat is crying.|who lost his hat|the boy|is crying|his hat|It gives more information about the boy.
""",
"Reading": r"""
#The Great Barrier Reef is the largest coral reef system in the world. Corals look like plants, but they are tiny animals. Tiny algae live inside them and give them food and colour. When the sea gets too warm, corals push out the algae and turn white. This is called bleaching. Corals can recover if the water cools in time.
What are corals?|tiny animals|plants|rocks|fish|They look like plants, but they are tiny animals.
What causes bleaching?|water that is too warm|too many fish|strong sunlight on sand|boats painting the coral|When the sea gets too warm, corals push out the algae.
Why does coral turn white?|It loses the algae that give it colour.|It is covered in salt.|It is painted.|It grows too fast.|The algae give the coral its colour.
#Omar read the list twice. His name was not there. Around him, children cheered and hugged. He folded his hands behind his back so nobody could see them shaking. "Congratulations," he told Jess, and he almost meant it. That afternoon he took his soccer ball to the park and practised until the street lights came on.
What has probably happened?|Omar was not picked for a team.|Omar won a prize.|Omar lost his ball.|Omar moved house.|His name was not on the list, and he went to practise soccer.
What does "he almost meant it" suggest?|He was pleased for Jess but still hurt.|He was lying to be cruel.|He did not know Jess.|He was joking.|He tried to be kind while feeling disappointed.
What does the ending show about Omar?|He is determined.|He has given up.|He is afraid of the dark.|He dislikes soccer.|He practised until dark, so he is not giving up.
#In 1851, gold was found near Bathurst in New South Wales. Within months, thousands of people left their jobs to dig for it. Ships arrived from Britain, China and America. Towns grew almost overnight. A few diggers became rich, but many found little. Shopkeepers who sold shovels and food often did better than the miners.
Why did thousands of people leave their jobs?|to look for gold|to build ships|to escape a flood|to open schools|They left to dig for gold.
What does "almost overnight" mean here?|very quickly|only at night|very slowly|in one bed|Towns grew very quickly.
Why did shopkeepers often do better than miners?|Everyone needed to buy their goods.|They found more gold.|They worked at night.|They owned the ships.|Every miner needed food and tools, even without finding gold.
#Screens before bed: good or bad? Many scientists say bright screens can make it harder to fall asleep. An exciting game also keeps your brain busy. On the other hand, some children find a calm audiobook helps them relax. A simple rule is to put bright screens away an hour before bed.
What is this text mainly about?|screens and sleep|how to make games|why books are old|scientists at work|It discusses how screens affect sleep.
Which words show the writer is giving another side?|on the other hand|before bed|a simple rule|many scientists|On the other hand introduces a different view.
What does the writer suggest?|Put screens away an hour before bed.|Never use screens.|Play games in bed.|Sleep less.|That is the simple rule at the end.
""",
}

YEARS[6] = {
"Sounds": r"""
Which word has a silent "c"?|muscle|music|circus|cactus|We say "mus-sel". The c is silent.
How many syllables are in "responsibility"?|6|5|4|7|Re-spon-si-bil-i-ty has 6 syllables.
Which word sounds the same as "compliment"?|complement|complaint|complete|comply|A complement completes something.
Which word has a silent "l"?|salmon|silver|felt|melon|We say "sam-un". The l is silent.
In which word does "qu" sound like k?|mosquito|queen|quick|liquid|Mosquito sounds like "mos-kee-to".
Which word sounds the same as "council"?|counsel|cancel|consul|counter|To counsel is to give advice.
Which word rhymes with "quay" (a place for boats)?|tree|day|buy|grey|Quay sounds like "key".
Which word has the stress on the second syllable?|develop|energy|company|furniture|We say de-VEL-op.
In "I will record a song", how do you say "record"?|re-CORD|REC-ord|reek-ERD|RE-cared|The verb is re-CORD. The noun is REC-ord.
In which word does "x" sound like z?|xylophone|box|exit|mixture|Xylophone starts with a z sound.
Which word has a silent "m"?|mnemonic|memory|summit|column|We say "ne-mon-ic". The first m is silent.
Which word sounds the same as "draught" (a flow of cool air)?|draft|drought|drawn|daughter|Draught is said "draft".
""",
"Spelling": r"""
conscious|concious|consious|conshous|The patient was conscious.
committee|commitee|comittee|committe|The committee met today.
millennium|millenium|milennium|milenium|A millennium is 1000 years.
mischievous|mischievious|mischevous|mischeivous|The puppy was mischievous.
pronunciation|pronounciation|pronunceation|pronounsiation|Check the pronunciation.
occasionally|occasionaly|ocassionally|occassionally|We occasionally eat out.
guarantee|garantee|guarentee|gaurantee|I guarantee it works.
exaggerate|exagerate|exaggarate|exadgerate|Don't exaggerate!
persuade|pursuade|perswade|persaude|Try to persuade them.
sufficient|suficient|sufficiant|suffecient|We have sufficient time.
questionnaire|questionaire|questionnair|questionare|Fill in the questionnaire.
lieutenant|leutenant|lieutenent|liuetenant|The lieutenant gave an order.
""",
"Words": r"""
What does "ambiguous" mean?|having more than one meaning|very clear|large|unfriendly|Something ambiguous can be understood in different ways.
What is the opposite of "optimistic"?|pessimistic|hopeful|realistic|energetic|A pessimistic person expects the worst.
"Bene" means good. What does "beneficial" mean?|helpful|harmful|expensive|boring|Something beneficial does good.
Which word fits?\nPlease ___ my apology.|accept|except|expect|exempt|Accept means take. Except means not including.
Which word fits?\nThe desert was hot and dry, but we ate ___ after dinner.|dessert|desert|deserts|deserted|Dessert is the sweet course.
What does "chronological order" mean?|in order of time|in order of size|from A to Z|by importance|"Chron" means time.
Which sentence uses hyperbole (big exaggeration)?|I've told you a million times!|I told you twice.|I will tell you later.|Tell me once more.|Nobody really says it a million times.
Which word is the most formal?|request|ask for|beg|bug|Request suits formal writing.
What does "reading between the lines" mean?|working out what is not said|reading quickly|reading small print|skipping pages|You find the hidden meaning.
Which word is an antonym of "scarce"?|plentiful|rare|frightened|hidden|Scarce means hard to find. Plentiful means there is lots.
Which word describes "Crash! Bang! Hiss!"?|onomatopoeia|metaphor|simile|rhyme|These words sound like what they mean.
Which word means "to make less severe"?|alleviate|aggravate|accumulate|anticipate|Medicine can alleviate pain.
""",
"Grammar": r"""
Which sentence uses a semicolon correctly?|It was late; we went home.|It was; late we went home.|It was late we; went home.|It; was late we went home.|A semicolon can join two related complete sentences.
Choose the correct word.\nTo ___ did you give the book?|whom|who|whose|who's|Use whom after a preposition such as to.
Which sentence is in the active voice?|The chef cooked the meal.|The meal was cooked by the chef.|The meal was cooked.|The meal is being cooked.|In the active voice, the subject does the action.
Which sentence has a dangling mistake?|Running for the bus, my hat fell off.|As I ran for the bus, my hat fell off.|My hat fell off as I ran.|I ran, and my hat fell off.|It sounds as if the hat was running.
Which sentence is correct?|Each of the boys has a bike.|Each of the boys have a bike.|Each of the boys are riding.|Each of the boys were late.|Each means one at a time, so we use has.
Which sentence uses dashes correctly?|The winner - a Year 6 girl - smiled.|The - winner a Year 6 girl - smiled.|The winner a - Year 6 girl smiled -.|- The winner a Year 6 girl smiled.|A pair of dashes holds extra information.
Which sentence is reported (indirect) speech?|Ali said that he was tired.|"I am tired," said Ali.|Ali said, "I am tired."|"Tired!" said Ali.|Reported speech has no speech marks.
Which word is a nominalisation (a verb turned into a noun)?|discovery|discover|discovered|discovering|Discovery is the noun made from discover.
Which sentence is a complex sentence?|Although it rained, we played.|It rained and we played.|It rained.|We played in the rain.|It has a main clause and a dependent clause.
Choose the correct words.\nShe ___ already left when I arrived.|had|has|have|was|Had left happened before I arrived.
Which comma makes the meaning clear?|Let's eat, Grandma!|Let's eat Grandma!|Lets, eat Grandma!|Let's eat Grandma,|The comma shows we are talking to Grandma.
Which word links two opposite ideas?|however|therefore|similarly|furthermore|However introduces a contrast.
""",
"Reading": r"""
#Eddie Mabo was a Torres Strait Islander man from Mer Island. He was shocked to learn that the law said his family did not own their land. He and others took the matter to court. In 1992, the High Court agreed that Indigenous people had owned land long before the British arrived. Sadly, Mabo had died five months earlier. Mabo Day is marked on 3 June.
What did Eddie Mabo fight for?|recognition of land ownership|a new school|better roads|lower taxes|He wanted the law to recognise that his people owned their land.
Why is the word "sadly" used?|He did not live to see the result.|He lost the case.|He left the island.|The court closed.|He died five months before the decision.
What was decided in 1992?|Indigenous people had owned land before the British came.|Mer Island was sold.|Mabo Day was cancelled.|The law should stay the same.|The High Court agreed with Mabo's argument.
#The kettle clicked off, but Nan did not move. She held the photograph at arm's length, then close, then at arm's length again. "That's him," she said at last. Outside, a magpie warbled. I had a hundred questions. I poured the tea instead, and waited.
What does the narrator decide to do?|give Nan time|ask every question|leave the house|take the photograph|The narrator pours the tea and waits.
How is Nan probably feeling?|lost in memories|bored|hungry|furious|She studies the photo and forgets the kettle.
Why does the author mention the magpie?|to show how quiet the room is|because it is in the photo|to make the story funny|because Nan is afraid of birds|We notice small sounds when a room is silent.
#Some towns have banned plastic bags, and shoppers soon got used to it. Now some people want to ban single-use coffee cups. Supporters say billions of cups end up in landfill because their plastic lining is hard to recycle. Cafe owners worry about the cost and about washing reusable cups. One town is trying a swap system: pay a deposit, return the cup to any cafe and get your money back.
Why are the cups hard to recycle?|They have a plastic lining.|They are too small.|They are made of glass.|They are too hot.|The plastic lining makes recycling hard.
How does the writer treat the topic?|shows more than one side|attacks cafe owners|tells a joke|only gives one view|We read what supporters and cafe owners think.
What is the purpose of the deposit?|to encourage people to return cups|to make coffee cheaper|to pay for plastic bags|to close cafes|You get your money back when you return the cup.
#Octopuses are among the cleverest animals in the sea. They have three hearts and blue blood, and most of their brain cells are in their arms. In aquariums, they have opened jars, solved mazes and even squirted water at lights to switch them off. Yet most live for only one or two years, so almost everything they know must be learned quickly and alone.
Which detail best supports the idea that octopuses are clever?|They have solved mazes.|They have blue blood.|They live one or two years.|They live in the sea.|Solving a maze takes thinking.
What does "yet" signal in the last sentence?|a surprising contrast|an example|a cause|a list|Clever animals might be expected to live longer.
Why must octopuses learn quickly?|Their lives are short.|They have three hearts.|They live in aquariums.|They are slow swimmers.|Most live for only one or two years.
""",
}


def make(year, prefix, unit, n, parts, passage, difficulty, tag=""):
    if unit == "Spelling" and len(parts) == 5:
        stem, options = "Which word is spelled correctly?", parts[:4]
        explain = f"{parts[0]}: {parts[4]}"
    else:
        assert len(parts) == 6, parts
        stem, options, explain = parts[0].replace("\\n", "\n"), parts[1:5], parts[5]
    options = [o.strip() for o in options]
    assert len(set(options)) == 4 and all(options) and explain.strip(), parts
    q = {
        "id": f"{prefix}{year}-{unit.lower()}-{tag}{n:02d}",
        "unit": unit.lower(),
        "difficulty": difficulty,
        "stem": stem.strip(), "options": options, "answer": 1, "explain": explain.strip(),
    }
    if passage: q["passage"] = passage.replace("\\n", "\n")
    return q


def parse(year, unit, block):
    out, passage = [], None
    lines = [l for l in block.strip().split("\n")]
    total = sum(not l.startswith("#") for l in lines)
    for line in lines:
        if line.startswith("#"):
            passage = line[1:]
            continue
        n = len(out)
        out.append(make(year, "en", unit, n + 1, line.split("|"), passage, 1 + n * 3 // total))
    return out


def parse_content(path, prefix, year, units):
    """Questions from a content file, keyed by unit name."""
    found = {u: [] for u in units}
    unit = level = passage = None
    for raw in path.read_text("utf-8").split("\n"):
        line = raw.strip()
        if not line or line.startswith("//"):
            continue
        if line.startswith("@"):
            name, level = line[1:].split()
            unit = next(u for u in units if u.lower() == name.lower())
            passage = None
            continue
        if line.startswith("#"):
            passage = line[1:].strip()
            continue
        qs = found[unit]
        qs.append(make(year, prefix, unit, len(qs) + 1, line.split("|"), passage, LEVELS[level], level[0]))
    return found


def write(out_dir, year, units, questions, seen, earlier):
    # A repeat inside one year is a mistake. The same item in another year is
    # allowed (a child meets it again on moving up) and only counted.
    for q in questions:
        key = (q["stem"], q["options"][0], q.get("passage"))
        assert key not in seen, f"duplicate in year {year}: {q['id']} and {seen[key]}"
        seen[key] = q["id"]
        earlier["repeats"] += key in earlier
    for key in seen:
        earlier[key] = True
        assert not re.search(r"[\u3000-\u9fff]", json.dumps(q, ensure_ascii=False))
    data = {"year": year, "units": [{"id": u.lower(), "name": u} for u in units], "questions": questions}
    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / f"year{year}.json").write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", "utf-8", newline="\n")
    levels = [sum(q["difficulty"] == d for q in questions) for d in (1, 2, 3)]
    print(f"{out_dir.name} year {year}: {len(questions)} questions (normal/medium/challenge {levels})")
    return len(questions)


def main():
    from generate_thinking import generate
    totals, earlier = {"english": 0, "thinking": 0}, {"repeats": 0}
    made_stems = set()
    for year, units in YEARS.items():
        seen = {}
        assert list(units) == UNITS
        extra = {u: [] for u in UNITS}
        path = CONTENT / f"english_y{year}.txt"
        if path.exists():
            extra = parse_content(path, "en", year, UNITS)
        questions = [q for u in UNITS for q in parse(year, u, units[u]) + extra[u]]
        totals["english"] += write(ROOT / "data/english", year, UNITS, questions, seen, earlier)

        written = parse_content(CONTENT / f"thinking_y{year}.txt", "ts", year, THINKING_UNITS)
        made = generate(year, frozenset(made_stems))
        made_stems.update(q["stem"] for qs in made.values() for q in qs)
        questions = [q for u in THINKING_UNITS for q in written[u] + made.get(u, [])]
        for u in THINKING_UNITS:
            assert any(q["unit"] == u.lower() for q in questions), f"thinking year {year} has no {u}"
        totals["thinking"] += write(ROOT / "data/thinking", year, THINKING_UNITS, questions, {}, earlier)
    print(f"Total: {totals['english']} English + {totals['thinking']} Thinking skills = {sum(totals.values())}")
    print(f"Items that also appear in an earlier year: {earlier['repeats']}")


if __name__ == "__main__":
    sys.exit(main())
