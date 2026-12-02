extends RefCounted

## Text and colours shown on the Sorting Hat's house reveal screen.
## Index order matches GameManager.HOUSE_NAMES:
## 0 Gryffindor, 1 Slytherin, 2 Ravenclaw, 3 Hufflepuff.

const CREST_PATH := "res://assets/textures/house_crest_%s.png"

const DATA := [
	{
		"title": "The House of Courage",
		"tagline": "Brave hearts, bold choices, and a willingness to act.",
		"body_one": "Gryffindor is known for bravery and conviction. People drawn to this house are often willing to face challenges, even when the way forward is uncertain. They may be the first to step up when someone needs help or when something feels wrong.",
		"body_two": "Gryffindor courage isn't always dramatic. It can mean speaking honestly, defending someone, or doing what you believe is right despite the risks. Gryffindors can be impulsive, but their boldness is often guided by a strong heart.",
		"founder": "Godric Gryffindor",
		"emblem": "Lion",
		"colours": "Scarlet & Gold",
		"element": "Fire",
		"ink": Color("812434"),
	},
	{
		"title": "The House of Ambition",
		"tagline": "Clear goals, clever thinking, and the determination to succeed.",
		"body_one": "Slytherin values ambition, resourcefulness, and determination. People drawn to this house often know what they want and are willing to work toward it. They can be strategic, adaptable, and skilled at making the most of an opportunity.",
		"body_two": "Slytherin ambition isn't just about winning. It can mean setting a goal, planning carefully, and using your strengths to make it happen. Slytherins may be guarded or competitive, but their persistence helps them turn plans into action.",
		"founder": "Salazar Slytherin",
		"emblem": "Serpent",
		"colours": "Green & Silver",
		"element": "Water",
		"ink": Color("205033"),
	},
	{
		"title": "The House of Wisdom",
		"tagline": "Curious minds, fresh ideas, and a love of learning.",
		"body_one": "Ravenclaw celebrates curiosity, creativity, and independent thought. People drawn to this house enjoy asking questions, exploring new ideas, and finding their own way to understand the world. They may be thoughtful, imaginative, or eager to learn.",
		"body_two": "Ravenclaw is about more than being clever. It means staying curious, thinking for yourself, and being open to new perspectives. Ravenclaws can get caught up in their thoughts, but their imagination often helps them see possibilities others miss.",
		"founder": "Rowena Ravenclaw",
		"emblem": "Eagle",
		"colours": "Blue & Bronze",
		"element": "Air",
		"ink": Color("233d70"),
	},
	{
		"title": "The House of Loyalty",
		"tagline": "Kindness, patience, and the strength to keep showing up.",
		"body_one": "Hufflepuff values fairness, loyalty, and hard work. People drawn to this house are often dependable and considerate. They believe that everyone deserves respect and that meaningful things are worth the effort.",
		"body_two": "Hufflepuff's strength is more than being friendly. It's standing by others, giving people a fair chance, and staying committed when things get difficult. Hufflepuffs may not seek attention, but others know they can count on them.",
		"founder": "Helga Hufflepuff",
		"emblem": "Badger",
		"colours": "Yellow & Black",
		"element": "Earth",
		"ink": Color("694607"),
	},
]
