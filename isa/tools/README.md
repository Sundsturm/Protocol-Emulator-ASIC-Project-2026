# tools

| Tool | Use |
|---|---|
| `python -m isa.tools.isa` | Checks the tables in `isa/` and writes the generated files |
| `python -m isa.tools.asm` | Assembles a Thread Program ([manual](../../docs/isa/assembler.md)) |
| `python -m isa.tools.programs` | Lists, makes and checks the Programs |

`isa/` and `asm/` come from Loom (`thomasgilbert481/tt_um_loom` at `bd6dc4d`), Apache-2.0 ([license](LICENSE.loom)). Each file has a note about its origin. `isa/registers.py` and `programs.py` are our own code.
