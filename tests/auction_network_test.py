"""Exercise marketplace commands from three independent relay accounts."""
import os
import socket
import subprocess
import tempfile
import time

from network_test import Player, ROOT


def take_port():
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


def start_server(port, data):
    return subprocess.Popen(
        ["godot", "--headless", "--path", str(ROOT), "-s", "net/server.gd", "--", f"--port={port}"],
        env={**os.environ, "XDG_DATA_HOME": data},
    )


def join(port, name, token=""):
    for _ in range(60):
        try:
            return Player(port, name, token)
        except ConnectionRefusedError:
            time.sleep(0.05)
    raise RuntimeError("The relay failed to open")


def order(player, kind, order_id="unique", **fields):
    player.send(kind="market_" + kind, orderId=order_id, **fields)
    reply = player.read()
    assert "market" in reply, reply
    return reply


def check_sales(port):
    seller = join(port, "Araz")
    buyer = join(port, "Sevda")
    other = join(port, "Nigar")
    terms = dict(material="wood", quantity=2, price=11, mode="fixed", duration=300)
    try:
        assert order(seller, "list", "listing", **terms).get("marketError")
        assert order(seller, "build", "stall")["market"]["wallet"]["gold"] == 75
        assert order(seller, "build", "stall")["market"]["wallet"]["gold"] == 75
        assert order(seller, "list", "invalid", **dict(terms, quantity=1.5)).get("marketError")
        assert order(seller, "list", "invalid", **dict(terms, material="gold")).get("marketError")
        assert order(seller, "list", "invalid", **dict(terms, duration=59)).get("marketError")
        assert order(seller, "list", "listing", **terms)["market"]["wallet"]["wood"] == 3
        assert order(seller, "list", "listing", **dict(terms, price=12)).get("marketError")
        row, = order(buyer, "status")["market"]["listings"]
        assert row["seller"] == "Araz" and not row["own"] and not row["leading"]
        listing = row["id"]
        assert order(seller, "buy", "own", listingId=listing).get("marketError")
        assert order(buyer, "cancel", "other", listingId=listing).get("marketError")

        # Two clients compete for the same lot. Exactly one gets it.
        buyer.send(kind="market_buy", orderId="buy", listingId=listing)
        other.send(kind="market_buy", orderId="buy", listingId=listing)
        results = [buyer.read(), other.read()]
        assert sum("marketError" not in reply for reply in results) == 1
        winner, = [player for player, result in zip((buyer, other), results) if "marketError" not in result]
        assert order(winner, "buy", "buy", listingId=listing)["market"]["wallet"]["gold"] == 89
        assert order(seller, "status")["market"]["wallet"]["gold"] == 86
        opened = order(seller, "list", "to_cancel", **terms)["market"]["listings"][0]["id"]
        assert order(seller, "cancel", "cancel", listingId=opened)["market"]["wallet"]["wood"] == 3
        return seller.identity["token"], winner.identity["token"], listing
    finally:
        for player in (seller, buyer, other):
            player.close()


def main():
    port = take_port()
    with tempfile.TemporaryDirectory() as data:
        server = start_server(port, data)
        try:
            seller_token, buyer_token, listing = check_sales(port)
        finally:
            server.terminate()
            server.wait(timeout=5)
        server = start_server(port, data)
        try:
            seller = join(port, "Araz", seller_token)
            buyer = join(port, "Alıcı", buyer_token)
            try:
                assert order(seller, "status")["market"]["wallet"] == dict(gold=86, wood=3, ore=5, stall=True)
                assert order(buyer, "buy", "buy", listingId=listing)["market"]["wallet"]["wood"] == 7
                assert order(seller, "status")["market"]["listings"] == []
            finally:
                seller.close()
                buyer.close()
        finally:
            server.terminate()
            server.wait(timeout=5)
    print("PASS TCP exchange login, fixed prices, concurrent purchase, duplicate receipt, cancellation and restart")


if __name__ == "__main__":
    main()
