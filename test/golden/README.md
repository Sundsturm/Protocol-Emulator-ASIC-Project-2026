# golden

**If you write RTL for this chip, stop here.** RTL authors and their AI sessions do not read this folder.

## Reason

We compare the model with the RTL in each clock. This comparison finds a bug only if the two authors made different errors.

1. The specification has a sentence with two possible meanings.
2. The author of the model selects the wrong meaning.
3. If the RTL author reads the model, the RTL gets the same wrong meaning.
4. The comparison passes, and the bug goes to the silicon.

This occurred in Loom. Two bugs were in its specification, model and RTL at the same time. None of its 13 recorded bugs came from the comparison of the model with the RTL ([details](../../docs/verification/golden-model/golden-model.md#71-limits-of-loomsim)).

## What RTL authors can do

- Run each bench in `test/verif/`. The report shows the clock, the signal, the expected value and the received value.
- Use the Model engine of the [Emulator](../../docs/emulator/emulator.md).
- Ask a question in [open-questions.md](../../docs/open-questions.md). The answer goes into `spec.md`, where the two authors can read it.

## Contents

[golden-model-organization.md](../../docs/verification/golden-model/golden-model-organization.md) gives the files, the interface and the order of the work.
