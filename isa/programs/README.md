# programs

All Programs of the chip, with one folder for each protocol. `.loom` files run on a Thread, and `.pio` files run on a PIO Lane. [programs.yaml](programs.yaml) gives the target, the start point and the status of each Program.

Most files are stubs now. To start, find your Program and open its file:

```
python -m isa.tools.programs list
```

[docs/isa/isa.md](../../docs/isa/isa.md#add-a-program) tells how to add a Program.
