extends RefCounted
## Arcade balance, not real-world weapon or armour specifications.
const WEAPONS: Array[Dictionary] = [
	{
		"name": "АК-47",
		"damage": 34.0,
		"mag": 30,
		"interval": 0.10,
		"reload": 2.2,
		"spread": 0.65,
		"bloom": 0.32,
		"color": Color("ac7144")
	},
	{
		"name": "Пистолет",
		"damage": 26.0,
		"mag": 12,
		"interval": 0.28,
		"reload": 1.3,
		"spread": 0.4,
		"bloom": 0.45,
		"color": Color("8597a5")
	},
	{
		"name": "ПП-9",
		"damage": 19.0,
		"mag": 32,
		"interval": 0.065,
		"reload": 1.8,
		"spread": 1.1,
		"bloom": 0.24,
		"color": Color("628f87")
	},
]
const ARMOR_NAMES: Array[String] = [
	"Тканевый жилет",
	"Усиленная куртка",
	"Лёгкий жилет",
	"Разведчик",
	"Патруль",
	"Штурм",
	"Керамика",
	"Тяжёлый жилет",
	"Бастион",
	"Титан",
]


static func armor_capacity(tier: int) -> float:
	return 40.0 + tier * 16.0


static func armor_protection(tier: int) -> float:
	return 0.10 + tier * 0.07
