<#
  Types Zhuyin (Microsoft Bopomofo) or Japanese (Microsoft IME, romaji) into Smooth with real key presses and compares the result with a standard Windows text box.

    powershell -ExecutionPolicy Bypass -File zhuyin-test.ps1 -Quick     about 40 cases
    powershell -ExecutionPolicy Bypass -File zhuyin-test.ps1            everything
    powershell -ExecutionPolicy Bypass -File zhuyin-test.ps1 -Language ja -Quick     the same for Japanese

  Do not use the keyboard or mouse while it runs. Clicking another window stops it: no key is sent
  unless the window under test is in front.
  Smooth runs with --try and an empty data folder of its own, which is removed at the end.
#>
param(
    [string]$SmoothExe = '',
    [string]$Out = '',
    [string[]]$Group = @(),
    [ValidateSet('zh', 'ja')][string]$Language = 'zh',
    # '2/4' runs the second quarter, to share the work between machines.
    [ValidatePattern('^\d+/\d+$')][string]$Part = '1/1',
    [switch]$Quick,
    [switch]$Reference
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$VERSION = 'v0.6.0'
$LANG = @{
    zh = @{ Id = 0x0404; Mode = 1; Mask = 9; Cases = 'cases.json'; Name = 'Zhuyin'; Keyboard = 'Chinese (Traditional, Taiwan)'; Try = 'su3cl3'; Gives = [string]::new([char[]](0x4f60, 0x597d)); Method = 'Microsoft Bopomofo with the standard keyboard layout' }
    # Hiragana typed in Latin letters: native, full shape, roman.
    ja = @{ Id = 0x0411; Mode = 25; Mask = 27; Cases = 'cases-ja.json'; Name = 'Japanese'; Keyboard = 'Japanese'; Try = 'konnnichiha'; Gives = [string]::new([char[]](0x3053, 0x3093, 0x306b, 0x3061, 0x306f)); Method = 'Microsoft IME with romaji input' }
}[$Language]
$SHA256 = 'bf679294d0c67624f6a3b18cb7696f0d0abe8dab573194613a09f0adfe42cfc8'

$native = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class Zt {
    [StructLayout(LayoutKind.Sequential)] struct KEYBDINPUT { public ushort vk, scan; public uint flags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Sequential)] struct MOUSEINPUT { public int dx, dy; public uint data, flags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Explicit)] struct U { [FieldOffset(0)] public KEYBDINPUT k; [FieldOffset(0)] public MOUSEINPUT m; }
    [StructLayout(LayoutKind.Sequential)] struct INPUT { public uint type; public U u; }
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, INPUT[] i, int size);
    [DllImport("user32.dll")] static extern uint MapVirtualKey(uint c, uint t);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern IntPtr GetKeyboardLayout(uint thread);
    [DllImport("user32.dll")] static extern int GetKeyboardLayoutList(int n, IntPtr[] l);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, IntPtr l, uint f, uint ms, out IntPtr r);
    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
    [DllImport("imm32.dll")] static extern IntPtr ImmGetDefaultIMEWnd(IntPtr h);

    public static void DpiAware() { try { SetThreadDpiAwarenessContext(new IntPtr(-4)); } catch (EntryPointNotFoundException) { } }
    public static uint ForegroundPid() { uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p); return p; }
    public static void Front(IntPtr h) {
        // Windows lets the program that sent the last input choose the window in front.
        INPUT[] nothing = new INPUT[1];
        SendInput(1, nothing, Marshal.SizeOf(typeof(INPUT)));
        SetForegroundWindow(h);
    }
    public static IntPtr[] Windows(uint pid, string cls) {
        List<IntPtr> l = new List<IntPtr>();
        EnumWindows(delegate(IntPtr h, IntPtr x) {
            uint p; GetWindowThreadProcessId(h, out p);
            StringBuilder s = new StringBuilder(256); GetClassName(h, s, 256);
            if (p == pid && (cls == "" || s.ToString() == cls)) l.Add(h);
            return true;
        }, IntPtr.Zero);
        return l.ToArray();
    }
    public static string Title(IntPtr h) { StringBuilder s = new StringBuilder(8192); GetWindowText(h, s, 8192); return s.ToString(); }
    public static void Post(IntPtr h, int m) { PostMessage(h, (uint)m, IntPtr.Zero, IntPtr.Zero); }

    public static int Language(IntPtr h) { uint p; return (int)(GetKeyboardLayout(GetWindowThreadProcessId(h, out p)).ToInt64() & 0xffff); }
    public static bool AskFor(IntPtr h, int language) {
        IntPtr[] l = new IntPtr[64]; int n = GetKeyboardLayoutList(64, l);
        for (int i = 0; i < n; i++) if ((l[i].ToInt64() & 0xffff) == language) { PostMessage(h, 0x50, IntPtr.Zero, l[i]); return true; }
        return false;
    }
    static long Ime(IntPtr h, int what, int value) {
        IntPtr r; SendMessageTimeout(ImmGetDefaultIMEWnd(h), 0x283, new IntPtr(what), new IntPtr(value), 2, 1000, out r); return r.ToInt64();
    }
    /// Input method on, and its own script rather than English.
    public static bool Native(IntPtr h, int mode, int mask) {
        Ime(h, 6, 1);
        long m = Ime(h, 1, 0);
        if ((m & mask) != mode) { Ime(h, 2, ((int)m & ~mask) | mode); Thread.Sleep(60); }
        return (Ime(h, 1, 0) & mask) == mode;
    }

    static readonly Dictionary<string, int> Names = new Dictionary<string, int> {
        {"ENTER",13},{"ESC",27},{"BACK",8},{"LEFT",37},{"UP",38},{"RIGHT",39},{"DOWN",40},{"HOME",36},{"END",35},{"DEL",46},{"PGUP",33},{"PGDN",34},{"SHIFT",0xA0},{"TAB",9},
        {"F6",117},{"F7",118},{"F8",119},{"F9",120},{"F10",121},{"IMEON",0x16},{"IMEOFF",0x1A} };
    static int Vk(char c) {
        if (c >= 'a' && c <= 'z') return c - 32;
        if (c >= 'A' && c <= 'Z' || c >= '0' && c <= '9') return c;
        switch (c) { case '_': return 32; case ';': return 0xBA; case ',': return 0xBC; case '-': return 0xBD; case '.': return 0xBE; case '/': return 0xBF; }
        throw new ArgumentException("no key for " + c);
    }
    static INPUT Key(int vk, bool up) {
        INPUT i = new INPUT(); i.type = 1;
        i.u.k.vk = (ushort)vk; i.u.k.scan = (ushort)MapVirtualKey((uint)vk, 0);
        i.u.k.flags = (up ? 2u : 0u) | (vk >= 33 && vk <= 46 ? 1u : 0u);
        return i;
    }
    /// Every element is one key press, with Shift around it where asked for.
    public static List<int[]> Parse(string s) {
        List<int[]> l = new List<int[]>();
        for (int i = 0; i < s.Length; i++) {
            if (s[i] != '{') { l.Add(new int[] { Vk(s[i]), 0 }); continue; }
            int e = s.IndexOf('}', i); string n = s.Substring(i + 1, e - i - 1); i = e;
            int shift = 0;
            if (n.StartsWith("S-")) { shift = 1; n = n.Substring(2); }
            l.Add(new int[] { n.Length == 1 ? Vk(n[0]) : Names[n], shift });
        }
        return l;
    }
    /// False when another program came to the front; nothing more is typed then.
    public static bool Type(string s, int delay, uint pid) {
        List<INPUT> all = new List<INPUT>();
        foreach (int[] k in Parse(s)) {
            if (k[1] == 1) all.Add(Key(0xA0, false));
            // People hold Shift for a moment. Smooth asks for it only after it has emptied its queue.
            if (k[1] == 1 && delay > 0) { if (!Send(all, pid)) return false; all.Clear(); Thread.Sleep(40); }
            all.Add(Key(k[0], false)); all.Add(Key(k[0], true));
            if (k[1] == 1 && delay > 0) { if (!Send(all, pid)) return false; all.Clear(); Thread.Sleep(40); }
            if (k[1] == 1) all.Add(Key(0xA0, true));
            if (delay > 0) { if (!Send(all, pid)) return false; all.Clear(); Thread.Sleep(delay); }
        }
        return all.Count == 0 || Send(all, pid);
    }
    static bool Send(List<INPUT> l, uint pid) {
        if (ForegroundPid() != pid) return false;
        return SendInput((uint)l.Count, l.ToArray(), Marshal.SizeOf(typeof(INPUT))) == l.Count;
    }
}
'@

