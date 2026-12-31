#!/usr/bin/env python3
"""One JSON line every few seconds with what the machine is using right now:
GPUs, watts, disk and network. Everything that cannot be read is null, nothing needs root.
Usage: power-stats.py [seconds] [gpu]      gpu: only the GPUs, and nothing at all if none can be read"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

SYS = "/sys"
PROC = "/proc"
VENDORS = {"0x1002": "AMD", "0x10de": "NVIDIA", "0x8086": "Intel"}


def read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except (OSError, UnicodeDecodeError):
        return None


def number(path):
    try:
        return float(read(path))
    except (TypeError, ValueError):
        return None


def first(pattern):
    return next((v for v in map(number, sorted(glob.glob(pattern))) if v is not None), None)


# ---- GPU

def nvidia_smi():
    """{pci slot: (busy, temperature, watts)}"""
    if not shutil.which("nvidia-smi"):
        return {}
    try:
        out = subprocess.run(["nvidia-smi", "--format=csv,noheader,nounits",
                              "--query-gpu=pci.bus_id,utilization.gpu,temperature.gpu,power.draw"],
                             capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.SubprocessError):
        return {}

    def value(text):
        try:
            return float(text)
        except ValueError:      # "[N/A]"
            return None
    rows = [[c.strip() for c in line.split(",")] for line in out.splitlines()]
    return {r[0].lower()[-12:]: tuple(map(value, r[1:])) for r in rows if len(r) == 4}


def drm_clients():
    """Engine time of every program that uses a GPU: {(pci slot, client): {engine: (busy, total)}}.
    Intel has no load figure in /sys, this is where intel_gpu_top and nvtop get it too.
    i915 counts nanoseconds (total is None), xe counts cycles together with their total."""
    clients = {}
    for fd in glob.glob(f"{PROC}/[0-9]*/fd/*"):
        try:
            if not os.readlink(fd).startswith("/dev/dri/"):
                continue
        except OSError:
            continue
        info = dict(re.findall(r"^(drm-[\w-]+):\s*(\S+)", read(fd.replace("/fd/", "/fdinfo/")) or "", re.M))
        engines = {}
        for key, value in info.items():
            if key.startswith("drm-engine-") and not key.startswith("drm-engine-capacity-"):
                engines[key[11:]] = (int(value) / max(1, int(info.get(f"drm-engine-capacity-{key[11:]}", 1))), None)
            elif key.startswith("drm-cycles-"):
                engine = key[11:]
                total = int(info.get(f"drm-total-cycles-{engine}", 0))
                engines[engine] = (int(value) / max(1, int(info.get(f"drm-engine-capacity-{engine}", 1))), total)
        if engines:
            clients[info.get("drm-pdev"), info.get("drm-client-id")] = engines
    return clients


def drm_busy(slot, before, now, seconds):
    """Load of the busiest engine in percent"""
    load = {}
    for key, engines in now.items():
        if key[0] != slot or key not in before:
            continue
        for engine, (busy, total) in engines.items():
            old_busy, old_total = before[key].get(engine, (busy, total))
            span = seconds * 1e9 if total is None else total - (old_total or 0)
            if span > 0:
                load[engine] = load.get(engine, 0) + max(0, busy - old_busy) / span
    return min(100, 100 * max(load.values())) if load else None


def gpus(before, now, seconds):
    cards = []
    for card in sorted(glob.glob(f"{SYS}/class/drm/card*")):
        if not re.fullmatch(r"card\d+", os.path.basename(card)):
            continue
        dev = f"{card}/device"
        slot = (re.search(r"^PCI_SLOT_NAME=(\S+)", read(f"{dev}/uevent") or "", re.M) or [None, ""])[1]
        # Asking a sleeping laptop GPU for its load would wake it up, and cost battery
        asleep = read(f"{dev}/power/runtime_status") == "suspended"
        cards.append({"dev": dev, "slot": slot, "asleep": asleep, "vendor": read(f"{dev}/vendor")})

    awake_nvidia = any(c["vendor"] == "0x10de" and not c["asleep"] for c in cards)
    nvidia = nvidia_smi() if awake_nvidia else {}
    result = []
    for c in cards:
        busy = temperature = watts = None
        if not c["asleep"]:
            if c["slot"] in nvidia:
                busy, temperature, watts = nvidia[c["slot"]]
            else:
                busy = number(f"{c['dev']}/gpu_busy_percent")
                if busy is None:
                    busy = drm_busy(c["slot"], before, now, seconds)
                milli = first(f"{c['dev']}/hwmon/hwmon*/temp1_input")
                temperature = milli / 1000 if milli is not None else None
                micro = first(f"{c['dev']}/hwmon/hwmon*/power1_average")
                if micro is None:
                    micro = first(f"{c['dev']}/hwmon/hwmon*/power1_input")
                watts = micro / 1e6 if micro is not None else None
        result.append({"name": VENDORS.get(c["vendor"], "GPU"), "asleep": c["asleep"],
                       "busy": busy, "temperature": temperature, "watts": watts})
    return result


# ---- power

def rapl():
    """Energy counters of the processor packages. Only root may read them unless a rule says otherwise (README)"""
    zones = {}
    for zone in glob.glob(f"{SYS}/class/powercap/intel-rapl:*"):
        if (read(f"{zone}/name") or "").startswith("package"):
            energy = number(f"{zone}/energy_uj")
            if energy is not None:
                zones[zone] = (energy, number(f"{zone}/max_energy_range_uj") or 0)
    return zones


def cpu_watts(before, now, seconds):
    shared = [z for z in now if z in before]
    if not shared:
        return None
    # the counter starts over when it is full
    used = sum((now[z][0] - before[z][0]) + (now[z][1] if now[z][0] < before[z][0] else 0) for z in shared)
    return used / 1e6 / seconds


def battery_watts():
    """What goes in or out of the batteries, always positive"""
    total = None
    for supply in glob.glob(f"{SYS}/class/power_supply/*"):
        if read(f"{supply}/type") != "Battery" or read(f"{supply}/scope") == "Device":
            continue    # "Device": mouse, headset...
        micro = number(f"{supply}/power_now")
        if micro is None:
            current, voltage = number(f"{supply}/current_now"), number(f"{supply}/voltage_now")
            micro = current * voltage / 1e6 if current is not None and voltage is not None else None
        if micro is not None:
            total = (total or 0) + abs(micro) / 1e6
    return total


# ---- disk and network, bytes since boot

def disk():
    done = [0, 0]
    for line in (read(f"{PROC}/diskstats") or "").splitlines():
        f = line.split()
        # whole physical disks: partitions, loops, zram and dm would count the same bytes twice
        if len(f) > 9 and os.path.exists(f"{SYS}/block/{f[2]}/device"):
            done[0] += int(f[5]) * 512
            done[1] += int(f[9]) * 512
    return done


def network():
    done = [0, 0]
    for line in (read(f"{PROC}/net/dev") or "").splitlines()[2:]:
        name, _, values = line.partition(":")
        if os.path.exists(f"{SYS}/class/net/{name.strip()}/device"):    # no bridges, VPNs, containers
            f = values.split()
            done[0] += int(f[0])
            done[1] += int(f[8])
    return done


def sample():
    return {"at": time.monotonic(), "drm": drm_clients(), "rapl": rapl(), "disk": disk(), "net": network()}


def report(a, b):
    s = b["at"] - a["at"]
    return {
        "gpus": gpus(a["drm"], b["drm"], s),
        "cpuWatts": cpu_watts(a["rapl"], b["rapl"], s),
        "batteryWatts": battery_watts(),
        "disk": [max(0, y - x) / s for x, y in zip(a["disk"], b["disk"])],
        "net": [max(0, y - x) / s for x, y in zip(a["net"], b["net"])],
    }


def watch_gpus(every):
    """For the alert in the bar, that runs all the time: as little as possible"""
    cards = glob.glob(f"{SYS}/class/drm/card*/device/vendor")
    if not any(read(c) in VENDORS for c in cards):
        return
    last, at = drm_clients(), time.monotonic()
    while True:
        time.sleep(every)
        now, then, at = drm_clients(), at, time.monotonic()
        print(json.dumps({"gpus": gpus(last, now, at - then)}), flush=True)
        last = now


def main():
    every = float(sys.argv[1]) if len(sys.argv) > 1 else 2
    if "gpu" in sys.argv[2:]:
        return watch_gpus(every)
    last = sample()
    time.sleep(0.4)     # something to show soon after the panel opens
    while True:
        now = sample()
        print(json.dumps(report(last, now)), flush=True)
        last = now
        time.sleep(every)


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
