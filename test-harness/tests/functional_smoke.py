"""Short NeoForge functional probes for the disposable CI worlds."""
import json
import math
import os
import re
import sys
import time
from pathlib import Path


def wait_for(log, pattern, offset, seconds=12):
    deadline = time.monotonic() + seconds
    output = ""
    while time.monotonic() < deadline:
        if log.exists():
            with log.open("rb") as stream:
                stream.seek(offset)
                output = stream.read().decode(errors="replace")
            match = re.search(pattern, output, re.I | re.M)
            if match:
                return match.group(0)
        time.sleep(0.2)
    raise AssertionError(f"No response matching {pattern} in {log.name}: {output.strip()[-1200:]}")


class Probes:
    def __init__(self, server_log, client_run=None):
        self.server_log = server_log
        self.client_run = client_run
        self.sequence = 0
        self.results = {}

    def command(self, *commands, seconds=18):
        self.sequence += 1
        marker = f"TESTSPACE_COMMAND_END_{self.sequence}"
        finish = f"scoreboard players set {marker} testspace_smoke {self.sequence}"
        offset = self.server_log.stat().st_size
        os.write(3, ("\n".join((*commands, finish)) + "\n").encode())
        completion = wait_for(
            self.server_log, rf"Set .* for {marker} to {self.sequence}\b", offset, seconds
        )
        with self.server_log.open("rb") as stream:
            stream.seek(offset)
            return stream.read().decode(errors="replace").split(completion, 1)[0]

    def expect(self, command, expected):
        response = self.command(command)
        match = re.search(expected, response, re.I)
        if not match:
            raise AssertionError(f"{command}: {response.strip()[-700:]}")
        return match.group(0)

    def condition(self, predicate, seconds=6):
        deadline = time.monotonic() + seconds
        while True:
            response = self.command(
                f"execute {predicate} run scoreboard players set TESTSPACE_ASSERT_OK testspace_smoke 1"
            )
            if re.search(r"Set .* for TESTSPACE_ASSERT_OK to 1\b", response):
                return
            if time.monotonic() >= deadline:
                raise AssertionError(f"{predicate}: {response.strip()[-500:]}")
            time.sleep(0.4)

    def client(self, action, seconds=14):
        self.sequence += 1
        request = self.client_run / "functional-request.txt"
        temporary = request.with_suffix(".tmp")
        log = self.client_run / "logs/latest.log"
        offset = log.stat().st_size
        temporary.write_text(f"{self.sequence} {action}\n")
        temporary.replace(request)
        response = wait_for(log, rf"functional {self.sequence} (?:OK|FAIL)[^\r\n]*", offset, seconds)
        if " FAIL" in response:
            raise AssertionError(response)
        return response

    def case(self, name, check):
        try:
            detail = check()
            self.results[name] = {"status": "PASS", "detail": detail}
        except (AssertionError, OSError) as error:
            self.results[name] = {"status": "FAIL", "detail": str(error)}
        print(name, self.results[name], flush=True)

    def mineshaft(self):
        placement = "place structure bettermineshafts:mineshaft_oak 0 64 0"
        self.condition("if loaded 0 64 0", seconds=20)
        response = self.command(placement)
        if "position is not loaded" in response.lower():
            self.command("forceload add -112 -112 112 112", seconds=100)
            try:
                self.condition(
                    "if loaded -112 64 -112 if loaded -112 64 112 "
                    "if loaded 112 64 -112 if loaded 112 64 112",
                    seconds=65,
                )
                for x, z in ((0, 0), (16, 0), (0, 16), (-16, 0), (0, -16)):
                    response = self.command(
                        f"place structure bettermineshafts:mineshaft_oak {x} 64 {z}", seconds=45
                    )
                    if "position is not loaded" not in response.lower():
                        break
            finally:
                self.command("forceload remove -112 -112 112 112", seconds=60)
        result = re.search(r"Generated structure .*", response)
        if not result:
            raise AssertionError(response.strip()[-700:])
        return result.group(0)

    def bridge(self):
        self.condition("if loaded 5 240 5 if loaded 36 240 36", seconds=45)
        return self.expect(
            "place template yungsbridges:bridge/stone/15_1 5 240 5",
            r"Loaded template .*",
        )

    def arena_position(self, dx=0, dy=0, dz=0, centered=False):
        x, y, z = self.arena
        half = 0.5 if centered else 0
        return f"{x + dx + half} {y + dy} {z + dz + half}"

    def prepare_arena(self):
        response = self.command("data get entity @p Pos")
        pos = re.search(
            r"entity data:\s*\[\s*(-?[\d.]+)d,\s*(-?[\d.]+)d,\s*(-?[\d.]+)d\]",
            response,
        )
        if not pos:
            raise AssertionError(f"Could not read player position: {response.strip()[-700:]}")
        x, y, z = map(float, pos.groups())
        self.arena = (math.floor(x) // 16 * 16 + 7, min(300, math.floor(y) + 20), math.floor(z) // 16 * 16 + 7)
        low = self.arena_position(-4, 0, -4)
        high = self.arena_position(6, 8, 6)
        self.command(
            f"fill {low} {high} minecraft:air",
            f"fill {self.arena_position(-4, -1, -4)} {self.arena_position(6, -1, 6)} minecraft:stone",
            f"tp @a {self.arena_position(centered=True)}",
        )
        self.condition(f"if block {self.arena_position(dy=-1)} minecraft:stone", seconds=25)

    def iron_chest(self):
        self.client("close", seconds=90)
        chest = self.arena_position(dx=2)
        self.command(
            "clear @a",
            f"tp @a {self.arena_position(centered=True)} -90 31",
            f"setblock {chest} ironchest:iron_chest",
        )
        self.expect(f"item replace block {chest} container.53 with minecraft:diamond", r"Replaced .*")
        self.condition(f"if items block {chest} container.53 minecraft:diamond")
        return self.client(f"chest {chest}", seconds=35)

    def tree(self):
        self.client("close")
        trunk = self.arena_position(dx=2, dz=2)
        top = self.arena_position(dx=2, dy=3, dz=2)
        self.command(
            f"tp @a {self.arena_position(dz=2, centered=True)} -90 29",
            f"setblock {self.arena_position(dx=2, dy=-1, dz=2)} minecraft:grass_block",
            f"place feature minecraft:oak {trunk}",
            "gamemode survival @a",
            "item replace entity @a hotbar.0 with minecraft:diamond_axe",
        )
        self.condition(f"if block {top} minecraft:oak_log")
        self.client(f"chop {trunk}", seconds=26)
        self.condition(f"unless block {top} minecraft:oak_log")
        return "An axe used on the bottom log also removed the untouched upper log."

    def death_and_recovery(self):
        self.client("close")
        self.command(
            "clear @a",
            "gamerule keepInventory false",
            "gamerule doImmediateRespawn true",
            f"tp @a {self.arena_position(centered=True)}",
            f"spawnpoint @a {self.arena_position(dz=1)}",
            "item replace entity @a hotbar.0 with artifacts:power_glove",
        )
        try:
            self.client("equip")
            self.condition('if entity @a[curios={item:{id:"artifacts:power_glove"}}]')
            self.curio_equipped = True
        except AssertionError as error:
            self.curio_equipped = False
            self.curio_setup_error = error
        self.command("give @a minecraft:emerald", "kill @a")
        self.condition("if entity @e[type=corpse:corpse]")
        self.client("respawned", seconds=25)
        self.command(f"tp @a {self.arena_position(dz=1, centered=True)}")
        self.client("corpse", seconds=30)
        self.client("transfer")
        self.expect("clear @a minecraft:emerald 0", r"Found 1 matching item")
        return "A real death created a corpse whose menu transferred the test emerald."

    def curios_restore(self):
        if not self.curio_equipped:
            raise AssertionError(f"Could not prove the curio was equipped before death: {self.curio_setup_error}")
        self.condition('if entity @a[curios={item:{id:"artifacts:power_glove"}}]')
        self.condition("unless items entity @a inventory.* artifacts:power_glove")
        self.condition("unless items entity @a hotbar.* artifacts:power_glove")
        return "The glove returned to a Curios slot after the corpse transfer."


def main():
    mode, server_log, report, *client_run = sys.argv[1:]
    probes = Probes(Path(server_log), Path(client_run[0]) if client_run else None)
    probes.command("scoreboard objectives add testspace_smoke dummy")
    if mode == "server":
        probes.command("forceload add -48 -48 48 48", seconds=50)
        probes.case("YUNG's Bridges", probes.bridge)
        probes.case("YUNG's Better Mineshafts", probes.mineshaft)
        probes.command("forceload remove all", seconds=50)
    elif mode == "client":
        probes.prepare_arena()
        probes.case("Iron Chests", probes.iron_chest)
        probes.case("HT's TreeChop", probes.tree)
        probes.case("Corpse", probes.death_and_recovery)
        if probes.results["Corpse"]["status"] == "PASS":
            probes.case("Corpse x Curios", probes.curios_restore)
        else:
            probes.results["Corpse x Curios"] = {"status": "BLOCKED", "detail": "Corpse setup or transfer failed."}
    else:
        raise ValueError(f"Unknown mode: {mode}")
    lines = probes.server_log.read_text(errors="replace").splitlines()
    warnings = [
        line for line in lines
        if re.search(r"DISTXFORM.*invalid dist DEDICATED_SERVER|Trying to set block entity", line)
    ]
    result = {"cases": probes.results, "serverWarnings": warnings[:20], "serverWarningCount": len(warnings)}
    Path(report).write_text(json.dumps(result, indent=2) + "\n")
    for warning in warnings[:5]:
        print(warning, flush=True)
    return int(any(result["status"] != "PASS" for result in probes.results.values()))


if __name__ == "__main__":
    raise SystemExit(main())