$form = @'
using System;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

/// A standard text box. The title tells what is in it and what is being composed, separated by U+001F.
public class ZtReference : Form {
    [DllImport("imm32.dll")] static extern IntPtr ImmGetContext(IntPtr h);
    [DllImport("imm32.dll")] static extern bool ImmReleaseContext(IntPtr h, IntPtr c);
    [DllImport("imm32.dll", CharSet = CharSet.Unicode)] static extern int ImmGetCompositionStringW(IntPtr c, int kind, byte[] b, int n);
    [DllImport("imm32.dll")] static extern bool ImmNotifyIME(IntPtr c, int action, int index, int value);
    readonly TextBox box = new TextBox();
    readonly Timer timer = new Timer();
    public ZtReference() {
        Width = 640; Height = 130; TopMost = true; StartPosition = FormStartPosition.CenterScreen;
        box.Left = 12; box.Top = 20; box.Width = 600; box.Font = new Font("Microsoft JhengHei UI", 14); box.ImeMode = ImeMode.NoControl;
        Controls.Add(box);
        timer.Interval = 15; timer.Tick += delegate { Tell(); }; timer.Start();
        Shown += delegate { box.Focus(); };
        Activated += delegate { box.Focus(); };
    }
    void Tell() {
        string s = "";
        IntPtr c = ImmGetContext(box.Handle);
        if (c != IntPtr.Zero) {
            int n = ImmGetCompositionStringW(c, 8, null, 0);
            if (n > 0) { byte[] b = new byte[n]; ImmGetCompositionStringW(c, 8, b, n); s = Encoding.Unicode.GetString(b); }
            ImmReleaseContext(box.Handle, c);
        }
        string t = "ZT\u001f" + s + "\u001f" + box.Text;
        if (Text != t) Text = t;
    }
    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x8001) {
            IntPtr c = ImmGetContext(box.Handle);
            if (c != IntPtr.Zero) { ImmNotifyIME(c, 0x15, 4, 0); ImmReleaseContext(box.Handle, c); }
            box.Clear(); box.Focus(); Tell();
        }
        base.WndProc(ref m);
    }
}
'@

