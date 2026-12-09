"""order-matching trial: python trial.py

Question: does order-matching give an event for each accept, fill and cancel,
with a constant result for each seed?

Scenario (prices in ticks):
  1. B1 buy 10 at 100 (rests)      2. B2 buy 5 at 101 (rests)
  3. S1 sell 8 at 100: fills B2 (5 at 101), then B1 (3 at 100)
  4. cancel B1 (7 left)            5. S2 sell 4 at 100: no buyer, rests
"""
import io
import sys
from datetime import datetime, timedelta

from loguru import logger
from order_matching.enums import Side
from order_matching.matching_engine import MatchingEngine
from order_matching.order import LimitOrder
from order_matching.orders import Orders

logger.remove()
T0 = datetime(2026, 1, 1)


def run(seed):
    eng = MatchingEngine(seed=seed)
    events = []
    t = T0

    def step(orders):
        nonlocal t
        t += timedelta(seconds=1)
        ret = eng.place(orders=Orders(orders))
        events.append(("place", [o.order_id for o in orders], "returns", ret))
        for tr in eng.match(timestamp=t).trades:
            events.append(("fill", tr.incoming_order_id, tr.book_order_id, tr.price, tr.size, tr.trade_id))

    lo = lambda oid, side, px, sz: LimitOrder(side=side, price=px, size=sz, timestamp=t, order_id=oid, trader_id="x")
    step([lo("B1", Side.BUY, 100, 10)])
    step([lo("B2", Side.BUY, 101, 5)])
    step([lo("S1", Side.SELL, 100, 8)])
    ret = eng.cancel_order("B1")
    events.append(("cancel", "B1", "returns", ret))
    step([lo("S2", Side.SELL, 100, 4)])
    book = {}
    for oid in ("B1", "B2", "S1", "S2"):
        o = eng.unprocessed_orders.find_order_by_id(oid)
        book[oid] = None if o is None else (o.side.name, o.price, o.size, o.status.name)
    return events, book


a, book_a = run(seed=1)
b, _ = run(seed=1)
c, _ = run(seed=2)
for e in a:
    print(e)
print("book after:", book_a)
fills = [e for e in a if e[0] == "fill"]
print("fills:", [(e[1], e[2], e[3], e[4]) for e in fills])
print("same seed, same events:", a == b)
print("other seed, same fills without trade_id:", [e[:5] for e in a] == [e[:5] for e in c], "; same trade_id:", a == c)
print("S2 filled against cancelled B1:", any(e[0] == "fill" and e[1] == "S2" for e in a))
