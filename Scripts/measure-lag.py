#!/usr/bin/env python3
"""Estimate per-word caption lag from a Subtitula diagnostics log (Scripts/run-diagnostics.sh).

Assumes steady speech (synthetic `say` audio): word k is spoken at ~k / rate seconds,
rate = total words / audio duration. Lag of a word = time it was shown - time it was spoken.
Usage: measure-lag.py <diagnostics.log> <audio duration seconds>
"""
import re
import sys

log, duration = sys.argv[1], float(sys.argv[2])
emits = [(float(m.group(1)), int(m.group(2)))
         for m in re.finditer(r"EMIT (\d+\.\d+) words=(\d+)", open(log).read())]
total = sum(n for _, n in emits)
rate = total / duration
lags, k = [], 0
for t, n in emits:
    for _ in range(n):
        k += 1
        lags.append(t - k / rate)
lags.sort()
p = lambda q: lags[min(len(lags) - 1, int(q * len(lags)))]
print(f"words={total} rate={rate:.2f}/s emits={len(emits)} "
      f"lag avg={sum(lags)/len(lags):.1f}s p50={p(.5):.1f}s p90={p(.9):.1f}s max={lags[-1]:.1f}s")