if ($Reference) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    Add-Type -TypeDefinition $form -ReferencedAssemblies System.Windows.Forms, System.Drawing
    [System.Windows.Forms.Application]::Run((New-Object ZtReference))
    exit
}

Add-Type -TypeDefinition $native
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing
[Zt]::DpiAware()

class Stop : System.Exception { Stop([string]$m) : base($m) {} }

if (-not $Out) { $Out = Join-Path $here ("results-$Language-" + (Get-Date -Format 'yyyyMMdd-HHmmss')) }
New-Item -ItemType Directory -Force $Out | Out-Null
$cases = @(Get-Content -Raw -Encoding UTF8 (Join-Path $here $LANG.Cases) | ConvertFrom-Json | ForEach-Object { $_ })
$Group = @($Group | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
if ($Group.Count) { $cases = @($cases | Where-Object { $Group -contains $_.group }) }
if ($Quick) {
    $cases = @($cases | Group-Object group | ForEach-Object {
            $most = if ($_.Name -in 'phrases', 'syllables', 'kana', 'long', 'fast') { 3 } else { 99 }
            $_.Group | Select-Object -First $most
        })
}

$which, $of = $Part -split '/' | ForEach-Object { [int]$_ }
# The first case tells whether Enter is safe in the search, so every part has it.
$number = 0
$cases = @($cases | ForEach-Object { if ($_.id -eq 'commit-enter' -or $number % $of -eq $which - 1) { $_ }; $number++ })

# --- the two windows under test

$FIELDS = @{ todo = 'Add a to-do'; agenda = 'Add to today'; search = 'Search apps' }
$OPENS = @{ todo = 'Home'; agenda = 'Home'; search = 'Start' }
$script:smooth = $null; $script:ref = $null; $script:field = $null; $script:fieldName = ''

function Wait-For([scriptblock]$What, [int]$Ms = 5000) {
    $until = (Get-Date).AddMilliseconds($Ms)
    do {
        $r = & $What
        if ($r) { return $r }
        Start-Sleep -Milliseconds 40
    } while ((Get-Date) -lt $until)
    return $null
}

function Set-InputMethod([IntPtr]$Window) {
    if ([Zt]::Language($Window) -ne $LANG.Id) {
        if (-not [Zt]::AskFor($Window, $LANG.Id)) { throw [Stop]::new("$($LANG.Keyboard) is not among the keyboard languages of this PC. Add it in Settings > Time & language > Language & region.") }
        if (-not (Wait-For { [Zt]::Language($Window) -eq $LANG.Id } 2000)) { throw [Stop]::new("The window did not change to the $($LANG.Keyboard) keyboard.") }
    }
    if (-not [Zt]::Native($Window, $LANG.Mode, $LANG.Mask)) { throw [Stop]::new("The input method did not change to $($LANG.Name) typing.") }
}

function Find-Element([string]$Name, $Type) {
    $byType = New-Object System.Windows.Automation.PropertyCondition ([System.Windows.Automation.AutomationElement]::ControlTypeProperty), $Type
    foreach ($h in [Zt]::Windows([uint32]$script:smooth.Id, 'SmoothShell')) {
        try {
            $root = [System.Windows.Automation.AutomationElement]::FromHandle($h)
            foreach ($e in $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $byType)) {
                $n = $e.Current.Name
                # Apps on the bar are buttons too, so a button has to match as a whole.
                if ($n -eq $Name -or $n.StartsWith("$Name,") -or ($n.StartsWith($Name) -and $Type -eq [System.Windows.Automation.ControlType]::Edit)) { return @{ Element = $e; Window = $h } }
            }
        } catch [System.Windows.Automation.ElementNotAvailableException] {
        } catch [System.Runtime.InteropServices.COMException] {
        }
    }
    return $null
}
function Find-Field([string]$Key) { Find-Element $FIELDS[$Key] ([System.Windows.Automation.ControlType]::Edit) }
function Switch-Panel([string]$Key) {
    $b = Wait-For { Find-Element $OPENS[$Key] ([System.Windows.Automation.ControlType]::Button) } 1500
    if (-not $b -and (Find-Field $Key)) {
        # The open Start panel takes the place of its button, so it is closed with Esc.
        for ($i = 0; $i -lt 5 -and (Find-Field $Key); $i++) {
            (Find-Field $Key).Element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue('')
            Start-Sleep -Milliseconds 150
            Send-Keys '{ESC}' 20 $script:smooth
            $null = Wait-For { -not (Find-Field $Key) } 700
        }
        return
    }
    if (-not $b) { throw [Stop]::new("Smooth shows no '$($OPENS[$Key])' button.") }
    $b.Element.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
}

