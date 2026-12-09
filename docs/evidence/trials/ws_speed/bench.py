"""Speed trial (#18): clocks each second through WebSocket, with a stand-in engine.

    PRU_ROOT=<pru-simulator copy> python bench.py

Starts server.py with uvicorn, then measures for each batch size:
  engine:    the engine alone, without WebSocket (the upper limit)
  ws:        one state message after each batch
  ws_20hz:   state messages at most 20 each second (the alternative of the trial)
"""
import asyncio
import json
import os
import subprocess
import sys
import time

import websockets

from engine import PruEngine

HERE = os.path.dirname(os.path.abspath(__file__))
PORT, SECONDS, BATCHES = 8765, 3.0, (1, 10, 100, 1000)


def engine_rate(batch):
    engine = PruEngine(os.environ["PRU_ROOT"])
    engine.load()
    start, end, clock = time.perf_counter(), time.perf_counter() + SECONDS, 0
    while time.perf_counter() < end:
        clock = engine.step(batch)
        engine.observe()
    return clock / (time.perf_counter() - start)


async def ws_rate(batch, max_hz):
    async with websockets.connect(f"ws://127.0.0.1:{PORT}/ws", max_size=None) as ws:
        start = time.perf_counter()
        await ws.send(json.dumps({"batch": batch, "seconds": SECONDS, "max_hz": max_hz}))
        received, size = 0, 0
        while True:
            msg = await ws.recv()
            data = json.loads(msg)
            if data["type"] == "done":
                elapsed = time.perf_counter() - start
                return data["clock"] / elapsed, received / elapsed, size / max(received, 1)
            received += 1
            size += len(msg)


def main():
    server = subprocess.Popen([sys.executable, "-m", "uvicorn", "server:app", "--port", str(PORT),
                               "--log-level", "warning"], cwd=HERE)
    try:
        time.sleep(3)
        rows = []
        for batch in BATCHES:
            eng = engine_rate(batch)
            ws, msgs, size = asyncio.run(ws_rate(batch, 0))
            ws20, msgs20, _ = asyncio.run(ws_rate(batch, 20))
            rows.append((batch, eng, ws, msgs, size, ws20, msgs20))
        print("| Batch (clocks) | Engine alone (clocks/s) | WebSocket (clocks/s) | Messages/s | Bytes/message"
              " | WebSocket, 20 Hz (clocks/s) | Messages/s at 20 Hz |")
        print("|---:|---:|---:|---:|---:|---:|---:|")
        for b, eng, ws, msgs, size, ws20, msgs20 in rows:
            print(f"| {b} | {eng:,.0f} | {ws:,.0f} | {msgs:,.0f} | {size:,.0f} | {ws20:,.0f} | {msgs20:,.1f} |")
    finally:
        server.terminate()
        server.wait()


if __name__ == "__main__":
    main()
