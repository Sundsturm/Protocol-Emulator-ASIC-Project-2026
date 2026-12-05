---
status: proposed (provisional until the Dec 9, 2026 area experiment)
---

# Several State Machines with a per-State-Machine Event Unit

Programs run on N independent State Machines (target N=4, brought up at N=2) that share one Instruction Memory. Each State Machine has an Event Unit with two Matchers. A Matcher fires on steady levels on chosen pins plus an edge on one pin, preempts any stall or delay, and jumps to its vector. We chose this because I²C Target is committed. A Target must notice START and STOP at any moment, even mid-byte. A single instruction stream that waits on one condition at a time cannot do that without spending a whole State Machine on polling. The Event Unit also covers UART break and USB end-of-packet, so it directly serves the competition's main criterion: programming protocols we did not plan for.

## Considered options

- **Barrel-threaded pipeline** (one fetch/decode/execute, N contexts issuing round-robin). It shares logic and pairs naturally with an SRAM Instruction Memory, whose registered read suits a pipelined fetch. Rejected *by default* because per-State-Machine area is expected to be dominated by registers and FIFOs, not decode, and each context would be capped at clk/N. This hypothesis is unverified. Barrel remains Candidate B and is chosen if the Dec 9 synthesis shows read port + decode/execute above ~40% of per-State-Machine area with N ≥ 4, or if an SRAM Instruction Memory wins the Dec 11 experiment.
- **Matcher on levels only.** Rejected: "SCL high and SDA low" also matches every data-0 bit when SCL rises, so it cannot distinguish START from data.
- **One Matcher per State Machine.** Rejected: an I²C Target needs START and STOP armed at the same time.

## Consequences

- Every Event Unit clause becomes a formal property: preemption of stalls and delays, stalled instruction not committed, registers kept, one-shot re-arm, Matcher 0 wins ties, fixed latency of 2 synchronization cycles + 1.
- The Event Unit is parameter-gated, so it can be removed if timing or area demands it.
