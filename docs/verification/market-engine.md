# Market engine

This file describes the trading system around the chip. Workloads D and H use it in Level 3, and the [Emulator](../emulator/emulator.md#trading-view) shows it.

**Contents**

1. [Purpose and limits](#1-purpose-and-limits)
2. [System](#2-system)
3. [Chip fast path](#3-chip-fast-path)
4. [Python parts](#4-python-parts)
5. [Workload D: tick-to-trade and relay](#5-workload-d-tick-to-trade-and-relay)
6. [Workload H: closed trading loop](#6-workload-h-closed-trading-loop)
7. [Measurements](#7-measurements)
8. [Displays](#8-displays)
9. [Dates](#9-dates)

## 1. Purpose and limits

The trading system is a realistic load for the chip. It has bursts, deadlines, faults and a result that we can check.

**Permitted claim:** "The chip processes market messages with a constant and measured latency in simulation." Do not write that the chip is a fast trading system, for these reasons:

- SPI Target operates at 469 kHz. A 36-byte Add Order thus takes 0.61 ms, and the maximum is approximately 1,600 such messages each second.
- No exchange sends ITCH through SPI. SPI is only the transport of our test.
- 10BASE-T has 10 Mbit/s. It shows a protocol and not exchange bandwidth.

## 2. System

```
 ┌ Exchange (Python) ───────────────────────────────┐
 │ order generator · matching · ITCH feed · replies │
 └──────┬──────────────────────────────▲────────────┘
        │ ITCH through SPI             │ OUCH through UART, the two directions
        ▼                              ▼
 ┌ Chip: fast path ─────────────────────────────────┐
 │ receive · select fields · find gaps · compare    │
 │ with the limit · send the order                  │
 └──────▲──────────────────────────────┬────────────┘
        │ new limits, stop             │ events and replies, through the Host Port
 ┌──────┴──────────────────────────────▼────────────┐
 │ Full engine (Python): order book → strategy →    │
 │ risk checks                                      │
 └──────────────────────────────────────────────────┘
```

The chip reacts to one message. The full engine keeps the order book and decides the limits. This division keeps the Program small, because the Threads have 512 words for all Programs and data.

## 3. Chip fast path

1. Receive NASDAQ TotalView-ITCH 5.0 messages through SPI. The messages are Add Order, Order Delete, Order Cancel, Order Executed and Trade.
2. Find the message type, and count each type. This is the feed-handler function.
3. Keep only the selected stock numbers. Find gaps in the sequence.
4. If a price goes past the limit from the Host, send an order.
5. Send a full OUCH 5.0 Enter Order through UART. The constant bytes use approximately 100 of the 512 words.
6. Give the events and the OUCH replies to the Host.

The chip does not keep an order book and does not calculate a strategy.

**Alternative:** if the full order does not fit or is too slow, the chip sends a short frame with the side, stock number and price. The testbench then makes the OUCH message. The displays give these orders the label "testbench-expanded".

## 4. Python parts

The folder is `test/verif/lib/market/`.

| Part | Function | Source |
|---|---|---|
| **Exchange** | Accepts, rejects and cancels orders. Matches orders by price and then by time. Sends the feed and the replies | A small matching library after a [trial](tooling.md#tool-trials), or our own code |
| **Feed generator** | Makes market events from a seed: normal flow, bursts, price jumps | Our own code |
| **Packer and decoder** | ITCH and OUCH bytes | Packer from the Essenceia XML layout. Essenceia libraries decode |
| **Order book** | Book of the full engine | Our own code |
| **Strategy** | Market making: one bid and one ask around the midpoint. It moves the two prices when the inventory changes | Our own code |
| **Risk checks** | See the table below | Our own code |
| **Reference order book** | Checks our order book | itch-book. If it cannot update after each message, use a separate small book (question 26) |

| Risk check | Condition | Effect |
|---|---|---|
| Quantity | The order or the inventory is larger than the limit | No order |
| Rate | More than *n* orders in a time window | No order in this window |
| Stale data | No message for a given time, or a gap in the sequence | Cancel the open orders. Wait for new data |
| Price | The order price is too far from the last trade | No order |
| Emergency stop | The user or the Host stops the system | The Host stops the order Thread. The UART line stays at its idle level |

The risk checks of the full engine operate before the Host writes a new limit to the chip. They do not stop an order that the fast path already sends. State this limit in the write-up.

**Two decisions for each message.** The full engine also calculates the fast-path decision in Python. Each order of the chip must agree with this decision. The two implementations must have different authors or sessions.

## 5. Workload D: tick-to-trade and relay

Workload D has no reply from the exchange. It measures the chip alone.

| Mode | Data path | Pass condition | Main result |
|---|---|---|---|
| **Feed handler** | ITCH through SPI, events to the Host | Each type count, selected message and sequence gap is correct | Maximum message rate |
| **Tick-to-trade** | ITCH through SPI, decision in the chip, OUCH order through UART | Each order agrees with the Python decision, and the price agrees with the reference order book | Processing latency and total latency |
| **Relay** | ITCH through SPI, then the same bytes through UART or 10BASE-T | An order book from the recovered bytes is equal to the reference. No message is lost or incorrect | Maximum burst throughput before a FIFO overflow |

| Condition from | In Workload D |
|---|---|
| Workload A | The ITCH messages come in bursts with random gaps |
| Workload B | A UART management link and I²C traffic operate at the same time |
| Workload C | Sequence gaps, incorrect messages, messages in the wrong order, difficult SPI phases, and a reset or load in a burst |

Workload D runs on our chip only and has no score.

## 6. Workload H: closed trading loop

In Workload H, the exchange answers. The orders of the chip change the market, and the market changes the next order.

| Scenario | Event | Pass condition |
|---|---|---|
| **Normal** | The exchange accepts and fills orders | The inventory of the engine is equal to the inventory at the exchange |
| **Reject** | The exchange rejects an order | The engine removes the order. It does not send the same order again without a new decision |
| **Late reply** | The reply comes after 1 to 100 ms | No duplicate order. The inventory is correct after the reply |
| **Price jump** | The price moves by many ticks in one message | The risk check operates. No order goes past the price limit |
| **Gap** | Messages are lost | Stale data: the engine cancels its orders and recovers with a snapshot of the book |
| **Congestion** | The Host does not read its FIFO | The chip stalls or sets an overflow flag. The engine detects the lost events |
| **Emergency stop** | The user stops the system in a burst | No new order starts after the documented number of clocks |

The profit of the strategy is not a result of the chip. Show it only in the Emulator, with the seed.

## 7. Measurements

### Latency

| Name | Start | End |
|---|---|---|
| **Processing latency** | Last SPI bit of the message | First edge of the order |
| **Total latency** | Last SPI bit of the message | Last bit of the order |

We also divide the path into stages:

| Stage | Start | End | Measured with |
|---|---|---|---|
| 1 Receive | First SPI bit | Last SPI bit | Pins |
| 2 Parse and decide | Last SPI bit | Decision | A marker pin that the Program changes |
| 3 Start the order | Decision | First UART edge | Marker pin and pins |
| 4 Send | First UART edge | Last UART bit | Pins |
| 5 Exchange | Last UART bit | First bit of the reply | Exchange time (Workload H) |
| 6 Host notification | Last bit of the reply | `HOST_IRQ` | Pins |

Report the minimum, mean, p50, p95, p99, p99.9 and maximum for each seed and condition. For p99.9, use a minimum of 10,000 messages. Give clocks and nanoseconds.

**Time sources.** Use the clock number of the simulation for all stages. On a real board, the Host and the chip have different clocks. Do not subtract a Host time from a chip time without a calibration.

Compare the results with two references:

| Reference | Definition | Meaning of a difference |
|---|---|---|
| **Oracle** | A trader without delay | The cost of the wire time and the chip time |
| **Spec** | SPI time, Timing Contract clocks and UART time | A defect or jitter |

For each order, the testbench also calculates the slippage in ticks, and the missed and late fills.

### Other measurements

| Measurement | Unit |
|---|---|
| Market events and decoded messages | Messages per second, number |
| Sequence gaps | Found, sent |
| FIFO level | Maximum and distribution |
| Longest burst without a loss | Messages |
| Dropped events | Number |
| Recovery time after a fault | Clocks, from the end of the fault to the next correct order |

## 8. Displays

| Display | Use | Tool |
|---|---|---|
| [Emulator](../emulator/emulator.md#trading-view), Trading view | Live and interactive | Our own UI |
| Trading replay page | Static page with recorded results, for GitHub Pages and the write-up | FINOS Perspective |

The two displays read the same records. Make the record format first.

A replay of real NASDAQ data is for the demo only (question 22).

## 9. Dates

| Date | Result |
|---|---|
| Dec 18 | Record format, feed generator, packer and decoder, reference order book |
| Dec 23 | Exchange, order book, strategy and risk checks, tested without the chip |
| Dec 30 | Workloads D and H on the chip model, in the Emulator and on the replay page |
| Jan 8 | Workloads D and H on the RTL, with the Oracle and Spec comparison. 10BASE-T relay if question 25 permits it |
| Stretch | Slippage report, replay of real data |
