class_name CardData
extends RefCounted
## Defines all 16 Clash Royale cards (Troops, Buildings, and Spells) using Tiny Swords assets.

const DECK_IDS: Array[String] = [
	"knight",
	"archers",
	"pawns",
	"arrows_spell",
	"bomber",
	"barrel",
	"defense_tower",
	"fireball_spell",
	"barracks_house",
	"giant_knight",
	"rage_spell",
	"royal_archer",
	"heal_spell",
	"torch_squad",
	"freeze_spell",
	"champion_knight",
]

const CARDS := {
	"knight": {
		"name": "Şövalye",
		"cost": 3,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "warrior",
		"count": 1,
		"color": "Blue",
		"desc": "Dengeli yakın dövüş savaşçısı",
	},
	"archers": {
		"name": "Okçular",
		"cost": 3,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "archer",
		"count": 2,
		"color": "Blue",
		"desc": "2x uzaktan ok atan birlik",
	},
	"pawns": {
		"name": "İşçi Sürüsü",
		"cost": 2,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "pawn",
		"count": 3,
		"color": "Blue",
		"desc": "3x hızlı ve ucuz birlik",
	},
	"arrows_spell": {
		"name": "Ok Yağmuru",
		"cost": 3,
		"kind": "spell",
		"is_spell": true,
		"radius": 135.0,
		"desc": "Geniş alana ok yağdırır",
	},
	"bomber": {
		"name": "Dinamitçi",
		"cost": 3,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "tnt",
		"count": 1,
		"color": "Blue",
		"desc": "Alan hasarlı dinamit atar",
	},
	"barrel": {
		"name": "Patlayan Varil",
		"cost": 4,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "barrel",
		"count": 1,
		"color": "Blue",
		"desc": "Hızla koşup büyük hasarla patlar",
	},
	"defense_tower": {
		"name": "Okçu Kulesi",
		"cost": 4,
		"kind": "building",
		"is_spell": false,
		"building_type": "deploy_tower",
		"desc": "Bölgeyi koruyan savunma kulesi",
	},
	"fireball_spell": {
		"name": "Bomba Topu",
		"cost": 4,
		"kind": "spell",
		"is_spell": true,
		"radius": 115.0,
		"desc": "Hedef bölgeye yüksek alan hasarı",
	},
	"barracks_house": {
		"name": "Asker Kışlası",
		"cost": 5,
		"kind": "building",
		"is_spell": false,
		"building_type": "deploy_barracks",
		"desc": "Sürekli şövalye/işçi üretir",
	},
	"giant_knight": {
		"name": "Altın Dev",
		"cost": 5,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "giant_warrior",
		"count": 1,
		"color": "Yellow",
		"desc": "Yüksek cana sahip ağır tank",
	},
	"rage_spell": {
		"name": "Öfke Büyüsü",
		"cost": 2,
		"kind": "spell",
		"is_spell": true,
		"radius": 140.0,
		"desc": "Dost birlikleri +%40 hızlandırır",
	},
	"royal_archer": {
		"name": "Kraliyet Okçusu",
		"cost": 4,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "royal_archer",
		"count": 1,
		"color": "Purple",
		"desc": "Uzun menzilli elit keskin nişancı",
	},
	"heal_spell": {
		"name": "İyileştirme",
		"cost": 3,
		"kind": "spell",
		"is_spell": true,
		"radius": 130.0,
		"desc": "Alandaki dost birlikleri iyileştirir",
	},
	"torch_squad": {
		"name": "Meşale Ekibi",
		"cost": 4,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "torch",
		"count": 3,
		"color": "Blue",
		"desc": "3x hızlı meşaleci baskın birliği",
	},
	"freeze_spell": {
		"name": "Dondurma",
		"cost": 4,
		"kind": "spell",
		"is_spell": true,
		"radius": 135.0,
		"desc": "Düşman ve kuleleri 3.5sn dondurur",
	},
	"champion_knight": {
		"name": "Mor Şampiyon",
		"cost": 6,
		"kind": "troop",
		"is_spell": false,
		"unit_type": "champion_warrior",
		"count": 1,
		"color": "Purple",
		"desc": "Çok güçlü zırhlı şampiyon şövalye",
	},
}


static func get_card(card_id: String) -> Dictionary:
	return CARDS.get(card_id, {})


static func get_portrait(card_id: String) -> Texture2D:
	match card_id:
		"knight":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Knights/Troops/Warrior/Blue/Warrior_Blue.png"),
				Vector2i(192, 192), 0, 0
			)
		"archers":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Knights/Troops/Archer/Blue/Archer_Blue.png"),
				Vector2i(192, 192), 0, 0
			)
		"pawns":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Knights/Troops/Pawn/Blue/Pawn_Blue.png"),
				Vector2i(192, 192), 0, 0
			)
		"giant_knight":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Knights/Troops/Warrior/Yellow/Warrior_Yellow.png"),
				Vector2i(192, 192), 0, 0
			)
		"bomber":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Goblins/Troops/TNT/Blue/TNT_Blue.png"),
				Vector2i(192, 192), 0, 0
			)
		"barrel":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Goblins/Troops/Barrel/Blue/Barrel_Blue.png"),
				Vector2i(128, 128), 0, 2
			)
		"defense_tower":
			return load("res://assets/tiny_swords/Factions/Knights/Buildings/Tower/Tower_Blue.png")
		"barracks_house":
			return load("res://assets/tiny_swords/Factions/Knights/Buildings/House/House_Blue.png")
		"arrows_spell":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Knights/Troops/Archer/Arrow/Arrow.png"),
				Vector2i(64, 64), 0, 0
			)
		"fireball_spell":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Goblins/Troops/TNT/Dynamite/Dynamite.png"),
				Vector2i(64, 64), 0, 0
			)
		"rage_spell":
			return load("res://assets/tiny_swords/UI/Icons/Regular_08.png")
		"heal_spell":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Resources/Resources/M_Idle_(NoShadow).png"),
				Vector2i(128, 128), 0, 0
			)
		"freeze_spell":
			return load("res://assets/tiny_swords/UI/Icons/Regular_05.png")
		"royal_archer":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Knights/Troops/Archer/Purple/Archer_Purlple.png"),
				Vector2i(192, 192), 0, 0
			)
		"torch_squad":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Goblins/Troops/Torch/Blue/Torch_Blue.png"),
				Vector2i(192, 192), 0, 0
			)
		"champion_knight":
			return SpriteHelper.single_frame(
				load("res://assets/tiny_swords/Factions/Knights/Troops/Warrior/Purple/Warrior_Purple.png"),
				Vector2i(192, 192), 0, 0
			)
	return load("res://icon.svg")
