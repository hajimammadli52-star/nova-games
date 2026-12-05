extends RefCounted
## Server-owned exchange. One save covers both wallets and the listing.
const World = preload("res://data/world.json")
const DATA_PATH := "user://harbor_exchange.cfg"
const STARTER := {"gold":100, "wood":5, "ore":5, "stall":false}
const STALL_PRICE := 25
const DURATIONS := [300, 1800, 3600]
const MAX_LISTINGS := 40
const MAX_OWN_LISTINGS := 5
const MAX_PRICE := 10000
const SAVE_ERROR := "Auksionun vəziyyəti saxlanmadı."
var path: String
var data := ConfigFile.new()
var crypto := Crypto.new()
var load_failed := false

func _init(storage_path: String = DATA_PATH) -> void:
	path = ProjectSettings.globalize_path(storage_path)
	load_failed = FileAccess.file_exists(path) and data.load(path) != OK

func wallet(source: ConfigFile, account: String) -> Dictionary:
	return source.get_value("wallets", account, STARTER).duplicate()

func copy_data() -> ConfigFile:
	var next := ConfigFile.new()
	next.parse(data.encode_to_text())
	return next

func save(next: ConfigFile) -> bool:
	var temporary := path + ".tmp"
	if next.save(temporary) != OK or DirAccess.rename_absolute(temporary, path) != OK:
		return false
	data = next
	return true

func snapshot(account: String, now: int) -> Dictionary:
	var rows := []
	for id in data.get_section_keys("listings") if data.has_section("listings") else PackedStringArray():
		var entry: Dictionary = data.get_value("listings", id)
		rows.append({"id":id, "seller":entry.seller, "material":entry.material, "quantity":entry.quantity,
			"mode":entry.mode, "price":entry.price, "bid":entry.bid, "endsAt":entry.ends,
			"own":entry.owner == account, "leading":entry.bidder == account})
	rows.sort_custom(func(a, b): return a.endsAt < b.endsAt if a.endsAt != b.endsAt else a.id < b.id)
	return {"wallet":wallet(data, account), "listings":rows, "now":now, "stallPrice":STALL_PRICE}

func expire(now: int) -> bool:
	if not data.has_section("listings"):
		return true
	var expired := []
	for id in data.get_section_keys("listings"):
		var entry: Dictionary = data.get_value("listings", id)
		if entry.ends <= now:
			expired.append(id)
	if expired.is_empty():
		return true
	var next := copy_data()
	for id in expired:
		var entry: Dictionary = next.get_value("listings", id)
		if entry.bidder.is_empty():
			return_stock(next, entry)
		else:
			complete_sale(next, entry, entry.bidder, entry.bid)
		next.erase_section_key("listings", id)
	return save(next)

func return_stock(next: ConfigFile, entry: Dictionary) -> void:
	var seller := wallet(next, entry.owner)
	seller[entry.material] += entry.quantity
	next.set_value("wallets", entry.owner, seller)

func complete_sale(next: ConfigFile, entry: Dictionary, account: String, price: int) -> void:
	var buyer := wallet(next, account)
	buyer[entry.material] += entry.quantity
	next.set_value("wallets", account, buyer)
	var seller := wallet(next, entry.owner)
	seller.gold += price
	next.set_value("wallets", entry.owner, seller)

func amount(value: Variant, maximum: int) -> int:
	if (not value is int and not value is float) or value < 1 or value > maximum or value != floor(value):
		return 0
	return int(value)

func respond(account: String, name: String, request: Dictionary, now: int) -> Dictionary:
	if load_failed or not expire(now):
		return {"marketError":SAVE_ERROR, "marketUnavailable":true}
	var kind: String = request.kind
	if kind == "market_status":
		return {"market":snapshot(account, now)}
	var id: Variant = request.get("orderId")
	if not id is String or id.length() < 1 or id.length() > 48 or not id.is_valid_identifier():
		return {"market":snapshot(account, now), "marketError":"Əmr nömrəsi düzgün deyil."}
	var receipts := "orders/" + account
	var terms := {"kind":kind}
	match kind:
		"market_list":
			for field in ["material", "quantity", "price", "mode", "duration"]:
				terms[field] = request.get(field)
		"market_cancel", "market_buy":
			terms["listingId"] = request.get("listingId")
		"market_bid":
			terms["listingId"] = request.get("listingId")
			terms["price"] = request.get("price")
	var payload := JSON.stringify(terms)
	var saved: String = data.get_value(receipts, id, "")
	var error := ""
	if not saved.is_empty():
		if saved != payload:
			error = "Bu əmr nömrəsi artıq istifadə edilib."
	else:
		var next := copy_data()
		error = execute(next, account, name, request, now)
		if error.is_empty():
			next.set_value(receipts, id, payload)
			if not save(next):
				error = SAVE_ERROR
	var response := {"market":snapshot(account, now)}
	if not error.is_empty():
		response["marketError"] = error
	elif not saved.is_empty():
		response["marketNotice"] = "Əmr artıq icra olunub."
	else:
		response["marketNotice"] = "Əmr icra olundu."
	return response

