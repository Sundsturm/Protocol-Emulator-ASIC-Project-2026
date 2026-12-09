# Tool trials

Each folder contains the files of one trial in [tooling.md](../../verification/tooling.md#tool-trials). The results are in [Trial results](../../verification/tooling.md#trial-results).

Do these steps first:

1. Run `scripts/setup_venv.sh` and `scripts/setup_tools.sh`.
2. Run `source .venv/bin/activate`.
3. Add `/foss/designs/.local/bin` to `PATH`.

| Folder | Issue | Command, in the folder |
|---|---|---|
| [pyuvm](pyuvm/) | #7 | `python run.py` |
| [pyvsc](pyvsc/) | #9 | `python run.py` |
| [fusesoc](fusesoc/) | #10 | `./run.sh` |
| [allure](allure/) | #11 | `./run.sh` |
| [order_matching](order_matching/) | #17 | `python trial.py` |
| [wavedrom](wavedrom/) | #19 | `python trial.py` |
| [pioemu](pioemu/) | #14 | `./fetch.sh && python trial.py` |
| [dashboard](dashboard/) | #13 | `./run.sh` |
| [pru](pru/) | #16 | `./run.sh` |
| [surfer](surfer/) | #20 | `./run.sh` |
| [loom](loom/) | #12 | `./judges.sh` |
| [covergroups](covergroups/) | #8 | `./run.sh` |
| [sdf](sdf/) | #15 | `./run.sh` |
| [ws_speed](ws_speed/) | #18 | `./run.sh` |
