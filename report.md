# Zhuyin in Smooth

Windows 10.0.26100.0, Smooth: D:\a\smooth\smooth\tests\typing\smooth.exe

99 of 99 cases ran.

| Group | Passed | After a retry | Failed | Skipped |
|---|---|---|---|---|
| compose | 3 | 1 | 1 | 0 |
| switch | 1 | 0 | 0 | 0 |
| fields | 2 | 0 | 0 | 0 |
| long | 2 | 0 | 0 | 0 |
| fast | 2 | 0 | 1 | 0 |
| phrases | 60 | 0 | 0 | 0 |
| syllables | 26 | 0 | 0 | 0 |

## Failures

| Case | What it checks | Step | Text box | Smooth | Keys |
|---|---|---|---|---|---|
| replace-cancel | Cancel after composing over a selection | 5 | 測試 | 測 | `hk4g4 &#124; {ENTER} &#124; {S-LEFT} &#124; su3cl3 &#124; {ESC}` |
| shift-fast | Shift+Home let go at once, then composing | 5 | 你好 | 你好測試 | `hk4g4 &#124; {ENTER} &#124; {S-HOME} &#124; su3cl3 &#124; {ENTER}` |
