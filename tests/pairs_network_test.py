"""Exercise independent commanders and allied survival over actual TCP."""

import os
import socket
import subprocess
import tempfile
import time

from network_test import Player, ROOT


def main():
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        port = probe.getsockname()[1]
    with tempfile.TemporaryDirectory() as tmp:
        server = subprocess.Popen(
            ["godot", "--headless", "--path", str(ROOT), "-s", "net/server.gd", "--", f"--port={port}"],
            env={**os.environ, "XDG_DATA_HOME": tmp},
        )
        try:
            for _ in range(60):
                try:
                    players = [Player(port, "A")]
                    break
                except ConnectionRefusedError:
                    time.sleep(0.05)
            else:
                raise RuntimeError("Server did not start")
            players.extend(Player(port, name) for name in ("B", "C", "D"))
            for player in players[:3]:
                player.send(kind="queue_pairs")
                assert "notice" in player.read()
            players[3].send(kind="queue_pairs")
            rooms = [player.read()["room"] for player in players]
            state = rooms[0]
            assert all(room["state"] == state["state"] for room in rooms)
            assert state["players"] == [p.identity["account"] for p in players]
            assert {u["owner"] for u in state["state"]["units"]} == {0, 1, 2, 3}
            assert state["state"]["mode"] == "pairs"
            acted = set()
            continued_after_defeat = False
            while not state["state"]["outcome"]:
                seat = int(state["activeSeat"])
                revision = int(state["state"]["revision"])
                units = state["state"]["units"]
                acting = next(u for u in units if u["id"] == state["actorId"])
                assert seat == acting["owner"]
                acted.add(seat)
                rivals = [u for u in units if u["team"] != acting["team"] and u["hp"] > 0]

                def distance(cell, other):
                    cell, other = int(cell), int(other)
                    return abs(cell % 10 - other % 10) + abs(cell // 10 - other // 10)

                move = {"action": "defend", "target": -1}
                if acting["team"] == 0:
                    attacks = [m for m in state["moves"] if m["action"] == "attack"]
                    movement = [m for m in state["moves"] if m["action"] == "move"]
                    if attacks:
                        move = min(attacks, key=lambda m: next((u["owner"], u["hp"]) for u in rivals if u["cell"] == m["target"]))
                    elif movement:
                        move = min(movement, key=lambda m: min(distance(m["target"], u["cell"]) for u in rivals))
                request = dict(kind="command", battleId=state["battleId"], actorId=state["actorId"],
                               commandId=f"turn-{revision}", expectedRevision=revision, **move)
                if revision == 0:
                    players[(seat + 2) % 4].send(**request)
                    assert "error" in players[(seat + 2) % 4].read()
                players[seat].send(**request)
                receipt = players[seat].read()
                assert receipt["revision"] == revision + 1 and receipt["events"]
                rooms = [player.read()["room"] for player in players]
                state = rooms[0]
                assert all(room["state"] == state["state"] for room in rooms)
                living = {u["owner"] for u in state["state"]["units"] if u["hp"] > 0}
                continued_after_defeat |= not state["state"]["outcome"] and len(living) < 4
            assert state["state"]["outcome"] == "win" and acted == {0, 1, 2, 3}
            assert continued_after_defeat
            for seat, player in enumerate(players):
                player.send(kind="lobby")
                assert player.read()["rating"] == (1016 if seat % 2 == 0 else 984)
                player.close()
            print("PASS four-client 2v2, allied command rejected, independent turns, surviving ally, and team ratings")
        finally:
            server.terminate()
            server.wait(timeout=5)


if __name__ == "__main__":
    main()
