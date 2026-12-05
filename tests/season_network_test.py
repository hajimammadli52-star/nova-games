"""Exercise server-authored seasonal battles and rankings over real sockets."""

import os
import socket
import subprocess
import tempfile
import time

from network_test import Player, ROOT


def read_until(player, key):
    while True:
        message = player.read()
        assert "error" not in message, message
        if key in message:
            return message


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
                    player = Player(port, "Ayla")
                    break
                except ConnectionRefusedError:
                    time.sleep(0.05)
            else:
                raise RuntimeError("Season server did not start")
            observer = Player(port, "Əli")
            player.send(kind="season_status")
            before = player.read()
            assert before["season"]["remaining"] == 3 and not before["seasonRows"]
            player.send(kind="season_start")
            current = read_until(player, "room")["room"]
            assert current["seasonId"] == before["season"]["id"]
            opening = current["battleId"]
            player.send(kind="season_start")
            assert read_until(player, "room")["room"]["battleId"] == opening
            player.send(kind="season_status")
            assert read_until(player, "season")["season"]["remaining"] == 2
            token = player.identity["token"]
            player.close()
            player = Player(port, "Ayla", token)
            current = read_until(player, "room")["room"]
            assert current["battleId"] == opening
            while not current["state"]["outcome"]:
                if current["activeSeat"] != 0:
                    current = read_until(player, "room")["room"]
                    continue
                enemies = [u for u in current["state"]["units"] if u["team"] == 1 and u["hp"] > 0]

                def distance(move):
                    x, y = int(move["target"]) % 10, int(move["target"]) // 10
                    return min(abs(x - u["cell"] % 10) + abs(y - u["cell"] // 10) for u in enemies)

                moves = current["moves"]
                action = next((m for m in moves if m["action"] == "attack"), None)
                advances = [m for m in moves if m["action"] == "move"]
                if action is None:
                    action = min(advances, key=distance) if advances else dict(action="defend", target=-1)
                player.send(kind="command", battleId=opening, actorId=current["actorId"],
                            commandId=f"season-{current['state']['revision']}", expectedRevision=current["state"]["revision"], **action)
                read_until(player, "ack")
                current = read_until(player, "room")["room"]
            assert current["state"]["outcome"] == "win", current["state"]["outcome"]
            observer.send(kind="season_status")
            board = read_until(observer, "season")
            assert board["seasonRows"] == [{"rank": 1, "points": 12, "name": "Ayla"}], board
            player.send(kind="lobby")
            assert read_until(player, "rating")["rating"] == 1000
            observer.send(kind="season_status", previous=True)
            assert not read_until(observer, "season")["seasonRows"]
            player.close()
            observer.close()
            print("PASS ranked season, attempt retry, reconnect, AI, leaderboard and independent duel rating")
        finally:
            server.terminate()
            server.wait(timeout=5)


if __name__ == "__main__":
    main()
