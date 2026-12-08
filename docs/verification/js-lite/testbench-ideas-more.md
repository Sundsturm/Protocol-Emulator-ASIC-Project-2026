I would make the stretch goal considerably more ambitious than supporting CAN, USB, and Ethernet.

Build an **HFT Market Data and Execution Laboratory around your PIO ASIC**.

The idea is to demonstrate that your chip can participate in a realistic FPGA-engineering workflow:

1. Receive a stream of market data.
2. Decode and monitor the protocol.
3. Extract market events.
4. Feed a trading strategy or hardware trading-engine model.
5. Generate outbound order messages.
6. Monitor acknowledgements and execution reports.
7. Inject faults, congestion and timing disturbances.
8. Measure the complete system's latency and correctness.

The important distinction: you are not claiming to reproduce Jane Street's production FPGA latency. You are demonstrating that you understand the engineering problems surrounding deterministic market-data processing, hardware/software boundaries, protocol correctness, observability and verification.

I would call the project something like:

**PIO-HFT: A Programmable Protocol and Market-Data Execution Platform.**

Your ASIC becomes a programmable interface and observability engine surrounding a simulated trading system.

## **Proposed end-to-end demonstration**

**Market data generator**

Synthetic exchange feed · Timestamped events · Bursts

**PIO ASIC**

Protocol decoding · Event capture · Timestamping · FIFO

**Market data processing**

Feed handler · Order book reconstruction · Event normalization

**Trading engine**

Strategy · Risk checks · Order generation

**PIO ASIC**

Outbound protocol generation · Timestamping · Monitoring

**Exchange simulator**

Order acceptance · Matching · Execution reports

One important engineering decision: don't force the ASIC to perform the entire trading strategy. Let the host CPU or FPGA implement the feed handler and strategy initially. Give the ASIC a clearly defined role in the data path, then progressively move selected functions into hardware.

That allows you to show a working system even if your ASIC's throughput is not sufficient for production HFT.

## **1. Choose the right market-data protocols**

I would study two complementary protocol families:

