#!/usr/bin/env python3
"""Plot digital waveforms from a VCD file.

This script reads ``sim/waves.vcd`` and writes ``sim/waves.png``.  It uses
``vcdvcd`` to parse the VCD file and ``matplotlib`` (non‑GUI Agg backend) to
render a simple digital waveform for every signal found.
"""
import os
from typing import List

import matplotlib
matplotlib.use("Agg")  # allow rendering without a display
import matplotlib.pyplot as plt
from vcdvcd import VCDVCD

VCD_FILE = os.path.join("sim", "waves.vcd")
PNG_FILE = os.path.join("sim", "waves.png")


def parse_value(val: str) -> int:
    """Convert a VCD value token to an integer.

    Unknown values (``x``, ``z``) are treated as ``0``.
    """
    if val in ("0", "1"):
        return int(val)
    if val.startswith("b"):
        try:
            return int(val[1:], 2)
        except ValueError:
            return 0
    return 0


def main() -> None:
    if not os.path.exists(VCD_FILE):
        raise FileNotFoundError(f"Missing VCD file: {VCD_FILE}")

    vcd = VCDVCD(VCD_FILE)
    signals: List[str] = vcd.signals

    if not signals:
        raise RuntimeError("No signals found in VCD")

    fig, axes = plt.subplots(len(signals), 1, sharex=True, figsize=(12, 2 * len(signals)))
    if len(signals) == 1:
        axes = [axes]

    for ax, name in zip(axes, signals):
        tv = vcd[name].tv
        times = [t for t, _ in tv]
        values = [parse_value(v) for _, v in tv]
        ax.step(times, values, where="post")
        ax.set_ylabel(name, rotation=0, labelpad=40, fontsize=8, va="center")
        ax.set_yticks(sorted(set(values)))
        ax.grid(True, axis="x", linestyle=":", linewidth=0.5)

    axes[-1].set_xlabel("time")
    plt.tight_layout()
    fig.savefig(PNG_FILE)
    print(f"Wrote {PNG_FILE}")


if __name__ == "__main__":
    main()
