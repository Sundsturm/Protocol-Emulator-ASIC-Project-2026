# Rules for AI sessions

## Workflow

### ISA, Architecture, RTL
Read [ADR 0010](docs/adr/0010-own-architecture.md) before you work on the architecture, the ISA or the RTL.
Docs repo and plans are in Linear and also in docs/isa and cos/rtl

### Verification
Read the relevant docs in verification then work on the verification. Docs repo and plans are in Linear and also in docs/verification.

### Working on issues
Read Linear issues in https://linear.app/orpheus016/project/jane-street-asic-160d89a77b40/issues first. This depends on the person but i will make the one sub issue in linear as issue in github. Then in github decompose again into several sub issues. One commit in github issue solves on sub issue. Then in linear, the sub issue is marked as in review. The main issue is marked as done when all sub issues are done and pr merged. I manually mark the issue done in linear.

### Spontaneous Improvement
Write another issue or sub issue in linear then in github. Continue to subsection working on issues for the workflow.

## Do and Donts
- Always find relevant reference before touching the code. If you are not sure, ask a person.
- Always **Use published documents first:** protocol specifications, datasheets, the RISC-V specification and papers
- Always use ASD-STE 100 everytime people writedocs.
- Do not take full chip design from Loom. Only take whats appropriate and best from them to us. We can use their performance numbers, known bugs, and helpers for tests. Record each helper in [sources.md](docs/sources.md).
- Do not read `test/golden/` If you wrote the model of a block, do not write its RTL.
- Do not fill in the column "Answer" in [open-questions.md](docs/open-questions.md). A person does this. When a person asks for a review, fill in "Review".