[What is NASDAQ Totalview? The Complete Guide for Traders - Cyber Trading University](https://images.openai.com/static-rsc-4/Jyh6Jpn5AvQu2UQO82uZrLAMIU8O-Qfyp-Ef07IWTEh4WgpDpVUZsXTyJRKoj9SDTZERPrxUCMgvTUeOBdswxUszuZVM0S0OcC_kXdyUZg2DTCbj1PfPl-5fdeehkqsIN0Re4pLXRHE9vLPwrPtjRJIrvqcpw6-k0JnTJ4kFLpw?purpose=inline)

**Market data: ITCH**

Exchange-to-client feed containing order additions, executions, cancellations and other book events.

[IBKR OMS | Interactive Brokers LLC](https://images.openai.com/static-rsc-4/d7HK0rvgUFO30qsOOFtVHmpBTAWjj_tYCeBKJHOX36OyRYXCqGOpbymvAaKhM3Z-6S7ein4B4a2kuPxPopUxQkm5RckGrdozuKwkHVyUI44Mo1x_0MXAtTui_ZdZf_dLo3S9gH3I6ZDKQEn-ayegDTfgwScXShY9O9E4qfBnctY?purpose=inline)

**Order entry: OUCH**

Client-to-exchange order submission and exchange responses.

These make a natural pair because ITCH distributes market events while OUCH handles order entry. They are not interchangeable protocols.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://github.com\&sz=32)

GitHub+2



For your demonstration, I would use:

- Simplified ITCH-like market-data messages.
- Simplified OUCH-like order-entry messages.
- An exchange simulator with a matching engine.
- A trading strategy with a simple market-making policy.

You don't need to implement the entire production exchange specifications. Document exactly which message types and transport behaviors you support.

One important correction to the earlier architecture: **10BASE-T is not an HFT-grade market-data interface.** Its 10 Mbps bandwidth is useful for demonstrating Ethernet protocol emulation, but not for claiming realistic high-throughput exchange-feed processing. Likewise, the competition ASIC's GPIO interface and pad delays make it unsuitable as a production HFT network interface.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://blog.janestreet.com\&sz=32)

Jane Street Blog+1



Use the market-data application as a system-level engineering demonstration, not a benchmark of production HFT performance.

## **2. Stretch goals I would add**

I would rank these by how much they contribute to both the competition and your HFT demonstration.

[JTAGロジックアナライザ | MITOUJTAGで組み込み開発を楽にする](https://images.openai.com/static-rsc-4/zaIqAWv4h8zoMiKCPb4_AnFSGUUU4VfBPKEcjgShgrfI5dRVTlsHSt0DFPdDf_S8knxtGe4AVgqQtNVjeqkUw66T7QWV-jIyqEmqfcvBzIoq-S6pWoY-ytbik-JBpB8dFMds2HyEw5V-XA1hy914iJjEVaRceG9EVSKDB3WxrBg?purpose=inline)

**1. Hardware timestamping and event capture**

Highest priority

Capture GPIO transitions with a free-running counter, event FIFO and trigger conditions.

Demonstrate:

- First-bit arrival timestamp.
- Packet start/end timestamps.
- Inter-event latency.
- FIFO overflow detection.
- Hardware-triggered capture.

[nxFeed – Enyx](https://images.openai.com/static-rsc-4/Ozz02nTI1zoCuGcLe3fTe0jh0tTg2TrJuG41_HkLmhjJ9RNkCRbou_WhyH92zxbdyJD-ErDXocTY1Et3RA0oO_mqRUEwNeuRQL5mh_65CUIwViHmOnUi3ufKN9M4iu4Y7ER7RtqptVgR51jhkHu_dqowt1UM7HaYX-Ih3_XHp10?purpose=inline)

**2. Programmable feed-handler offload**

High priority

Use programmable instructions to extract selected fields, identify event types and trigger host notifications.

Demonstrate:

- Message classification.
- Sequence-number monitoring.
- Event filtering.
- Hardware-assisted feed parsing.

[How to control a real-time oscilloscope for BER measurements-EEWORLD](https://images.openai.com/static-rsc-4/H103qL0DY0i6uf0CLsXVg4MBdU_mx4l76qYUd3bqLiKxEpVzclVhvjt6kyipV8rKhAMnLUw6JOn44vFcnj1_whX6LGzGsaUkttR4wVbFxPNKTGvuRXiamiTJ1KioT9o7M9pAAGVsbL-UNc9UI1BZCJdv0XXI1lMVTKW97sJQDck?purpose=inline)

**3. Deterministic traffic replay and fault injection**

Replay identical market-data streams and inject controlled faults.

Demonstrate:

- Burst traffic.
- Missing sequence numbers.
- Malformed frames.
- Clock jitter.
- FIFO backpressure.
- Recovery and resynchronization.

[Ultra-Low Latency in FPGA for High-Frequency Trading | by Tejasvi Shiv | FPGAs for Stock Market Trading | Medium](https://images.openai.com/static-rsc-4/LPKvaIP9CXW1FuQ4uhCnX4yR_ZQwk_8WtQ6Kyv8ZEqu8ffyezTX-Ggv1r6sFBzZdF9uQJegi67B1zPU20xJKdtduNg0TW41ZnFHBg3aBTC0r-6vF7HxJJjrR_JmSi-AvZ4MjnTSl9Ol8pxAXAxkpLllnylZRU8UFZiP2FsfmLH4?purpose=inline)

**4. Hardware-triggered order generation**

Allow an ASIC program to react to a programmable event and initiate a preconfigured output sequence.

Demonstrate:

- Event-to-output latency.
- Trigger qualification.
- Conditional execution.
- Risk-limit interlocks.

[Saleae Logic Pro 16 Logic Analyzer 16 Channels & 100MHz (black) - RobotShop](https://images.openai.com/static-rsc-4/-iuGAdl5FKyo4bAqePgbBrll4UvOB7WW4aEc13epb0PexI_qi9ylB0oy2lro4zcD54okOZCoBkqc7OxGuXUUSRvyOKxxoYwJ7jLBxDxPFMzVZ5JyR2b7BRoY2yhO71b4l6gJ_4uQkyH6Ld-z1lDmoFbFzvHli9Lgl3rut666PZw?purpose=inline)

**5. Multi-protocol observability**

Run a market-data interface, an order-control interface and a debug interface concurrently.

Demonstrate:

- Concurrent state machines.
- Pin ownership.
- Cross-protocol event correlation.
- Trace capture.

[FPGA Pre-Trade Risk Check | Algorithms in Logic](https://images.openai.com/static-rsc-4/BiNEWceoKQXcieCmRA1pCdyr0WEmRj0dvyijCv4a3pO5rBCchwe58Cr1eXKD6qr3PUUBna0EA-zwxk-Ivq2VbsLfhoK1G6zEKgwf7Jz9H7VlzgKxLTLGsua7us3vFMxwbV3Clip6G-9Gj__NLpPtUwEWB5c-9CXTviQSy33fS6s?purpose=inline)

**6. Hardware safety and risk interlocks**

A separate programmable monitor can prevent unsafe order-trigger sequences.

Demonstrate:

- Maximum order quantity.
- Maximum message rate.
- Emergency disable.
- Stale-data detection.
- Watchdog timeout.

My preferred combination is 1, 2, 3 and 5. These are directly relevant to a general-purpose protocol emulator and make a much stronger demonstration than implementing several additional protocols without a coherent use case.

## **3. The architecture I would use for your HFT demonstration**

There is a subtle but important design choice here: keep the actual network interface outside the PIO ASIC.

Use a PC or FPGA development board for network ingress, and make your ASIC responsible for programmable serial I/O, event capture, control and observability.

[Nanosecond-class Super Low Latency EMAC/TCP/UDP IP for Fintech - Design Gateway](https://images.openai.com/static-rsc-4/Y8fRT6aKWHZpg3SjJmTO3Al6cHhMTSOhaqxTYANDQ-6MWqjH8_yignpeQT8PfwaaDzzLer3OPlM-cfXWNI9SVeUr8hOu_4BFJoab6rj_yNYEinK97ze_SuUPYBeZlyqO2RVeZGloEPl_v5vG9ePta2iyoCEjEqIHj8OZoMRxQJg?purpose=inline)

[dgway.com](https://dgway.com/Lowlatency-IP_X_E.html?utm_source=chatgpt.com)

A practical topology:

**PC / exchange simulator**

ITCH-like feed generator · Matching engine · OUCH-like order interface

Ethernet / UDP

**FPGA or host-side feed handler**

Packet reception · Sequence checking · Event normalization

**Trading engine**

Order book · Strategy · Risk checks

**PIO ASIC**

Event capture · Timestamping · Triggering · Protocol I/O

SPI / GPIO control and event interface

**Exchange simulator / hardware-in-the-loop testbench**

Order acceptance · Matching · Acknowledgements · Execution reports

For a first demonstration, use the ASIC RTL model in the simulation environment. Then use the fabricated chip as an instrumented hardware sidecar when available.

Don't claim that the ASIC is processing full-speed Ethernet market data if the FPGA or host is actually doing that work.

### **What should the actual demonstration look like?**

I would build a simple market-making strategy:

1. Generate a synthetic stream of order additions, cancellations and executions.
2. Reconstruct the best bid and ask.
3. Calculate the midpoint.
4. Generate a bid/ask quote around the midpoint.
5. Apply inventory and order-size limits.
6. Send orders to the simulated exchange.
7. Receive acknowledgements and executions.
8. Record the entire event timeline.

Then introduce disturbances:

- Market-data bursts.
- Lost messages.
- Out-of-order events.
- Sudden price movements.
- Delayed acknowledgements.
- FIFO congestion.
- Protocol errors.

The important demonstration is that your protocol engine continues to behave deterministically, detects faults and provides useful instrumentation.

## **4. Reading queries: the research roadmap**

These are the queries I would actually use in Google Scholar, IEEE Xplore, GitHub and Google. They are deliberately specific rather than generic searches for HFT.

### **A. FPGA-based HFT architecture**

Start here

Copy these queries:

```
FPGA low latency trading architecture market data feed handler
FPGA hardware market data parser order book reconstruction
FPGA ITCH feed handler hardware implementation
FPGA OUCH order entry hardware implementation
FPGA deterministic latency trading system architecture
FPGA hardware order book builder market by order
FPGA feed handler pipeline nanosecond latency
```

Study:

- How market data is received.
- How binary messages are decoded.
- How order books are reconstructed.
- How trading decisions are triggered.
- How orders are transmitted.

A particularly relevant project is the Columbia FPGA market-data parser and hardware order-book project. It explicitly compares hardware processing with a CPU implementation.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://www.cs.columbia.edu\&sz=32)

cs.columbia.edu



### **B. Exchange protocols and market-data infrastructure**

```
NASDAQ ITCH 5.0 protocol specification
NASDAQ OUCH order entry protocol specification
MoldUDP64 market data transport protocol
SoupBinTCP market data protocol
ITCH sequence number gap recovery
OUCH order acknowledgement execution report
market by order versus market by price order book
```

Useful starting points:

- [NASDAQ ITCH reference specification](https://www.nasdaq.com/docs/ITCH%20Reference%20Data.pdf?utm_source=chatgpt.com#page=7)
- [Open Markets Initiative ITCH documentation](https://github.com/Open-Markets-Initiative/Open-Markets-Initiative/blob/main/Protocols/Itch.md?utm_source=chatgpt.com)
- [SGX ITCH/OUCH versus OMnet comparison](https://www.sgx.com/platforms?utm_source=chatgpt.com)

One important exercise: implement sequence-gap detection and recovery in your simulator. This is a much more meaningful market-data feature than merely decoding message bytes.

### **C. Hardware timestamping and deterministic execution**

```
FPGA hardware timestamping event capture architecture
FPGA deterministic latency measurement methodology
FPGA nanosecond timestamp counter implementation
FPGA clock domain crossing timestamp FIFO
FPGA latency histogram hardware implementation
FPGA trigger based logic analyzer event capture
PTP IEEE 1588 FPGA hardware timestamping
```

Fundamentals to understand:

- Free-running counters.
- Clock-domain crossing.
- Metastability.
- Timestamp uncertainty.
- FIFO latency.
- Trigger qualification.
- Clock synchronization.

I would prioritize hardware event capture and timestamping over attempting to implement PTP in your first version.

### **D. Programmable protocol engines and architecture**

```
RP2040 PIO architecture instruction set analysis
TI PRU programmable real time unit architecture
programmable IO protocol engine architecture
FPGA microcoded protocol engine programmable serial interface
event driven programmable state machine hardware
multi context microcoded execution engine hardware
shared execution pipeline multiple state machines FPGA
hardware pin ownership arbitration architecture
```

This is where you should explore architectural differentiation.

Questions to investigate:

- Can multiple programs execute independently?
- Can an event interrupt a running program?
- Can one engine monitor another engine's pins?
- Can you capture a timestamp without stalling execution?
- Can a program recover after an unexpected protocol event?

### **E. Verification and adversarial testing**

```
cocotb constrained random protocol verification
SystemVerilog formal verification FIFO safety properties
formal verification programmable IO state machine
FPGA protocol verification reference model scoreboard
hardware in the loop network protocol fault injection
property based testing serial communication protocols
differential testing hardware software protocol implementation
```

For your competition entry, I would particularly investigate differential testing:

- Run the same protocol program in a software ISA simulator.
- Run it in RTL simulation.
- Compare every architectural state transition.
- Compare GPIO output traces cycle by cycle.
- Inject randomized inputs and compare again.

This provides a strong verification argument for your programmable architecture.

## **5. The stretch goals I would put in your actual PRD**

Here is the priority I would use, separating competition relevance from the HFT demonstration.

| Stretch goal                     | Competition value | HFT demo value |
| -------------------------------- | ----------------- | -------------- |
| Hardware timestamping            | Very high         | Very high      |
| Event-driven execution           | Very high         | Very high      |
| Logic analyzer / trace capture   | Very high         | Very high      |
| Concurrent protocol engines      | High              | High           |
| CRC and line coding accelerators | High              | Medium         |
| Sequence-gap monitoring          | Medium            | Very high      |
| Deterministic traffic replay     | High              | Very high      |
| Trigger-based output generation  | High              | Very high      |
| CAN                              | Medium            | Low            |
| USB low-speed                    | High              | Low            |
| 10BASE-T                         | Very high         | Medium         |

The values are my engineering prioritization, not Jane Street's official scoring.

Notice something: USB and Ethernet are valuable competition stretch goals, but they aren't necessarily the best features for your HFT demonstration.

You should not let the HFT application dictate the entire ASIC architecture.

## **6. What to measure in the final demonstration**

I would make these metrics visible in a dashboard.

| Metric                    | What it demonstrates       |
| ------------------------- | -------------------------- |
| Market events/s           | Feed-processing throughput |
| Messages decoded          | Functional correctness     |
| Sequence gaps detected    | Reliability                |
| Event capture latency     | Hardware responsiveness    |
| Trigger-to-output latency | Execution determinism      |
| FIFO occupancy            | Buffering behavior         |
| Maximum burst length      | Stress tolerance           |
| P50/P99/P99.9 latency     | Latency distribution       |
| Dropped events            | Data integrity             |
| Recovery time             | Fault tolerance            |

Keep the latency measurements separated into:

1. Network reception.
2. Feed parsing.
3. Event notification.
4. Trading decision.
5. Order generation.
6. Exchange response.

Report both cycle counts and nanoseconds. Do not mix host software timestamps with ASIC clock-domain timestamps without calibrating their relationship.

Also, don't describe the result as a low-latency HFT system simply because its median latency is low. Tail latency, measurement boundaries, clock synchronization and workload reproducibility matter.

## **7. The five references I would prioritize**

[Ultra-Low Latency in FPGA for High-Frequency Trading | by Tejasvi Shiv | FPGAs for Stock Market Trading | Medium](https://images.openai.com/static-rsc-4/JVc9rgCjPddl_nHRhljv4WjGfbZVzpDeAT_CW9uASamxhZ4LBsb2SsvOpjPQym3cPSWhNEYOW538moX_jU3CLrjy5Q4x_BXH3aAbtDfi6sYjtOzfq_phLpzyg3Cndu9g5uUocGoLokW1fSZFR5ax6r1oWiov6Zhf0bnrqfq3Q1w?purpose=inline)

**1. FPGA Market Data Parser and Hardware Order Book**

Columbia University, 2026

Closest reference to your proposed end-to-end market-data demonstration.

[Read project design document](https://www.cs.columbia.edu/~sedwards/classes/2026/4840-spring/designs/Market-Data-Parser.pdf?utm_source=chatgpt.com#page=1)

[NQTVITCHSpecification | PDF | Integer (Computer Science) | Nasdaq](https://images.openai.com/static-rsc-4/MA_1mfdpGWDlhYyrDTwarV5X2AJ6YGpEEDjl2YvtOsPBsvzBvVN1NronVAvpSikL9nOeYMM5rxj1A1uwnWkrIOCJUMoPx0BGti7auhAJD60q1YO95x8lJ3lBjnTK-CrcHKCYxwFPtKgWzIb1PihhgwFOxZzOcvG4cHwacQy-CdA?purpose=inline)

**2. NASDAQ ITCH specification**

Understand the actual market-data message lifecycle.

[Read specification](https://www.nasdaq.com/docs/ITCH%20Reference%20Data.pdf?utm_source=chatgpt.com#page=7)

[Learn How To Access The Programmable I/O on the Raspberry Pi RP2040 - Make:](https://images.openai.com/static-rsc-4/q67wQeGKsGI3ItjRxdb6-Y6ZukUYaGzsVYnmxfzbha74NR3QydsB7tQqtRns8GVl-1H-EezZ9KOUYJffABIPeWnp5HDyVIGWcFmm4Ji3eMLC435BZdQRbQcpnl38u5aNSsYr8QKfYDILJM46ZVxI4HzUnHTqST-x3vIsqRgtkWo?purpose=inline)

**3. RP2040 PIO architecture**

Understand how programmable pin-level execution works.

[RP2040 datasheet](https://datasheets.raspberrypi.com/rp2040/rp2040-datasheet.pdf?utm_source=chatgpt.com)

[Jane Street Blog - Growing the Hardcaml toolset](https://images.openai.com/static-rsc-4/qjhrG4QXn-f1QVqfB1I9GHVAaVsUlQGFewgm4oqR8V59lsuBj17fe0AOtAKii5bKYk2PsyG4I9DBSSXmHPPY3qYeEJm49-4_iBs0jJbqlHpjAoO-Y7CcDR5uXch1w6kXe4VXUn-m_rRucixC25uj5n698GLo4Qya_kaSiUGigjg?purpose=inline)

**4. Jane Street protocol emulator competition**

Your actual design requirements and judging criteria.

[Official challenge](https://blog.janestreet.com/protocol-emulator-asic-competition/?utm_source=chatgpt.com)

[A Highly Configurable Packet Sniffer Based on Field-Programmable Gate Arrays for Network Security Applications](https://images.openai.com/static-rsc-4/FTbJsPJjsS_KIkvMLxkxU4UIAVN9_psc8XH-OnW8lv3Eu3mgi7BpoEsOW32Ub6CeYeRiEZiEzyxeHyzK-0b_4W6ORsSXL4N4CsTqsJyXDyb2PkKHouyNK-UakqJFr6p3KvIzKq6g9_B0zAVaD_jooERTNAiqscH_Z17ozVzYxtU?purpose=inline)

**5. Cornell High Frequency Trading Club competition plan**

Useful for seeing how another team frames the challenge and plans its implementation. Treat it as a community reference, not an authoritative specification.

[Read project plan](https://github.com/Cornell-High-Frequency-Trading-Club/JS-protocol-emulator-comp/blob/master/plan.md?utm_source=chatgpt.com)

## **My final recommendation**

I would make your project consist of two deliverables:

**Deliverable A — The ASIC**

A genuinely programmable protocol emulator with UART, SPI, I²C, JTAG/SWD, event-driven execution, hardware timestamping and logic-analyzer capabilities.

**Deliverable B — PIO-HFT**

A reproducible market-data and trading-system test environment that uses the ASIC RTL as an instrumented component, with an exchange simulator, feed handler, trading strategy, order execution and adversarial testing.

This is a much stronger story than saying you implemented ten protocols.

It communicates three things:

- You understand why programmable hardware interfaces matter.
- You understand the practical engineering problems in FPGA-based trading systems.
- You can build a complete, measurable hardware/software system rather than just an isolated RTL block.

**One final architectural question:** I would investigate whether the ASIC should support a programmable *event-to-action path* that can trigger a GPIO output directly from a captured event, without waiting for the host CPU. That would let you demonstrate a real hardware-assisted reaction path while keeping the trading strategy and exchange simulation outside the ASIC. It is probably the most interesting intersection between your protocol-emulator competition and the HFT application.