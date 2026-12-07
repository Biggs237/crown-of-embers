extends RefCounted
## Every line of dialogue in the slice. "|" splits pages. {name} is replaced with the hero's name.

const TALK := {
	"chancellor": "The Ashen King took the southern provinces in a single winter.|Some say he was a man once. No one living remembers his name, and the old records were burned.",
	"scholar": "The Briar Barrow lies south and west, past the twin ponds and into the deep woods.|Its lower hall is black as pitch. Bring a torch, or you will see no farther than your own nose.",
	"guard_l": "Stay near the walls at first. Thornhares and Capshrooms are mild.|Farther out, and in the woods, the Bramblewolves are not.",
	"guard_r": "Speak with His Majesty whenever you like. He keeps careful count of how much farther you must go to grow stronger.",
	"fire_man": "Steel bounces right off a Pebblecrab.|Fire, though? Fire does not care how thick a shell is.",
	"fallen": "If you fall out there, the Sisters of the chapel will carry you home.|Your purse comes back lighter, mind. Half as heavy, my brother says.",
	"mott": "I helped dig the Barrow when I was a boy, before my beard went white.|Some of its walls are only painted stone. Look for the stones that don't match, and walk right through.",
	"knife": "The smith's Hunting Knife costs 70 gold. Hunt near the walls for a while and it's yours.|A Leather Jerkin after that, and you'll laugh at the wolves.",
	"gate": "Beyond this gate lies Greenvale.|The east bridge turned to solid stone last month. The only roads still open run south and west.",
	"east_sign": "East road to the Marsh of Sighs.|The road beyond is not built yet.|(This is where the slice ends. Thank you for playing!)",
}

const KING_INTRO := "Ah. You came. Rise, {name}, child of Aldren's line.|Three hundred years ago, Aldren the Lightbearer wore the Crown of Embers and drove the dark from this kingdom.|Now the Ashen King has risen in the far south. He broke the Crown into five shards and scattered them.|His curse spreads from his citadel. Fields harden into stone. Rivers stand still. Last month, even our east bridge.|The first shard was seen in the Briar Barrow, south and west of here.|Bring it home, and the curse on our lowlands will break.|Take this purse and these supplies. It is little, I know. Half the treasury turned to stone along with the vault door."

const KING_GIFT := "{name} received 50 gold, 2 Herbs, and a Torch."

const KING_AGAIN := "{name}! To reach the next level you need {xp} more experience.|Go with the embers' grace."

const KING_SHARD := "The shard! I can feel its warmth from my throne.|Look out the window, {name}. The east bridge has woken from stone, rails and all.|Four shards remain. The road east leads to the Marsh of Sighs, and beyond it, much worse.|You have done a great thing today. Rest, then go on."

const KING_AFTER := "The bridge stands again thanks to you, {name}. The Marsh of Sighs waits beyond it."

const WARDEN_INTRO := "A hulk of stone and rust sits on a cracked throne. Its eyes kindle as you step closer.|\"Another of Aldren's blood. I kept his secret for three hundred years.\"|\"I will keep it for three hundred more.\""

const WARDEN_WON := "The Warden crumbles into gravel. Among the stones, something glows.|\"Ask your king,\" it rasps, \"who walked beside Aldren... at the end...\""

const SHARD_GET := "{name} found the first Crown Shard! It is warm, like a coal that refuses to die.|Pale light seeps into the lower hall. The darkness here has lifted."

const DEATH := "{name} has fallen..."

const CHURCH_WAKE := "Rise, {name}. The Sisters found you in the grass and carried you here.|Your wounds are mended. Your purse, I am sorry to say, is lighter by {lost} gold."

const SLICE_END := "END OF THE SLICE|You recovered the first Crown Shard and woke the east bridge.|Play time {time}   Level {level}   Battles {battles}|Thank you for playing Crown of Embers. The Marsh of Sighs, the second shard, and much more are coming in the full game."
