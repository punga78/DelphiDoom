<#
  Issue #240: censimento di cio' che lega i sorgenti a Windows (Linux64 e Android). Sola lettura.

  Legge i .pas, .inc e .dpr tracciati da git (esclusi Tests, Tools, Reference, .claude) e per ogni file
  conta, sul testo senza commenti e stringhe:
   - uses verso unit di Windows (Winapi.*, Windows, Messages, MMSystem, ShellAPI, WinSock...), della VCL
     (Vcl.*, Forms, Controls, Graphics...), di System.Win.* / ComObj / ActiveX / Registry, di FMX;
     una unit usata conta come esterna solo se nessun file del repository ha quel nome;
   - chiamate e tipi delle API (GDI, WGL, DirectX, waveOut/midiOut, joystick, finestra e messaggi,
     MessageBox, timer, thread e sincronizzazione, Winsock, file e cartelle, DLL, handle);
   - asm (dentro {$IFDEF CPUX86}/CPU386, dentro CPUX64, senza guardia), {$L}/{$LINK};
   - tipi la cui dimensione cambia sulle piattaforme POSIX a 64 bit: LongInt/LongWord (8 byte su Linux64
     e Android64), Extended (16 byte su Linux64, 8 su ARM64; solo come tipo: ': Extended', 'of Extended',
     'Extended(', PExtended, non un campo che si chiama Extended), e i record packed che li contengono;
   - Set8087CW/Get8087CW (solo x86/x64), PChar, tipi a 8 bit, ShortString, letterali con '\'.
  "Unit legata a Windows" = almeno un uses esterno Winapi/Vcl/SystemWin non guardato da {$IFDEF MSWINDOWS}
  (e non in un ramo morto per Delphi 11: condizioni su VER130, DELPHI5, DELPHI3UP, FPC, KYLIX, CLX),
  oppure asm o {$L} fuori da una guardia CPUX86. Le chiamate e i tipi delle API (API_*) si contano solo nelle
  unit con un uses di Windows: altrove un nome uguale e' un metodo del gioco (ShowCursor, CreateThread...).

  Programmi: dal .dpr si prendono le unit con 'in', poi la chiusura transitiva degli uses risolti con le
  cartelle di DCC_UnitSearchPath del .dproj (prima voce, gruppo Base), valutando {$IFDEF}/{$IFNDEF}/
  {$ELSE} e i {$IF DEFINED(..)} semplici con i define del .dproj, quelli di Doom32.inc e quelli di Win32
  (MSWINDOWS, WIN32, CPUX86, CPU386, CONDITIONALEXPRESSIONS); un {$IF} che non si sa valutare prende
  tutti e due i rami. Le aree vengono da docs\Strati.psd1 (prefisso di cartella piu' lungo).
  "Portabile in modo transitivo" = la unit non e' legata a Windows e nessuna unit raggiungibile dai suoi
  uses (tutti i rami, risolti per nome con preferenza alla stessa cartella) lo e'.

  Uso (dalla radice):
    powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\240\Censisci-Piattaforma.ps1
                 [-Csv <file>] [-Programmi] [-Aree] [-Elenco <programma>] [-Ignora <file>,<file>] [-Nodi]
                 [-Piattaforma Win32|Linux64|Android64]
  Senza opzioni stampa totali, aree e programmi. -Elenco stampa le unit legate a Windows di un programma.
  -Ignora (percorsi relativi, es. IdTech1\Common\d_delphi.pas) tratta quei file come gia' portati: serve a
  misurare quante unit diventano portabili in modo transitivo dopo una fetta. -Nodi stampa, per ogni unit
  legata, quante unit la raggiungono: le prime sono quelle da portare per prime. -Piattaforma sceglie i
  define con cui si valuta la chiusura dei programmi (Linux64: LINUX, LINUX64, POSIX, POSIX64, CPUX64,
  CPU64BITS; Android64: ANDROID, ANDROID64, POSIX, POSIX64, CPUARM64, CPU64BITS): i rami {$IFDEF} che
  un compilatore di destinazione vedrebbe, senza compilare.
#>
# niente parametri posizionali: un elenco passato a -Ignora con -File non deve finire in -Csv
[CmdletBinding(PositionalBinding = $false)]
param(
  [string]$Csv,
  [switch]$Programmi,
  [switch]$Aree,
  [string]$Elenco,
  [string[]]$Ignora = @(),
  [switch]$Nodi,
  [ValidateSet('Win32', 'Linux64', 'Android64')]
  [string]$Piattaforma = 'Win32'
)
$ErrorActionPreference = 'Stop'
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$tutto = -not ($Programmi -or $Aree -or $Elenco -or $Nodi)
if ($Csv -and [IO.Path]::GetExtension($Csv) -ne '.csv') { throw "Censisci-Piattaforma: -Csv vuole un file .csv, non '$Csv'" }
# con -File gli elenchi arrivano come una sola stringa: si accettano virgole, punti e virgola e spazi
$Ignora = @($Ignora | ForEach-Object { $_ -split '[,;\s]+' } | Where-Object { $_ })

$sorgenteMotore = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;

namespace Censimento240
{
  public class UseRef
  {
    public string Name;
    public string InPath;
    public List<string> Conditions = new List<string>();
    public bool WindowsGuarded;
  }

  public class AsmRef
  {
    public string Guard;
  }

  public class FileScan
  {
    public string Path;
    public string UnitName;
    public int Lines;
    public List<UseRef> Uses = new List<UseRef>();
    public Dictionary<string, int> Counts = new Dictionary<string, int>();
    public bool IncludesDoomInc;

    public void Add(string AKey, int AValue)
    {
      int LValue;
      Counts.TryGetValue(AKey, out LValue);
      Counts[AKey] = LValue + AValue;
    }

    public int Get(string AKey)
    {
      int LValue;
      return Counts.TryGetValue(AKey, out LValue) ? LValue : 0;
    }
  }

  public static class Scanner
  {
    static readonly RegexOptions Opt = RegexOptions.IgnoreCase | RegexOptions.Compiled;

    static readonly string[][] ApiPatterns = new string[][]
    {
      new string[] { "API_Gdi", @"\b(CreateDIBSection|StretchDIBits|SetDIBitsToDevice|BitBlt|StretchBlt|GetDC|ReleaseDC|CreateCompatibleDC|CreateCompatibleBitmap|SelectObject|DeleteObject|DeleteDC|CreateFont[AW]?|TextOut[AW]?|GetDeviceCaps)\b" },
      new string[] { "API_Wgl", @"\b(wgl[A-Z]\w*|SwapBuffers|ChoosePixelFormat|SetPixelFormat|DescribePixelFormat)\b" },
      new string[] { "API_DirectX", @"\b(DirectDraw\w*|DirectSound\w*|DirectInput\w*|IDirect[A-Z]\w*)\b" },
      new string[] { "API_WaveMidi", @"\b(waveOut\w+|waveIn\w+|midiOut\w+|midiStream\w+|midiIn\w+|mciSendString\w*|PlaySound[AW]?|sndPlaySound\w*)\b" },
      new string[] { "API_Joystick", @"\bjoy(GetPos\w*|GetDevCaps\w*|GetNumDevs|SetCapture|ReleaseCapture)\b" },
      new string[] { "API_Window", @"\b(CreateWindow(Ex)?[AW]?|RegisterClass(Ex)?[AW]?|PeekMessage[AW]?|GetMessage[AW]?|DispatchMessage[AW]?|TranslateMessage|DefWindowProc[AW]?|PostMessage[AW]?|SendMessage[AW]?|ShowWindow|SetWindowPos|GetWindowRect|GetClientRect|ClientToScreen|ScreenToClient|SetCursorPos|GetCursorPos|ShowCursor|ClipCursor|SetCapture|GetAsyncKeyState|GetKeyState|GetKeyboardState|MapVirtualKey(Ex)?[AW]?|ToAscii(Ex)?|ToUnicode(Ex)?|ChangeDisplaySettings(Ex)?[AW]?|EnumDisplaySettings[AW]?|GetSystemMetrics|SetForegroundWindow|GetForegroundWindow|SetWindowLong(Ptr)?[AW]?|GetWindowLong(Ptr)?[AW]?|WM_[A-Z]+\w*|VK_[A-Z0-9_]+)\b" },
      new string[] { "API_MessageBox", @"\bMessageBox(Ex)?[AW]?\b" },
      new string[] { "API_Timer", @"\b(timeGetTime|timeBeginPeriod|timeEndPeriod|QueryPerformanceCounter|QueryPerformanceFrequency|GetTickCount(64)?)\b" },
      new string[] { "API_Thread", @"\b(CreateThread|WaitForSingleObject|WaitForMultipleObjects|CreateEvent[AW]?|SetEvent|ResetEvent|InitializeCriticalSection|DeleteCriticalSection|EnterCriticalSection|LeaveCriticalSection|Interlocked(Increment|Decrement|Exchange|CompareExchange|ExchangeAdd)\w*|SetThreadPriority|SuspendThread|ResumeThread|TerminateThread|SetPriorityClass|GetCurrentThread|GetCurrentProcess)\b" },
      new string[] { "API_Socket", @"\b(WSAStartup|WSACleanup|WSAGetLastError|closesocket|ioctlsocket|gethostbyname|inet_addr|TWSAData)\b" },
      new string[] { "API_File", @"\b(CreateFile[AW]?|FindFirstFile[AW]?|GetModuleFileName[AW]?|GetFileAttributes(Ex)?[AW]?|SHGetFolderPath[AW]?|SHGetSpecialFolderPath[AW]?|GetTempPath[AW]?|DeleteFile[AW]|CopyFile[AW]?|GetCurrentDirectory[AW]?|SetCurrentDirectory[AW]?|GetDiskFreeSpace(Ex)?[AW]?|GetDriveType[AW]?|ShellExecute(Ex)?[AW]?|WinExec|CreateProcess[AW]?|GetFileVersionInfo\w*)\b" },
      new string[] { "API_Dll", @"\b(LoadLibrary(Ex)?[AW]?|GetProcAddress|FreeLibrary|SafeLoadLibrary)\b" },
      new string[] { "API_Handle", @"\b(HWND|HDC|HINST|HINSTANCE|HMODULE|HGLRC|HBITMAP|HICON|HCURSOR|HMENU|HKEY|HMIDIOUT|HWAVEOUT|TRTLCriticalSection|TMsg|TWndClass(Ex)?[AW]?|LRESULT|WPARAM|LPARAM|TBitmapInfo\w*|TPixelFormatDescriptor|TWaveFormatEx|TWaveHdr|TMidiHdr|TJoyInfo\w*|TJoyCaps\w*)\b" },
      new string[] { "API_Com", @"\b(RegOpenKey(Ex)?[AW]?|RegQueryValue(Ex)?[AW]?|RegSetValue(Ex)?[AW]?|CoInitialize(Ex)?|CoCreateInstance|CreateOleObject)\b" }
    };

    static readonly string[][] TypePatterns = new string[][]
    {
      new string[] { "T_LongInt", @"\b(longint|longword|PLongInt|PLongWord)\b" },
      new string[] { "T_Extended", @"(:\s*extended\b|\bof\s+extended\b|\bextended\s*\(|\bPExtended\b)" },
      new string[] { "T_Fpu", @"\b(Set8087CW|Get8087CW|Default8087CW)\b" },
      new string[] { "T_PChar", @"\bPChar\b" },
      new string[] { "T_Ansi", @"\b(AnsiString|PAnsiChar|AnsiChar|RawByteString)\b" },
      new string[] { "T_ShortString", @"(\bShortString\b|\bstring\s*\[)" },
      new string[] { "T_External", @"\bexternal\b" },
      new string[] { "T_Stdcall", @"\bstdcall\b" },
      new string[] { "T_PackedRecord", @"\bpacked\s+record\b" }
    };

    static Regex[] ApiRegex;
    static Regex[] TypeRegex;
    static readonly Regex UsesRegex = new Regex(@"\b(uses|contains)\b", Opt);
    static readonly Regex AsmRegex = new Regex(@"\basm\b", Opt);
    static readonly Regex RecordOpen = new Regex(@"\b(record|class|interface|object)\b(?!\s*(of|function|procedure|;))", Opt);
    static readonly Regex EndRegex = new Regex(@"\bend\b", Opt);
    static readonly Regex LongIntRegex = new Regex(@"\b(longint|longword)\b", Opt);
    static readonly Regex ExtendedRegex = new Regex(@"(:\s*extended\b|\bof\s+extended\b)", Opt);
    static readonly Regex UnitRegex = new Regex(@"^\s*(unit|program|library)\s+([A-Za-z_][\w.]*)", Opt);

    static void Init()
    {
      if (ApiRegex != null) return;
      ApiRegex = new Regex[ApiPatterns.Length];
      for (int i = 0; i < ApiPatterns.Length; i++) ApiRegex[i] = new Regex(ApiPatterns[i][1], Opt);
      TypeRegex = new Regex[TypePatterns.Length];
      for (int i = 0; i < TypePatterns.Length; i++) TypeRegex[i] = new Regex(TypePatterns[i][1], Opt);
    }

    public static string[] ApiKeys()
    {
      string[] LKeys = new string[ApiPatterns.Length];
      for (int i = 0; i < ApiPatterns.Length; i++) LKeys[i] = ApiPatterns[i][0];
      return LKeys;
    }

    // Toglie commenti e stringhe da una riga; le direttive {$..} sono restituite a parte.
    static string Clean(string ALine, ref int AComment, List<string> ADirectives, List<string> AStrings)
    {
      StringBuilder LOut = new StringBuilder();
      int i = 0;
      while (i < ALine.Length)
      {
        if (AComment == 1)
        {
          int k = ALine.IndexOf('}', i);
          if (k < 0) return LOut.ToString();
          i = k + 1; AComment = 0; LOut.Append(' '); continue;
        }
        if (AComment == 2)
        {
          int k = ALine.IndexOf("*)", i);
          if (k < 0) return LOut.ToString();
          i = k + 2; AComment = 0; LOut.Append(' '); continue;
        }
        char c = ALine[i];
        if (c == '{')
        {
          int k = ALine.IndexOf('}', i);
          if (i + 1 < ALine.Length && ALine[i + 1] == '$' && k > 0) ADirectives.Add(ALine.Substring(i, k - i + 1));
          if (k < 0) { AComment = 1; return LOut.ToString(); }
          i = k + 1; LOut.Append(' '); continue;
        }
        if (c == '(' && i + 1 < ALine.Length && ALine[i + 1] == '*')
        {
          int k = ALine.IndexOf("*)", i + 2);
          if (k < 0) { AComment = 2; return LOut.ToString(); }
          i = k + 2; LOut.Append(' '); continue;
        }
        if (c == '/' && i + 1 < ALine.Length && ALine[i + 1] == '/') return LOut.ToString();
        if (c == '\'')
        {
          int k = i + 1;
          StringBuilder LText = new StringBuilder();
          while (k < ALine.Length)
          {
            if (ALine[k] == '\'')
            {
              if (k + 1 < ALine.Length && ALine[k + 1] == '\'') { LText.Append('\''); k += 2; continue; }
              break;
            }
            LText.Append(ALine[k]); k++;
          }
          AStrings.Add(LText.ToString());
          LOut.Append("''");
          i = k + 1; continue;
        }
        LOut.Append(c); i++;
      }
      return LOut.ToString();
    }

    public static FileScan Scan(string APath, string ARelative)
    {
      Init();
      FileScan LScan = new FileScan();
      LScan.Path = ARelative;
      string[] LLines = File.ReadAllLines(APath, Encoding.Default);
      LScan.Lines = LLines.Length;
      // pila delle condizioni: testo della condizione, con "!" davanti nel ramo ELSE
      List<string> LConditions = new List<string>();
      int LComment = 0;
      bool LInUses = false;
      StringBuilder LUsesText = new StringBuilder();
      List<string> LUsesConditions = null;
      int LPackedDepth = 0; // >0 dentro un packed record
      int LRecordDepth = 0;
      bool LBackslash = false;
      for (int n = 0; n < LLines.Length; n++)
      {
        List<string> LDirectives = new List<string>();
        List<string> LStrings = new List<string>();
        string LCode = Clean(LLines[n], ref LComment, LDirectives, LStrings);
        foreach (string d in LDirectives)
        {
          string u = d.Substring(2, d.Length - 3).Trim();
          string up = u.ToUpperInvariant();
          if (up.StartsWith("IFDEF ")) LConditions.Add("DEF " + u.Substring(6).Trim());
          else if (up.StartsWith("IFNDEF ")) LConditions.Add("NDEF " + u.Substring(7).Trim());
          else if (up.StartsWith("IFOPT ")) LConditions.Add("OPT " + u.Substring(6).Trim());
          else if (up.StartsWith("IF ")) LConditions.Add("IF " + u.Substring(3).Trim());
          else if (up == "ELSE" || up.StartsWith("ELSE ") || up.StartsWith("ELSEIF"))
          {
            if (LConditions.Count > 0)
            {
              string last = LConditions[LConditions.Count - 1];
              LConditions[LConditions.Count - 1] = last.StartsWith("!") ? last : "!" + last;
            }
          }
          else if (up.StartsWith("ENDIF") || up.StartsWith("IFEND"))
          {
            if (LConditions.Count > 0) LConditions.RemoveAt(LConditions.Count - 1);
          }
          else if (up.StartsWith("I ") || up.StartsWith("INCLUDE "))
          {
            if (up.Contains("DOOM32.INC")) LScan.IncludesDoomInc = true;
          }
          else if (up.StartsWith("L ") || up.StartsWith("LINK "))
          {
            LScan.Add("LinkObj", 1);
          }
          if (up.StartsWith("IF"))
          {
            string cond = up;
            if (Regex.IsMatch(cond, @"\b(CPUX86|CPU386)\b")) LScan.Add("Dir_CPUX86", 1);
            if (Regex.IsMatch(cond, @"\bCPUX64\b")) LScan.Add("Dir_CPUX64", 1);
            if (Regex.IsMatch(cond, @"\b(MSWINDOWS|WINDOWS|WIN32|WIN64)\b")) LScan.Add("Dir_Windows", 1);
            if (Regex.IsMatch(cond, @"\b(LINUX|POSIX|ANDROID|UNIX|MACOS)\w*\b")) LScan.Add("Dir_Posix", 1);
          }
        }
        foreach (string s in LStrings) if (s.IndexOf('\\') >= 0) { LBackslash = true; break; }
        if (LBackslash) { LScan.Add("Str_Backslash", 1); LBackslash = false; }
        if (LCode.Trim().Length == 0) continue;
        if (LScan.UnitName == null)
        {
          Match um = UnitRegex.Match(LCode);
          if (um.Success) LScan.UnitName = um.Groups[2].Value;
        }

        // uses
        string LRest = LCode;
        if (!LInUses)
        {
          Match m = UsesRegex.Match(LRest);
          if (m.Success)
          {
            LInUses = true;
            LUsesText.Length = 0;
            LUsesConditions = new List<string>(LConditions);
            LRest = LRest.Substring(m.Index + m.Length);
          }
        }
        if (LInUses)
        {
          // ogni nome tiene le condizioni della riga in cui sta
          int semi = LRest.IndexOf(';');
          string part = semi >= 0 ? LRest.Substring(0, semi) : LRest;
          string inPath = null;
          if (LStrings.Count > 0) inPath = LStrings[0];
          foreach (string token in part.Split(','))
          {
            string t = token.Trim();
            if (t.Length == 0) continue;
            Match nm = Regex.Match(t, @"^([A-Za-z_][\w.]*)(\s+in\s+'')?");
            if (!nm.Success) continue;
            UseRef r = new UseRef();
            r.Name = nm.Groups[1].Value;
            if (nm.Groups[2].Success) r.InPath = inPath;
            r.Conditions.AddRange(LConditions);
            foreach (string c in LConditions)
            {
              string cu = c.ToUpperInvariant();
              if (!cu.StartsWith("!") && Regex.IsMatch(cu, @"^(DEF|IF)\s.*\b(MSWINDOWS|WINDOWS)\b")) r.WindowsGuarded = true;
            }
            LScan.Uses.Add(r);
          }
          if (semi >= 0) { LInUses = false; LRest = LRest.Substring(semi + 1); } else continue;
        }

        // asm
        foreach (Match am in AsmRegex.Matches(LRest))
        {
          // guardia: CPUX86 (solo x86), NonX64 ({$IFNDEF CPUX64}: vale anche su ARM), CPUX64, nessuna
          string guard = "nessuna";
          foreach (string c in LConditions)
          {
            string cu = c.ToUpperInvariant();
            bool negated = cu.StartsWith("!");
            string body = negated ? cu.Substring(1) : cu;
            bool positive = body.StartsWith("NDEF") ? negated : !negated;
            if (Regex.IsMatch(body, @"\b(CPUX86|CPU386)\b") && positive) guard = "CPUX86";
            else if (Regex.IsMatch(body, @"\bCPUX64\b") && !positive && guard != "CPUX86") guard = "NonX64";
            else if (Regex.IsMatch(body, @"\bCPUX64\b") && positive && guard == "nessuna") guard = "CPUX64";
          }
          LScan.Add("Asm_" + guard, 1);
        }

        for (int i = 0; i < ApiRegex.Length; i++)
        {
          int c = ApiRegex[i].Matches(LRest).Count;
          if (c > 0) LScan.Add(ApiPatterns[i][0], c);
        }
        for (int i = 0; i < TypeRegex.Length; i++)
        {
          int c = TypeRegex[i].Matches(LRest).Count;
          if (c > 0) LScan.Add(TypePatterns[i][0], c);
        }

        // tipi di dimensione variabile dentro i packed record
        bool opensPacked = Regex.IsMatch(LRest, @"\bpacked\s+record\b", RegexOptions.IgnoreCase);
        int opens = RecordOpen.Matches(LRest).Count;
        if (opensPacked && LPackedDepth == 0) LPackedDepth = LRecordDepth + 1;
        LRecordDepth += opens;
        if (LPackedDepth > 0)
        {
          int li = LongIntRegex.Matches(LRest).Count;
          int ex = ExtendedRegex.Matches(LRest).Count;
          if (li > 0) LScan.Add("Packed_LongInt", li);
          if (ex > 0) LScan.Add("Packed_Extended", ex);
        }
        if (LRecordDepth > 0)
        {
          int ends = EndRegex.Matches(LRest).Count;
          LRecordDepth = Math.Max(0, LRecordDepth - ends);
          if (LPackedDepth > 0 && LRecordDepth < LPackedDepth) LPackedDepth = 0;
        }
      }
      if (LScan.UnitName == null) LScan.UnitName = Path.GetFileNameWithoutExtension(APath);
      return LScan;
    }

    // Valuta una condizione con un insieme di define; null = non valutabile
    public static bool? Evaluate(string ACondition, HashSet<string> ADefines)
    {
      bool negate = ACondition.StartsWith("!");
      string c = negate ? ACondition.Substring(1) : ACondition;
      bool? r = null;
      if (c.StartsWith("DEF ")) r = ADefines.Contains(c.Substring(4).Trim().ToUpperInvariant());
      else if (c.StartsWith("NDEF ")) r = !ADefines.Contains(c.Substring(5).Trim().ToUpperInvariant());
      else if (c.StartsWith("IF "))
      {
        string e = c.Substring(3).ToUpperInvariant();
        if (Regex.IsMatch(e, @"\b(DECLARED|COMPILERVERSION|RTLVERSION|SIZEOF|HIGH|LOW)\b")) return null;
        e = Regex.Replace(e, @"DEFINED\s*\(\s*(\w+)\s*\)", delegate(Match m) { return ADefines.Contains(m.Groups[1].Value) ? "1" : "0"; });
        e = Regex.Replace(e, @"\s+", " ").Trim();
        r = EvalBool(e);
      }
      if (r == null) return null;
      return negate ? !r.Value : r.Value;
    }

    static bool? EvalBool(string AExpr)
    {
      // solo 0/1, NOT, AND, OR, parentesi
      string e = AExpr;
      if (!Regex.IsMatch(e, @"^[01()\s]*((NOT|AND|OR)[01()\s]*)*$")) return null;
      for (int guard = 0; guard < 50; guard++)
      {
        string prev = e;
        e = Regex.Replace(e, @"NOT\s*1", "0");
        e = Regex.Replace(e, @"NOT\s*0", "1");
        e = Regex.Replace(e, @"\(\s*([01])\s*\)", "$1");
        e = Regex.Replace(e, @"([01])\s*AND\s*([01])", delegate(Match m) { return (m.Groups[1].Value == "1" && m.Groups[2].Value == "1") ? "1" : "0"; });
        if (e == prev)
          e = Regex.Replace(e, @"([01])\s*OR\s*([01])", delegate(Match m) { return (m.Groups[1].Value == "1" || m.Groups[2].Value == "1") ? "1" : "0"; });
        e = e.Trim();
        if (e == "1") return true;
        if (e == "0") return false;
        if (e == prev) return null;
      }
      return null;
    }
  }
}
'@
Add-Type -TypeDefinition $sorgenteMotore -Language CSharp -ReferencedAssemblies 'System.Core.dll'

# --- Unit di Windows riconosciute per nome --------------------------------------------------------
$winapi = @('windows', 'messages', 'mmsystem', 'shellapi', 'winsock', 'winsock2', 'multimon', 'tlhelp32', 'psapi',
  'imagehlp', 'shfolder', 'wininet', 'ddraw', 'directx', 'direct3d', 'dsound', 'dinput', 'mmreg', 'msacm', 'richedit',
  'commdlg', 'uxtheme', 'dwmapi', 'imm', 'winspool', 'opengl', 'shlobj', 'commctrl', 'activex', 'ole2', 'urlmon', 'mshtml',
  'winsvc', 'nb30', 'lzexpand', 'dde', 'ddeml', 'wintrust', 'flatsb', 'regstr', 'cpl', 'mapi')
$vcl = @('forms', 'controls', 'graphics', 'dialogs', 'stdctrls', 'extctrls', 'comctrls', 'menus', 'buttons', 'clipbrd', 'grids',
  'imglist', 'actnlist', 'toolwin', 'checklst', 'filectrl', 'printers', 'jpeg', 'pngimage', 'gifimg', 'xpman', 'appevnts',
  'mask', 'spin', 'tabs', 'outline', 'shellctrls', 'htmlhelpviewer', 'extdlgs', 'valedit', 'colorgrd', 'themes', 'axctrls',
  'olectrls', 'olectnrs', 'oleserver', 'stdactns', 'listactns', 'dbctrls', 'consts', 'graphutil', 'mplayer', 'tabnotbk')
$systemWin = @('comobj', 'registry', 'comserv')

function Get-ExternalCategory([string]$nome) {
  $n = $nome.ToLowerInvariant()
  if ($n.StartsWith('winapi.')) { return 'Winapi' }
  if ($n.StartsWith('vcl.')) { return 'Vcl' }
  if ($n.StartsWith('system.win.')) { return 'SystemWin' }
  if ($n.StartsWith('fmx.')) { return 'Fmx' }
  if ($n.StartsWith('posix.') -or $n.StartsWith('androidapi.')) { return 'Posix' }
  if ($winapi -contains $n) { return 'Winapi' }
  if ($vcl -contains $n) { return 'Vcl' }
  if ($systemWin -contains $n) { return 'SystemWin' }
  return 'Rtl'
}

# --- Aree (docs\Strati.psd1) ------------------------------------------------------------------------
$manifesto = Import-PowerShellDataFile (Join-Path $radice 'docs\Strati.psd1')
$prefissi = @($manifesto.Aree.Keys | Sort-Object { $_.Length } -Descending)
function Get-Area([string]$rel) {
  foreach ($p in $prefissi) { if ($rel.StartsWith($p + '\', [StringComparison]::OrdinalIgnoreCase)) { return $p } }
  $parti = $rel -split '\\'
  if ($parti.Count -gt 2) { return ($parti[0..1] -join '\') }
  return $parti[0]
}
function Get-Strato([string]$area) { if ($manifesto.Aree.ContainsKey($area)) { $manifesto.Aree[$area] } else { '?' } }

# --- Scansione ------------------------------------------------------------------------------------
Push-Location $radice
try {
  $sorgenti = @((git ls-files -- '*.pas' '*.inc' '*.dpr' | Out-String) -split "`r?`n" |
    Where-Object { $_ -and $_ -notmatch '^(Tests|Tools|Reference|\.claude)/' })
} finally { Pop-Location }
$scansioni = @{}
$perNome = @{}
foreach ($f in $sorgenti) {
  $rel = $f -replace '/', '\'
  try { $s = [Censimento240.Scanner]::Scan((Join-Path $radice $rel), $rel) }
  catch { throw "Censisci-Piattaforma: lettura di '$rel' fallita: $($_.Exception.Message)" }
  $scansioni[$rel] = $s
  if ($rel -like '*.pas') {
    $k = [IO.Path]::GetFileNameWithoutExtension($rel).ToLowerInvariant()
    if (-not $perNome.ContainsKey($k)) { $perNome[$k] = New-Object System.Collections.Generic.List[string] }
    $perNome[$k].Add($rel)
  }
}

$apiChiavi = [Censimento240.Scanner]::ApiKeys()

# Rami morti per Delphi 11: le condizioni che nominano una versione del compilatore (VER130, DELPHI5,
# DELPHI3UP, FPC, KYLIX, CLX...) si valutano come Delphi 11; tutte le altre (piattaforma, gioco) restano
# aperte, cioe' l'uso conta (Pascal Script ha uses Windows sotto VER130 e IFNDEF DELPHI3UP).
$definiDelphi11 = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($x in 'DELPHI', 'DELPHI3UP', 'DELPHI4UP', 'DELPHI5UP', 'DELPHI6UP', 'DELPHI7UP', 'DELPHI2005UP', 'DELPHI2006UP',
  'DELPHI2007UP', 'DELPHI2009UP', 'DELPHI2010UP', 'DELPHIXE2UP', 'DELPHIXEUP', 'UNICODE', 'VER350', 'CONDITIONALEXPRESSIONS') {
  [void]$definiDelphi11.Add($x)
}
function Test-UseAliveForDelphi11($u) {
  foreach ($c in $u.Conditions) {
    if ($c -notmatch '\b(VER\d+|DELPHI\w*|FPC|KYLIX|CLX)\b') { continue }
    $v = [Censimento240.Scanner]::Evaluate($c, $definiDelphi11)
    if ($null -ne $v -and -not $v) { return $false }
  }
  return $true
}
function Get-Motivi($s) {
  $motivi = New-Object System.Collections.Generic.List[string]
  foreach ($u in $s.Uses) {
    if ($u.WindowsGuarded) { continue }
    if ($perNome.ContainsKey($u.Name.ToLowerInvariant())) { continue }
    if (-not (Test-UseAliveForDelphi11 $u)) { continue }
    $cat = Get-ExternalCategory $u.Name
    if ($cat -in 'Winapi', 'Vcl', 'SystemWin') { if (-not $motivi.Contains("uses:$cat")) { $motivi.Add("uses:$cat") } }
  }
  # le API di Windows si raggiungono solo con un uses di Windows: senza, un nome uguale e' un metodo del
  # gioco (FHost.ShowCursor, Machine.CreateThread, PlaySound...) e non conta
  $usaWindows = $motivi.Count -gt 0
  if ($s.Get('Asm_nessuna') + $s.Get('Asm_CPUX64') + $s.Get('Asm_NonX64') -gt 0) { $motivi.Add('asm') }
  if ($s.Get('LinkObj') -gt 0) { $motivi.Add('{$L}') }
  if ($usaWindows) { foreach ($k in $apiChiavi) { if ($s.Get($k) -gt 0) { $motivi.Add($k) } } }
  else { foreach ($k in $apiChiavi) { $s.Counts[$k] = 0 } }
  return , $motivi
}

$righe = New-Object System.Collections.Generic.List[object]
foreach ($rel in $scansioni.Keys) {
  $s = $scansioni[$rel]
  $area = Get-Area $rel
  $motivi = Get-Motivi $s
  $esterni = @{}
  foreach ($u in $s.Uses) {
    if ($perNome.ContainsKey($u.Name.ToLowerInvariant())) { continue }
    if (-not (Test-UseAliveForDelphi11 $u)) { continue }
    $cat = Get-ExternalCategory $u.Name
    if ($u.WindowsGuarded) { $cat = 'Guardato' }
    $esterni[$cat] = 1 + [int]$esterni[$cat]
  }
  $o = [ordered]@{
    File = $rel; Area = $area; Strato = (Get-Strato $area); Righe = $s.Lines
    Legata = [int]($motivi.Count -gt 0); Motivi = ($motivi -join ' ')
    UsesWinapi = [int]$esterni['Winapi']; UsesVcl = [int]$esterni['Vcl']; UsesSystemWin = [int]$esterni['SystemWin']
    UsesFmx = [int]$esterni['Fmx']; UsesGuardati = [int]$esterni['Guardato']
  }
  foreach ($k in @('Asm_CPUX86', 'Asm_NonX64', 'Asm_CPUX64', 'Asm_nessuna', 'LinkObj', 'Dir_CPUX86', 'Dir_CPUX64', 'Dir_Windows', 'Dir_Posix') + $apiChiavi +
    @('T_LongInt', 'Packed_LongInt', 'T_Extended', 'Packed_Extended', 'T_PackedRecord', 'T_Fpu', 'T_PChar', 'T_Ansi',
      'T_ShortString', 'T_External', 'T_Stdcall', 'Str_Backslash')) { $o[$k] = $s.Get($k) }
  # asm che un compilatore non x86 vedrebbe (Linux64 definisce CPUX64, Android64 no)
  $o['AsmNonX86'] = $s.Get('Asm_nessuna') + $s.Get('Asm_CPUX64') + $s.Get('Asm_NonX64')
  $righe.Add([pscustomobject]$o)
}
if ($Csv) { $righe | Sort-Object File | Export-Csv -Path $Csv -NoTypeInformation -Delimiter ';' -Encoding UTF8 }

# --- Grafo per nome (tutti i rami) e portabilita' transitiva --------------------------------------
function Resolve-ByName([string]$nome, [string]$daFile) {
  $k = $nome.ToLowerInvariant()
  if (-not $perNome.ContainsKey($k)) { return $null }
  $candidati = $perNome[$k]
  if ($candidati.Count -eq 1) { return $candidati[0] }
  $cartella = Split-Path $daFile -Parent
  foreach ($c in $candidati) { if ((Split-Path $c -Parent) -eq $cartella) { return $c } }
  $area = Get-Area $daFile
  foreach ($c in $candidati) { if ((Get-Area $c) -eq $area) { return $c } }
  return $candidati[0]
}
$utenti = @{}
foreach ($rel in $scansioni.Keys) {
  foreach ($u in $scansioni[$rel].Uses) {
    if ($u.WindowsGuarded) { continue }
    $dest = Resolve-ByName $u.Name $rel
    if ($dest) { if (-not $utenti.ContainsKey($dest)) { $utenti[$dest] = New-Object System.Collections.Generic.List[string] }; $utenti[$dest].Add($rel) }
  }
}
$legataTransitiva = @{}
$coda = New-Object System.Collections.Generic.Queue[string]
foreach ($r in $righe) {
  # -Ignora: "che cosa succede se queste unit diventano portabili" (non cambia la colonna Legata)
  if ($Ignora -contains $r.File) { continue }
  if ($r.Legata) { $legataTransitiva[$r.File] = $true; $coda.Enqueue($r.File) }
}
while ($coda.Count -gt 0) {
  $x = $coda.Dequeue()
  if ($utenti.ContainsKey($x)) { foreach ($y in $utenti[$x]) { if (-not $legataTransitiva.ContainsKey($y)) { $legataTransitiva[$y] = $true; $coda.Enqueue($y) } } }
}

if ($Nodi) {
  # per ogni unit legata in modo diretto: quante unit la raggiungono con i loro uses (tutti i rami)
  'Nodi: unit legate a Windows e numero di unit che le raggiungono (le prime 40):'
  $misure = foreach ($r in ($righe | Where-Object Legata)) {
    $visti = @{ $r.File = $true }
    $q = New-Object System.Collections.Generic.Queue[string]
    $q.Enqueue($r.File)
    while ($q.Count -gt 0) {
      $x = $q.Dequeue()
      if ($utenti.ContainsKey($x)) { foreach ($y in $utenti[$x]) { if (-not $visti.ContainsKey($y)) { $visti[$y] = $true; $q.Enqueue($y) } } }
    }
    [pscustomobject]@{ File = $r.File; Raggiunta = $visti.Count - 1; Motivi = $r.Motivi }
  }
  $misure | Sort-Object Raggiunta -Descending | Select-Object -First 40 | ForEach-Object { '  {0,5}  {1,-80} {2}' -f $_.Raggiunta, $_.File, $_.Motivi }
  ''
}

# --- Chiusura dei programmi ------------------------------------------------------------------------
$programmiDaCensire = @(
  @{ Nome = 'Doom32'; Dpr = 'IdTech1\Doom\Doom32.dpr' }
  @{ Nome = 'Heretic32'; Dpr = 'IdTech1\Heretic\Heretic32.dpr' }
  @{ Nome = 'Hexen32'; Dpr = 'IdTech1\Hexen\Hexen32.dpr' }
  @{ Nome = 'Strife32'; Dpr = 'IdTech1\Strife\Strife32.dpr' }
  @{ Nome = 'Radix32'; Dpr = 'IdTech1\Radix\Radix32.dpr' }
  @{ Nome = 'SpeedHaste32'; Dpr = 'IdTech1\Speed\SpeedHaste32.dpr' }
  @{ Nome = 'Speed32'; Dpr = 'IdTech1\Speed\Speed32.dpr' }
  @{ Nome = 'Keen32'; Dpr = 'Games\Keen\Keen32.dpr' }
  @{ Nome = 'Greed32'; Dpr = 'Games\Greed\Greed32.dpr' }
  @{ Nome = 'Warcraft32'; Dpr = 'Games\War\Warcraft32.dpr' }
  @{ Nome = 'Xcom32'; Dpr = 'Games\OpenXcom\Xcom32.dpr' }
  @{ Nome = 'ddc'; Dpr = 'Framework\Scripting\Ddc\ddc.dpr' }
  @{ Nome = 'ddc_doom'; Dpr = 'IdTech1\Doom\ddc_doom.dpr' }
  @{ Nome = 'Doom3'; Dpr = 'IdTech4\Doom3\Doom3.dpr' }
  @{ Nome = 'Quake3Server'; Dpr = 'IdTech4\Quake3\Quake3Server.dpr' }
  @{ Nome = 'GLDoom32'; Dpr = 'IdTech1\Doom\GLDoom32.dpr' }
)

function Get-ProjectDefines([string]$dproj) {
  $d = New-Object 'System.Collections.Generic.HashSet[string]'
  $comuni = @('CONDITIONALEXPRESSIONS', 'UNICODE', 'VER350', 'RELEASE', 'DELPHI', 'NATIVECODE')
  $perPiattaforma = @{
    Win32 = @('MSWINDOWS', 'WIN32', 'CPUX86', 'CPU386', 'CPU32BITS', 'ASSEMBLER')
    Linux64 = @('LINUX', 'LINUX64', 'POSIX', 'POSIX64', 'CPUX64', 'CPU64BITS')
    Android64 = @('ANDROID', 'ANDROID64', 'POSIX', 'POSIX64', 'CPUARM64', 'CPU64BITS')
  }
  foreach ($x in $comuni + $perPiattaforma[$Piattaforma]) { [void]$d.Add($x) }
  if (Test-Path $dproj) {
    $testo = [IO.File]::ReadAllText($dproj)
    $m = [regex]::Match($testo, '<DCC_Define>([^<]*)</DCC_Define>')
    if ($m.Success) { foreach ($x in ($m.Groups[1].Value -split ';')) { if ($x -and $x -notmatch '\$\(') { [void]$d.Add($x.Trim().ToUpperInvariant()) } } }
  }
  # define derivati di Doom32.inc ({$IFDEF X} {$DEFINE Y} ... {$ENDIF} a un livello)
  $inc = [IO.File]::ReadAllLines((Join-Path $radice 'IdTech1\Common\Doom32.inc'))
  $attivo = New-Object System.Collections.Stack
  foreach ($l in $inc) {
    $t = $l.Trim()
    if ($t -match '^\{\$IFDEF\s+(\w+)\}') { $attivo.Push($d.Contains($Matches[1].ToUpperInvariant())); continue }
    if ($t -match '^\{\$IFNDEF\s+(\w+)\}') { $attivo.Push(-not $d.Contains($Matches[1].ToUpperInvariant())); continue }
    if ($t -match '^\{\$ELSE') { if ($attivo.Count) { $v = $attivo.Pop(); $attivo.Push(-not $v) }; continue }
    if ($t -match '^\{\$ENDIF') { if ($attivo.Count) { [void]$attivo.Pop() }; continue }
    $ok = $true; foreach ($v in $attivo) { if (-not $v) { $ok = $false } }
    if (-not $ok) { continue }
    if ($t -match '^\{\$DEFINE\s+(\w+)\}') { [void]$d.Add($Matches[1].ToUpperInvariant()) }
    if ($t -match '^\{\$UNDEF\s+(\w+)\}') { [void]$d.Remove($Matches[1].ToUpperInvariant()) }
  }
  return , $d
}

function Get-Closure([string]$dprRel) {
  $dprDir = Split-Path (Join-Path $radice $dprRel) -Parent
  $dproj = [IO.Path]::ChangeExtension((Join-Path $radice $dprRel), '.dproj')
  $defines = Get-ProjectDefines $dproj
  $cartelle = New-Object System.Collections.Generic.List[string]
  $cartelle.Add($dprDir)
  if (Test-Path $dproj) {
    $m = [regex]::Match([IO.File]::ReadAllText($dproj), '<DCC_UnitSearchPath>([^<]*)</DCC_UnitSearchPath>')
    if ($m.Success) {
      foreach ($x in ($m.Groups[1].Value -split ';')) {
        if ($x -and $x -notmatch '\$\(') { $p = [IO.Path]::GetFullPath((Join-Path $dprDir $x)); if (-not $cartelle.Contains($p)) { $cartelle.Add($p) } }
      }
    }
  }
  $mappaDpr = @{}
  $visti = @{}
  $coda = New-Object System.Collections.Generic.Queue[string]
  $nonValutate = 0
  $dpr = $scansioni[$dprRel]
  foreach ($u in $dpr.Uses) {
    if ($u.InPath) {
      $p = [IO.Path]::GetFullPath((Join-Path $dprDir $u.InPath)).Substring($radice.Length).TrimStart('\')
      $mappaDpr[$u.Name.ToLowerInvariant()] = $p
    }
  }
  $esterni = @{}
  $risolvi = {
    param($u, $daFile)
    $k = $u.Name.ToLowerInvariant()
    if ($mappaDpr.ContainsKey($k)) { return $mappaDpr[$k] }
    if (-not $perNome.ContainsKey($k)) { return $null }
    foreach ($c in $cartelle) {
      foreach ($cand in $perNome[$k]) { if ((Split-Path (Join-Path $radice $cand) -Parent) -eq $c) { return $cand } }
    }
    $cartellaDa = Split-Path (Join-Path $radice $daFile) -Parent
    foreach ($cand in $perNome[$k]) { if ((Split-Path (Join-Path $radice $cand) -Parent) -eq $cartellaDa) { return $cand } }
    return $null
  }
  $daVisitare = New-Object System.Collections.Generic.Queue[string]
  $daVisitare.Enqueue($dprRel); $visti[$dprRel] = $true
  while ($daVisitare.Count -gt 0) {
    $x = $daVisitare.Dequeue()
    foreach ($u in $scansioni[$x].Uses) {
      $attiva = $true
      foreach ($c in $u.Conditions) {
        $v = [Censimento240.Scanner]::Evaluate($c, $defines)
        if ($null -eq $v) { $nonValutate++ } elseif (-not $v) { $attiva = $false; break }
      }
      if (-not $attiva) { continue }
      $dest = & $risolvi $u $x
      if ($dest) {
        if ($scansioni.ContainsKey($dest) -and -not $visti.ContainsKey($dest)) { $visti[$dest] = $true; $daVisitare.Enqueue($dest) }
      } elseif (-not $perNome.ContainsKey($u.Name.ToLowerInvariant())) {
        $esterni[$u.Name] = Get-ExternalCategory $u.Name
      }
    }
  }
  return [pscustomobject]@{ File = @($visti.Keys | Where-Object { $_ -ne $dprRel }); Esterni = $esterni; NonValutate = $nonValutate; Dpr = $mappaDpr.Count }
}

$indice = @{}
foreach ($r in $righe) { $indice[$r.File] = $r }

# --- Stampa --------------------------------------------------------------------------------------
$pas = @($righe | Where-Object { $_.File -like '*.pas' })
if ($tutto) {
  'Totali (.pas tracciati, esclusi Tests, Tools, Reference): {0} unit, {1} legate a Windows in modo diretto, {2} in modo transitivo' -f `
    $pas.Count, @($pas | Where-Object Legata).Count, @($pas | Where-Object { $legataTransitiva.ContainsKey($_.File) }).Count
  $tot = @{}
  foreach ($c in @('UsesWinapi', 'UsesVcl', 'UsesSystemWin', 'UsesFmx', 'UsesGuardati', 'Asm_CPUX86', 'Asm_NonX64', 'Asm_CPUX64', 'Asm_nessuna', 'LinkObj', 'Dir_CPUX86', 'Dir_CPUX64', 'Dir_Windows', 'Dir_Posix') + $apiChiavi +
    @('T_LongInt', 'Packed_LongInt', 'T_Extended', 'Packed_Extended', 'T_PackedRecord', 'T_Fpu', 'T_PChar', 'T_Ansi', 'T_ShortString', 'T_External', 'T_Stdcall', 'Str_Backslash')) {
    $file = @($righe | Where-Object { $_.$c -gt 0 })
    '  {0,-16} occorrenze={1,6}  file={2,5}' -f $c, (($righe | Measure-Object $c -Sum).Sum), $file.Count
  }
  ''
}
if ($tutto -or $Aree) {
  'Per area (unit .pas; legate = dirette; trans = legate in modo transitivo; port = portabili in modo transitivo):'
  $pas | Group-Object Area | Sort-Object { (Get-Strato $_.Name) }, Name | ForEach-Object {
    $g = $_.Group
    $leg = @($g | Where-Object Legata)
    $trans = @($g | Where-Object { $legataTransitiva.ContainsKey($_.File) })
    $motivi = ($leg | ForEach-Object { $_.Motivi -split ' ' } | Group-Object | Sort-Object Count -Descending | Select-Object -First 4 | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join ' '
    '  {0,-9} {1,-34} unit={2,4} legate={3,3} trans={4,4} port={5,4}  asm86={6,3} asmX={7,3} longint={8,5} packedLong={9,3} ext={10,3}  {11}' -f `
      (Get-Strato $_.Name), $_.Name, $g.Count, $leg.Count, $trans.Count, ($g.Count - $trans.Count),
      (($g | Measure-Object Asm_CPUX86 -Sum).Sum), (($g | Measure-Object AsmNonX86 -Sum).Sum),
      (($g | Measure-Object T_LongInt -Sum).Sum), (($g | Measure-Object Packed_LongInt -Sum).Sum), (($g | Measure-Object T_Extended -Sum).Sum), $motivi
  }
  ''
}
if ($tutto -or $Programmi -or $Elenco) {
  if (-not $Elenco) { "Per programma (chiusura con i define di $Piattaforma e del .dproj):" }
  foreach ($p in $programmiDaCensire) {
    if ($Elenco -and $p.Nome -ne $Elenco) { continue }
    if (-not $scansioni.ContainsKey($p.Dpr)) { "  $($p.Nome): $($p.Dpr) non trovato"; continue }
    $c = Get-Closure $p.Dpr
    $unit = @($c.File | ForEach-Object { $indice[$_] } | Where-Object { $_ })
    $leg = @($unit | Where-Object Legata)
    if ($Elenco) {
      "Unit legate a Windows in $($p.Nome) ($($leg.Count) su $($unit.Count)):"
      $leg | Sort-Object File | ForEach-Object { '  {0,-90} {1}' -f $_.File, $_.Motivi }
      'Unit esterne di Windows: ' + ((($c.Esterni.GetEnumerator() | Where-Object { $_.Value -in 'Winapi', 'Vcl', 'SystemWin' } | ForEach-Object { $_.Key }) | Sort-Object) -join ', ')
      continue
    }
    $cat = @{}
    foreach ($e in $c.Esterni.GetEnumerator()) { $cat[$e.Value] = 1 + [int]$cat[$e.Value] }
    $motivi = ($leg | ForEach-Object { $_.Motivi -split ' ' } | Group-Object | Sort-Object Count -Descending | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join ' '
    $areeLegate = ($leg | Group-Object Area | Sort-Object Count -Descending | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join ' '
    '  {0,-13} unit={1,5} (dpr in={2,5}) legate={3,4}  esterne Winapi={4} Vcl={5} SystemWin={6}  asm86={7} asmX={8}  {{$IF}} non valutati={9}' -f `
      $p.Nome, $unit.Count, $c.Dpr, $leg.Count, [int]$cat['Winapi'], [int]$cat['Vcl'], [int]$cat['SystemWin'],
      (($unit | Measure-Object Asm_CPUX86 -Sum).Sum), (($unit | Measure-Object AsmNonX86 -Sum).Sum), $c.NonValutate
    '      motivi: ' + $motivi
    '      aree:   ' + $areeLegate
  }
}