function Get-SmoothText {
    for ($i = 0; $i -lt 3; $i++) {
        try {
            if ($script:field.Element.Current.Name.StartsWith($FIELDS[$script:fieldName])) {
                return $script:field.Element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value
            }
        } catch { }
        $f = Find-Field $script:fieldName
        if (-not $f) { return '<the field is gone>' }
        $script:field = $f
    }
    return '<the field cannot be read>'
}
function Close-Panel {
    foreach ($k in 'todo', 'search') {
        if (Find-Field $k) {
            Switch-Panel $k
            if (-not (Wait-For { -not (Find-Field $k) })) { throw [Stop]::new('A Smooth panel did not close.') }
        }
    }
    $script:field = $null
}
function Open-Field([string]$Key) {
    if ($script:smooth.HasExited) { throw [Stop]::new('Smooth ended by itself.') }
    $f = Find-Field $Key
    if (-not $f) {
        Close-Panel
        Switch-Panel $Key
        $f = Wait-For { Find-Field $Key }
        if (-not $f) { throw [Stop]::new("Smooth did not open the field '$Key'.") }
        Start-Sleep -Milliseconds 350
        $f = Find-Field $Key
    }
    $script:field = $f; $script:fieldName = $Key
    $pattern = $f.Element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern)
    if (-not (Wait-For { [Zt]::ForegroundPid() -eq $script:smooth.Id } 1000)) { [Zt]::Front($f.Window) }
    if (-not (Wait-For { [Zt]::ForegroundPid() -eq $script:smooth.Id } 2000)) { throw [Stop]::new('Smooth did not come to the front.') }
    # Through accessibility: this puts the caret into the field and empties it.
    $pattern.SetValue('')
    if ($null -eq (Wait-For { if ((Get-SmoothText) -eq '') { 'empty' } } 1500)) { throw [Stop]::new('The field did not become empty.') }
    Set-InputMethod $f.Window
}
function Save-Picture([string]$Name) {
    try {
        $r = $script:field.Element.Current.BoundingRectangle
        # The field and the room around it where the candidates appear, not the whole screen.
        $w = [int]$r.Width + 80; $h = [int]$r.Height + 420
        $b = New-Object System.Drawing.Bitmap $w, $h
        $g = [System.Drawing.Graphics]::FromImage($b)
        $g.CopyFromScreen([int]$r.X - 40, [int]$r.Y - 210, 0, 0, $b.Size)
        $b.Save((Join-Path $Out "$Name.png")); $g.Dispose(); $b.Dispose()
    } catch { Write-Host "  no picture: $($_.Exception.Message)" }
}

