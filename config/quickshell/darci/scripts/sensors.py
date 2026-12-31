#!/usr/bin/env python3
"""Every temperature and fan the machine tells about, one JSON line per reading. Nothing needs root.
Usage: sensors.py [seconds] [seconds between two questions to the NVIDIA card]
{"sensors": [{"part", "device", "name", "temp", "limit"}], "fans": [{"name", "rpm"}], "control": bool}"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

SYS = "/sys"

# hwmon driver -> (part, limit when the sensor does not say its own). A pattern, first match wins
PARTS = [
    (r"coretemp|k10temp|zenpower|cpu_thermal|fam15h_power", "cpu", 100),
    (r"amdgpu|radeon|nouveau|nvidia|i915|xe", "gpu", 95),
    (r"nvme|drivetemp", "drive", 80),
    (r"spd5118|jc42|ee1004", "memory", 85),
    (r"iwlwifi.*|mt7.*|ath.*|rtw.*|r8169.*|.*_phy.*", "network", 95),
    (r"BAT.*|battery", "battery", 60),
]


def read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except (OSError, UnicodeDecodeError):
        return None


def number(path):
    try:
        return int(read(path))
    except (TypeError, ValueError):
        return None


def order(path):
    return [int(n) if n.isdigit() else n for n in re.split(r"(\d+)", path)]


def device_name(hwmon, driver):
    """Name of the piece itself, where it has one: the model of a drive"""
    model = read(f"{hwmon}/device/model") or read(f"{hwmon}/device/device/model")
    return " ".join(model.split()) if model else driver


def from_hwmon():
    sensors, fans, control = [], [], False
    for hwmon in sorted(glob.glob(f"{SYS}/class/hwmon/hwmon*"), key=order):
        driver = read(f"{hwmon}/name") or "?"
        part, default = next(((p, limit) for pattern, p, limit in PARTS if re.fullmatch(pattern, driver)), ("board", 95))
        # Asking a sleeping graphics card would wake it up
        if part == "gpu" and read(f"{hwmon}/device/power/runtime_status") == "suspended":
            continue
        acer = driver == "acer"     # acer_wmi: the readings of the laptop's own controller
        for path in sorted(glob.glob(f"{hwmon}/temp*_input"), key=order):
            base, index = path[:-6], re.search(r"temp(\d+)_input", path)[1]
            milli = number(path)
            if milli is None or not 0 < milli < 130000:     # not connected, or nonsense
                continue
            own = [v / 1000 for v in (number(f"{base}_crit"), number(f"{base}_max")) if v and 30000 < v < 130000]
            name = read(f"{base}_label") or ""
            where, limit = part, own[0] if own else default
            if acer:
                where, name = {"1": ("cpu", "Laptop controller"), "2": ("gpu", "Laptop controller")}.get(index, ("board", "Case"))
            sensors.append({"part": where, "device": device_name(hwmon, driver), "name": name,
                            "temp": round(milli / 1000, 1), "limit": limit})
        for path in sorted(glob.glob(f"{hwmon}/fan*_input"), key=order):
            rpm, index = number(path), re.search(r"fan(\d+)_input", path)[1]
            if rpm is None:
                continue
            name = read(f"{path[:-6]}_label") or ({"1": "CPU", "2": "GPU"}.get(index) if acer else None) or f"{driver} {index}"
            fans.append({"name": name, "rpm": rpm})
        # Only the driver whose fans the bezel-fans service knows how to drive
        control = control or (acer and os.path.exists(f"{hwmon}/pwm1_enable"))
    return sensors, fans, control


def nvidia():
    """The proprietary driver has no hwmon"""
    cards = [c for c in glob.glob(f"{SYS}/bus/pci/devices/*") if read(f"{c}/vendor") == "0x10de" and (read(f"{c}/class") or "").startswith("0x03")]
    if not shutil.which("nvidia-smi") or not any(read(f"{c}/power/runtime_status") != "suspended" for c in cards):
        return []
    try:
        out = subprocess.run(["nvidia-smi", "--format=csv,noheader,nounits", "--query-gpu=name,temperature.gpu"],
                             capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.SubprocessError):
        return []
    rows = [line.rsplit(",", 1) for line in out.splitlines() if "," in line]
    return [{"part": "gpu", "device": r[0].strip(), "name": "", "temp": float(r[1]), "limit": 93}
            for r in rows if r[1].strip().isdigit()]


def main():
    every = float(sys.argv[1]) if len(sys.argv) > 1 else 3
    nvidia_every = float(sys.argv[2]) if len(sys.argv) > 2 else every
    asked, cards = None, []
    while True:
        # Not at every reading while nobody looks: each question keeps the card awake a little longer
        if asked is None or time.monotonic() - asked >= nvidia_every:
            asked, cards = time.monotonic(), nvidia()
        sensors, fans, control = from_hwmon()
        print(json.dumps({"sensors": sensors + cards, "fans": fans, "control": control}), flush=True)
        time.sleep(every)


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
