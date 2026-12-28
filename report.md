# Japanese in Smooth

Windows 10.0.26100.0, Smooth: D:\a\smooth\smooth\fix\target\fast\smooth.exe

63 of 63 cases ran.

| Group | Passed | After a retry | Failed | Skipped |
|---|---|---|---|---|
| compose | 23 | 5 | 0 | 0 |
| switch | 5 | 0 | 0 | 0 |
| fields | 6 | 0 | 0 | 0 |
| long | 11 | 0 | 0 | 0 |
| fast | 12 | 0 | 1 | 0 |

## Failures

| Case | What it checks | Step | Text box | Smooth | Keys |
|---|---|---|---|---|---|
| shift-fast | Shift+Home let go at once, then composing | 5 | こんにちは | こんにちはてすと | `tesuto &#124; {ENTER} &#124; {S-HOME} &#124; konnnichiha &#124; {ENTER}` |
