extends SceneTree

const Auction = preload("res://net/auction.gd")
const STORE := "user://auction-test.cfg"
const TIME := 1800000000
var exchange: RefCounted
var sequence := 0

func request(user: String, kind: String, now: int, fields := {}) -> Dictionary:
	var order := fields.duplicate()
	sequence += 1
	order.merge({"kind":kind, "orderId":"test_%d" % sequence})
	return exchange.respond(user, user.capitalize(), order, now)

func check_failed_write() -> void:
	var path := STORE + ".blocked"
	DirAccess.make_dir_absolute(path)
	var blocked := Auction.new(path)
	var order := {"kind":"market_build", "orderId":"after_disk_error"}
	var failed := blocked.respond("seller", "Araz", order, TIME)
	assert(failed.has("marketError") and failed.market.wallet.gold == 100 and not failed.market.wallet.stall)
	DirAccess.remove_absolute(path)
	var retried := blocked.respond("seller", "Araz", order, TIME)
	assert(not retried.has("marketError") and retried.market.wallet.gold == 75 and retried.market.wallet.stall)
	DirAccess.remove_absolute(path)

func _initialize() -> void:
	DirAccess.remove_absolute(STORE)
	exchange = Auction.new(STORE)
	assert(request("seller", "market_build", TIME).market.wallet.gold == 75)
	var bid_sale := {"material":"ore", "quantity":2, "price":20, "mode":"bid", "duration":300}
	assert(request("seller","market_list",TIME,bid_sale).market.wallet.ore == 3)
	var id: String = request("one","market_status",TIME).market.listings[0].id
	assert(request("one","market_bid",TIME,{"listingId":id,"price":20}).market.wallet.gold == 80)
	assert(request("one","market_bid",TIME,{"listingId":id,"price":23}).market.wallet.gold == 77)
	assert(request("two","market_bid",TIME,{"listingId":id,"price":23}).has("marketError"))
	assert(request("two","market_bid",TIME,{"listingId":id,"price":29}).market.wallet.gold == 71)
	assert(request("one","market_status",TIME).market.wallet.gold == 100)
	assert(request("seller","market_cancel",TIME,{"listingId":id}).has("marketError"))
	assert(request("seller","market_status",TIME + 299).market.listings.size() == 1)

	exchange = Auction.new(STORE)
	var ended := request("two","market_status",TIME + 300)
	assert(ended.market.wallet.ore == 7 and ended.market.wallet.gold == 71)
	assert(ended.market.listings.is_empty())
	assert(request("seller","market_status",TIME + 300).market.wallet.gold == 104)
	assert(request("two","market_bid",TIME + 300,{"listingId":id,"price":30}).has("marketError"))

	exchange = Auction.new(STORE)
	assert(request("two","market_status",TIME + 301).market.wallet.ore == 7)
	assert(request("seller","market_status",TIME + 301).market.wallet.gold == 104)
	assert(request("seller","market_list",TIME + 301,bid_sale).market.wallet.ore == 1)
	assert(request("seller","market_status",TIME + 601).market.wallet.ore == 3)
	DirAccess.remove_absolute(STORE)
	check_failed_write()
	print("PASS auction escrow, outbid refund, expiry, one settlement, restart and stock return")
	quit()
