# Zhuyin and Japanese typing tests for Smooth

`zhuyin-test.ps1` types Zhuyin through Microsoft Bopomofo into Smooth 0.6.0 and into a standard Windows text box, and compares the two after every step.
It needs Windows 11, Windows PowerShell and Microsoft Bopomofo with the standard keyboard layout. It downloads `smooth.exe` 0.6.0 and checks its SHA-256.

    powershell -ExecutionPolicy Bypass -File zhuyin-test.ps1 -Quick    47 cases
    powershell -ExecutionPolicy Bypass -File zhuyin-test.ps1           491 cases

Japanese runs after Zhuyin, with the same script. It needs the Japanese keyboard (Microsoft IME, romaji input), added in Windows under Settings > Time & language > Language & region:

    powershell -ExecutionPolicy Bypass -File zhuyin-test.ps1 -Language ja -Quick    51 cases
    powershell -ExecutionPolicy Bypass -File zhuyin-test.ps1 -Language ja           209 cases

Afterwards Windows may still be on the Japanese keyboard; Win+Space changes it back.

Leave the keyboard and mouse alone while it runs. Clicking another window stops it.
Smooth runs with `--try` and an empty temporary data folder. Results go to `results-<language>-<time>`: `report.md`, `results.json` and pictures of the area around the field.

Not covered: the Wi-Fi password, the clipboard search, other Zhuyin keyboard layouts. Where the candidate window opens is only in the pictures.
Checked so far only against a simulated input method on Linux, not on Windows.

`make-cases.py` writes `cases.json`, `make-cases-ja.py` writes `cases-ja.json`. Phrases and readings: McBopomofo (MIT licence).