function Get-Reference {
    $p = [Zt]::Title($script:refWindow).Split([char]0x1f)
    if ($p.Count -lt 3) { return @{ Composing = ''; Text = '' } }
    return @{ Composing = $p[1]; Text = $p[2] }
}
function Reset-Reference {
    if ([Zt]::ForegroundPid() -ne $script:ref.Id) { [Zt]::Front($script:refWindow) }
    if (-not (Wait-For { [Zt]::ForegroundPid() -eq $script:ref.Id } 2000)) { throw [Stop]::new('The reference window did not come to the front.') }
    for ($i = 0; $i -lt 4; $i++) {
        # Esc first: cancelling through Windows can leave the text of some input methods behind.
        if ((Get-Reference).Composing) { Send-Keys '{ESC}' 20 $script:ref; Start-Sleep -Milliseconds 80 }
        [Zt]::Post($script:refWindow, 0x8001)
        if (Wait-For { $x = Get-Reference; $x.Text -eq '' -and $x.Composing -eq '' } 600) { break }
    }
    if ($i -eq 4) { $x = Get-Reference; throw [Stop]::new("The reference field did not become empty: '$($x.Text)', composing '$($x.Composing)'.") }
    Set-InputMethod $script:refWindow
}

# --- running a case

function Send-Keys([string]$Keys, [int]$Delay, $Process) {
    if (-not [Zt]::Type($Keys, $Delay, [uint32]$Process.Id)) { throw [Stop]::new('Another window came to the front, so typing stopped.') }
}
<# What the text box has after every step. Text that is only being composed is not in Smooth's value, but may be in the box's. #>
function Invoke-Reference($Case) {
    Reset-Reference
    foreach ($s in $Case.steps) {
        $before = Get-Reference
        if ($s -eq '{REOPEN}') { Reset-Reference } else {
            Send-Keys $s $Case.delay $script:ref
            # An input method can take a moment. Too early a look would take an empty box for the right answer.
            $null = Wait-For { $x = Get-Reference; $x.Text -cne $before.Text -or $x.Composing -cne $before.Composing } 1500
        }
        $now = Get-Reference; $same = 0
        for ($i = 0; $i -lt 60 -and $same -lt 4; $i++) {
            $last = $now; Start-Sleep -Milliseconds 50; $now = Get-Reference
            if ($last.Text -ceq $now.Text -and $last.Composing -ceq $now.Composing) { $same++ } else { $same = 0 }
        }
        $may = @($now.Text)
        if ($now.Composing -and $now.Text.Contains($now.Composing)) {
            $at = $now.Text.IndexOf($now.Composing)
            while ($at -ge 0) { $may += $now.Text.Remove($at, $now.Composing.Length); $at = $now.Text.IndexOf($now.Composing, $at + 1) }
            $may = @($may | Select-Object -Unique)
        }
        [pscustomobject]@{ May = $may; Text = $now.Text; Composing = $now.Composing }
    }
}
function Invoke-Smooth($Case, $Expected) {
    Open-Field $Case.field
    for ($i = 0; $i -lt $Case.steps.Count; $i++) {
        $s = $Case.steps[$i]
        if ($s -in '{ENTER}', '{ESC}' -and $i -gt 0 -and -not $Expected[$i - 1].Composing) {
            # Nothing is being composed any more, so this key would submit the field or close the panel.
            [pscustomobject]@{ Got = Get-SmoothText; Ok = $true; Front = $true }
            continue
        }
        if ($s -eq '{REOPEN}') { Close-Panel; Open-Field $Case.field } else { Send-Keys $s $Case.delay $script:smooth }
        Start-Sleep -Milliseconds 90
        $may = @($Expected[$i].May)
        $null = Wait-For { $may -ccontains (Get-SmoothText) } 1500
        if ($Case.shot -contains $i) { Save-Picture "$($Case.id)-step$($i + 1)" }
        # Look twice, so that something that comes late is not missed.
        if (@($may) -ccontains '') { Start-Sleep -Milliseconds 150 }
        # Stop at the first difference: later keys would do something else than intended.
        $got = Get-SmoothText
        # Smooth takes a selection away as soon as something is composed over it, a text box only at the end. Compare what is left then.
        $ok = $may -ccontains $got -or $Case.loose -contains $i
        [pscustomobject]@{ Got = $got; Ok = $ok; Front = ([Zt]::ForegroundPid() -eq $script:smooth.Id) }
        if (-not $ok) { Save-Picture "$($Case.id)-FAILED"; return }
    }
}

