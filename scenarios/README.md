# Scenarios

Each folder has a start file, a list of commands and the results they must give. The expected results were worked out by hand, not copied from the program.

| Folder | What it checks |
|---|---|
| `00_example` | A short tour of everything below |
| `01_basic_checks` | Unknown devices, wrong amounts, time going backwards, a closed device |
| `02_qr_and_borrowing` | Broken QR codes, borrowing limits, returning and borrowing again |
| `03_clock_and_order` | Two actions with the same clock value are ordered by device number |
| `04_rollback_and_local_view` | An accepted action is rolled back when an earlier one arrives late |
| `05_mobile_data_and_lost_reply` | Small batches on mobile data, sending again after a lost reply |
| `06_network_battery_backoff` | Growing wait times after network errors, low battery |
| `07_app_restarts` | The app closing in the middle of a write |
| `08_no_double_counting` | An action known to both sides is counted once |

```bash
python tools/run_scenarios.py                                  # all of them
python tools/run_scenarios.py 04_rollback_and_local_view       # only one
```