func execute(next: ConfigFile, account: String, name: String, request: Dictionary, now: int) -> String:
	var balance := wallet(next, account)
	match request.kind:
		"market_build":
			if balance.stall or balance.gold < STALL_PRICE:
				return "Köşk tikilib və ya qızıl çatmır."
			balance.stall = true
			balance.gold -= STALL_PRICE
			next.set_value("wallets", account, balance)
			return ""
		"market_list":
			return list_item(next, account, name, balance, request, now)
	var id: Variant = request.get("listingId", "")
	var entry: Dictionary = next.get_value("listings", id, {}) if id is String else {}
	if entry.is_empty():
		return "Elan artıq açıq deyil."
	if request.kind == "market_cancel":
		if entry.owner != account or not entry.bidder.is_empty():
			return "Yalnız təklif gəlməmiş öz elanını geri götürə bilərsən."
		return_stock(next, entry)
		next.erase_section_key("listings", id)
		return ""
	if entry.owner == account:
		return "Öz elanında iştirak edə bilməzsən."
	if request.kind == "market_buy" and entry.mode == "fixed":
		if balance.gold < entry.price:
			return "Qızıl çatmır."
		balance.gold -= entry.price
		next.set_value("wallets", account, balance)
		complete_sale(next, entry, account, entry.price)
		next.erase_section_key("listings", id)
		return ""
	if request.kind == "market_bid" and entry.mode == "bid":
		return place_bid(next, id, entry, account, balance, amount(request.get("price"), MAX_PRICE))
	return "Elan üçün belə əməliyyat yoxdur."

func list_item(next: ConfigFile, account: String, name: String, balance: Dictionary, request: Dictionary, now: int) -> String:
	var material: Variant = request.get("material")
	var quantity := amount(request.get("quantity"), 10)
	var price := amount(request.get("price"), MAX_PRICE)
	var duration := amount(request.get("duration"), DURATIONS.back())
	var mode: Variant = request.get("mode")
	if not balance.stall:
		return "Elan vermək üçün bazar köşkü tik."
	if material not in World.data.harbor_economy.materials or quantity == 0 or price == 0 			or duration not in DURATIONS or mode not in ["fixed", "bid"]:
		return "Elanın malını, miqdarını, qiymətini və müddətini yoxla."
	if balance[material] < quantity:
		return "Elan üçün resurs çatmır."
	var ids := next.get_section_keys("listings") if next.has_section("listings") else PackedStringArray()
	var owned := 0
	for id in ids:
		if next.get_value("listings", id).owner == account:
			owned += 1
	if ids.size() >= MAX_LISTINGS or owned >= MAX_OWN_LISTINGS:
		return "Açıq elan həddi dolub."
	balance[material] -= quantity
	next.set_value("wallets", account, balance)
	var id := crypto.generate_random_bytes(12).hex_encode()
	next.set_value("listings", id, {"owner":account, "seller":name, "material":material, "quantity":quantity,
		"mode":mode, "price":price, "bid":0, "bidder":"", "ends":now + duration})
	return ""

func place_bid(next: ConfigFile, id: String, entry: Dictionary, account: String, balance: Dictionary, price: int) -> String:
	var minimum: int = entry.price if entry.bid == 0 else entry.bid + 1
	if price < minimum:
		return "Ən azı %d qızıl təklif et." % minimum
	var reserved: int = entry.bid if entry.bidder == account else 0
	if balance.gold < price - reserved:
		return "Təklif üçün qızıl çatmır."
	if reserved == 0 and not entry.bidder.is_empty():
		var previous := wallet(next, entry.bidder)
		previous.gold += entry.bid
		next.set_value("wallets", entry.bidder, previous)
	balance.gold -= price - reserved
	next.set_value("wallets", account, balance)
	entry.bidder = account
	entry.bid = price
	next.set_value("listings", id, entry)
	return ""