$results = New-Object System.Collections.ArrayList
$stopped = ''
$homeDir = Join-Path ([IO.Path]::GetTempPath()) ('smooth-zhuyin-' + [guid]::NewGuid().ToString('N'))
$oldHome = $env:SMOOTH_HOME; $oldTest = $env:SMOOTH_TEST
$crash = $false
try {
    if (-not $SmoothExe) {
        $SmoothExe = Join-Path $here 'smooth.exe'
        if (-not (Test-Path $SmoothExe)) {
            Write-Host "Downloading Smooth $VERSION"
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -UseBasicParsing "https://github.com/fursonek/smooth/releases/download/$VERSION/smooth.exe" -OutFile $SmoothExe
        }
        if ((Get-FileHash $SmoothExe -Algorithm SHA256).Hash -ne $SHA256) { throw [Stop]::new("$SmoothExe is not the published $VERSION.") }
    }
    New-Item -ItemType Directory $homeDir | Out-Null
    $toml = @"
[general]
language = "en"
welcomed = true
updates = false
[home]
media = false
stash = false
notifications = false
[search]
files = false
recent = false
[alerts]
do_not_disturb = true
in_pill = false
codes = false
shots = false
"@
    [IO.File]::WriteAllText((Join-Path $homeDir 'config.toml'), $toml)
    $env:SMOOTH_HOME = $homeDir; Remove-Item Env:SMOOTH_TEST -ErrorAction SilentlyContinue
    $script:smooth = Start-Process $SmoothExe -ArgumentList '--try' -PassThru
    if (-not (Wait-For { Find-Element 'Start' ([System.Windows.Automation.ControlType]::Button) } 15000)) { throw [Stop]::new('Smooth did not show its bar.') }

    $script:ref = Start-Process powershell.exe -PassThru -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-Sta', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $MyInvocation.MyCommand.Path + '"'), '-Reference'
    $script:refWindow = Wait-For { [Zt]::Windows([uint32]$script:ref.Id, '') | Where-Object { [Zt]::Title($_).StartsWith("ZT$([char]0x1f)") } | Select-Object -First 1 } 15000
    if (-not $script:refWindow) { throw [Stop]::new('The reference window did not open.') }

    # Is this the input method and the keyboard layout the cases are written for?
    # The first use of an input method after signing in is slow, so ask a few times.
    for ($i = 0; $i -lt 5; $i++) {
        $check = @(Invoke-Reference ([pscustomobject]@{ steps = @($LANG.Try, '{ENTER}'); delay = 20 }))
        if ($check[1].Text -eq $LANG.Gives) { break }
        Start-Sleep -Seconds 2
    }
    if ($check[1].Text -ne $LANG.Gives) { throw [Stop]::new("Typing $($LANG.Try) gave '$($check[1].Text)' instead of '$($LANG.Gives)'. The test needs $($LANG.Method).") }

    $enterSafe = $false
    $n = 0
    $start = Get-Date
    # Small batches: the reference first, then Smooth, so that the front window changes less often.
    for ($at = 0; $at -lt $cases.Count; $at += 20) {
        $batch = @($cases[$at..([Math]::Min($at + 19, $cases.Count - 1))])
        $want = @{}
        foreach ($c in $batch) { $want[$c.id] = @(Invoke-Reference $c) }
        foreach ($c in $batch) {
            $n++
            # In the search, an Enter that is not kept by the input method would open a result.
            if ($c.field -eq 'search' -and -not $enterSafe -and ($c.steps -join '') -match 'ENTER') {
                $null = $results.Add([pscustomobject]@{ id = $c.id; group = $c.group; note = $c.note; status = 'skipped'; want = ''; got = ''; step = 0; keys = '' })
                continue
            }
            $first = ''
            $most = if ($c.id -match 'candidate|convert|clause') { 8 } else { 4 }
            for ($try = 1; $try -le $most; $try++) {
                $got = @(Invoke-Smooth $c $want[$c.id])
                $bad = @($got | Where-Object { -not $_.Ok -or -not $_.Front })
                # What is still being composed must not reach the next case.
                if ($bad.Count -or $want[$c.id][-1].Composing) { Close-Panel }
                if ($bad.Count) { $first += "step $($got.Count): '$($got[-1].Got)', not '$($want[$c.id][$got.Count - 1].May -join "' or '")'; " }
                if (-not $bad.Count -or $try -eq $most) { break }
                # Input methods learn while typing: a candidate picked in the text box is the first one in Smooth afterwards.
                # So ask the text box again, once or twice in turn, and take every answer it gave as right.
                for ($k = 0; $k -lt 1 + $try % 2; $k++) {
                    $again = @(Invoke-Reference $c)
                    for ($j = 0; $j -lt $again.Count; $j++) { $again[$j].May = @(@($again[$j].May) + @($want[$c.id][$j].May) | Select-Object -Unique) }
                    $want[$c.id] = $again
                }
            }
            $status = if ($bad.Count) { 'FAILED' } elseif ($try -gt 1) { 'passed after a retry' } else { 'passed' }
            $k = $got.Count
            $null = $results.Add([pscustomobject]@{ id = $c.id; group = $c.group; note = $c.note; status = $status; want = ($want[$c.id][$k - 1].May -join ' or '); got = $got[-1].Got; step = $k; keys = ($c.steps -join ' | '); tries = $try; meant = $c.text; differed = $first })
            if ($c.id -eq 'commit-enter') { $enterSafe = $status -ne 'FAILED' }
            Write-Host ("{0,4}/{1}  {2,-26} {3}" -f $n, $cases.Count, $c.id, $status)
        }
    }
    Write-Host ("Took {0:n1} minutes" -f ((Get-Date) - $start).TotalMinutes)
} catch {
    $stopped = $_.Exception.Message
    if ($_.Exception -isnot [Stop]) { $stopped += "`n" + $_.ScriptStackTrace }
    Write-Host "STOPPED: $stopped"
} finally {
    if ($script:ref -and -not $script:ref.HasExited) { $script:ref.Kill() }
    if ($script:smooth) {
        if (Test-Path (Join-Path $homeDir 'crash.txt')) { $crash = $true; Copy-Item (Join-Path $homeDir 'crash.txt') $Out }
        if (-not $script:smooth.HasExited) {
            Start-Process $SmoothExe -ArgumentList '--quit' -Wait
            if (-not $script:smooth.WaitForExit(5000)) { $script:smooth.Kill() }
        }
    }
    $env:SMOOTH_HOME = $oldHome; if ($oldTest) { $env:SMOOTH_TEST = $oldTest }
    if (Test-Path $homeDir) { Remove-Item -Recurse -Force $homeDir -ErrorAction SilentlyContinue }

    $results | ConvertTo-Json -Depth 4 | Out-File -Encoding utf8 (Join-Path $Out 'results.json')
    $r = @("# $($LANG.Name) in Smooth", '', "Windows $([Environment]::OSVersion.Version), Smooth: $SmoothExe", '')
    if ($stopped) { $r += "**Stopped early:** $stopped", '' }
    if ($crash) { $r += '**Smooth crashed**, see crash.txt', '' }
    $r += "$($results.Count) of $($cases.Count) cases ran.", '', '| Group | Passed | After a retry | Failed | Skipped |', '|---|---|---|---|---|'
    foreach ($g in ($results | Group-Object group)) {
        $c = @{}; $g.Group | Group-Object status | ForEach-Object { $c[$_.Name] = $_.Count }
        $r += "| $($g.Name) | $([int]$c['passed']) | $([int]$c['passed after a retry']) | $([int]$c['FAILED']) | $([int]$c['skipped']) |"
    }
    $f = @($results | Where-Object { $_.status -eq 'FAILED' })
    if ($f.Count) {
        $r += '', '## Failures', '', '| Case | What it checks | Step | Text box | Smooth | Keys |', '|---|---|---|---|---|---|'
        foreach ($x in $f) { $r += "| $($x.id) | $($x.note) | $($x.step) | $($x.want) | $($x.got) | ``$($x.keys -replace '\|', '&#124;')`` |" }
    }
    $r | Out-File -Encoding utf8 (Join-Path $Out 'report.md')
    Write-Host "Report: $(Join-Path $Out 'report.md')"
}
