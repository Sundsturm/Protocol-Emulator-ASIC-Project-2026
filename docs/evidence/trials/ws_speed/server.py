"""WebSocket server of the speed trial (#18). Run: uvicorn server:app --port 8765

The client sends {"batch": B, "seconds": T, "max_hz": H}. The server steps the
engine B clocks at a time for T seconds. After each batch it sends a "state"
message with the clock, the engine label and the changed values only
(docs/emulator/emulator.md, section 6). With max_hz > 0, it sends at most H
messages each second, and the engine runs between the messages.
"""
import os
import time

from fastapi import FastAPI, WebSocket, WebSocketDisconnect

from engine import LABEL, PruEngine

app = FastAPI()
PRU_ROOT = os.environ["PRU_ROOT"]


@app.websocket("/ws")
async def run(ws: WebSocket):
    await ws.accept()
    engine = PruEngine(PRU_ROOT)
    while True:
        try:
            req = await ws.receive_json()
        except WebSocketDisconnect:
            return
        engine.load()
        batch, seconds, max_hz = req["batch"], req["seconds"], req.get("max_hz", 0)
        last, clock, sent = {}, 0, 0
        end = time.perf_counter() + seconds
        next_send = 0.0
        while (now := time.perf_counter()) < end:
            clock = engine.step(batch)
            if max_hz and now < next_send:
                continue
            state = engine.observe()
            changed = {k: v for k, v in state.items() if last.get(k) != v}
            last = state
            await ws.send_json({"type": "state", "clock": clock, "engine": LABEL, "changed": changed})
            sent += 1
            next_send = now + 1.0 / max_hz if max_hz else 0.0
        await ws.send_json({"type": "done", "clock": clock, "messages": sent})
