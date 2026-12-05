class_name MerchantStock
extends Resource
## Ассортимент торговца (экономика этапа 05 — задел на следующие уровни).
## На первом уровне торговцев нет: золото копится в мешочках и пригодится дальше.
##   var stock: MerchantStock = load("res://resources/merchants/xxx.tres")
##   if stock.buy(&"bandage"): ...
## Позиция (Dictionary): id — предмет (инвентарь, экипировка или страница), price — цена,
## amount — сколько даётся за покупку, limit — сколько раз можно купить (0 — без ограничений).

@export var merchant_name := "Торговец"
@export var stock: Array[Dictionary] = []
## Сколько уже куплено: id -> раз (хранится в Progress.done по ключу merchant/<name>/<id>).


func price_of(id: StringName) -> int:
	for e in stock:
		if StringName(e.get("id", "")) == id:
			return int(e.get("price", 0))
	return -1


func bought(id: StringName) -> int:
	return int(Progress.done.get("merchant/%s/%s" % [merchant_name, id], 0))


func can_buy(id: StringName) -> bool:
	for e in stock:
		if StringName(e.get("id", "")) == id:
			var limit := int(e.get("limit", 0))
			return Progress.can_afford(int(e.get("price", 0))) and (limit == 0 or bought(id) < limit)
	return false


func buy(id: StringName) -> bool:
	if not can_buy(id):
		return false
	for e in stock:
		if StringName(e.get("id", "")) == id:
			Progress.spend_gold(int(e.price))
			Progress.add_item(id, int(e.get("amount", 1)))
			Progress.done["merchant/%s/%s" % [merchant_name, id]] = bought(id) + 1
			AudioManager.play_sfx(&"coin", 0.05)
			return true
	return false


## Продажа: половина цены предмета (экипировка — по полю price).
static func sell_value(id: StringName) -> int:
	var e := Progress.get_equipment(id)
	return int(e.price / 2) if e else 0
