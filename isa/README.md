# isa

**On hold:** the Thread table and its assembler ([ADR 0010](../docs/adr/0010-own-architecture.md)). The register table and the `.pio` Programs continue.

Tables of the Thread instructions and of our Host registers. Change only `threads.yaml` and `registers.yaml`. Then run:

```
python -m isa.tools.isa check
python -m isa.tools.isa gen
```

[docs/isa/isa.md](../docs/isa/isa.md) is the introduction.
