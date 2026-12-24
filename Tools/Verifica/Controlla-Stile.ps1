<#
  Issue #260: audit dello stile del codice (regole S02..S18, in sola lettura).

  Modi (docs\STILE.md li spiega per esteso):
    -Completo              scansiona tutto il repository, scrive docs\STILE_STATO.md e logs\stile.csv
    -Diff <base>[..<head>] controlla solo le unit e le routine toccate da un intervallo di commit
                           (predefinito HEAD~1..HEAD se non si indica nessun modo)
    -Indice                come -Diff, sull'indice di git (git diff --cached): e' il cancello prima del commit
    -Lavoro                come -Diff, su indice e albero di lavoro rispetto a HEAD (piu' i file non tracciati)
    -Prova                 esegue i casi di Tests\Data\Stile e confronta con i loro Atteso.psd1

  Opzioni: -Regole S11,S12 (solo queste), -Escludi S17 (tutte tranne queste), -SogliaEnorme <righe>
  (predefinita 3000), -Radice <cartella> (radice diversa da quella del repository, per le prove),
  -Dettaglio (con -Completo stampa ogni violazione), -Campione <N> (con -Completo stampa N violazioni
  per regola con la riga di codice, per rivedere i falsi positivi), -Rapporto / -Csv (percorsi di uscita).

  Uscita: 0 se non ci sono violazioni (le regole informative, S17, non contano a meno che si chiedano
  con -Regole), 1 se ce ne sono, 2 per errori d'uso. Non modifica mai i sorgenti.
#>
[CmdletBinding()]
param(
  [switch]$Completo,
  [string]$Diff,
  [switch]$Indice,
  [switch]$Lavoro,
  [switch]$Prova,
  [string]$Caso = '',
  [string[]]$Regole,
  [string[]]$Escludi,
  [string]$Radice = '',
  [int]$SogliaEnorme = 3000,
  [string]$Rapporto = '',
  [string]$Csv = '',
  [switch]$Dettaglio,
  [int]$Campione = 0,
  [int]$Parallelismo = 0
)

$ErrorActionPreference = 'Stop'
$script:RadiceRepository = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$script:RadiceFornita = ($Radice -ne '')
if ($Radice -eq '') { $Radice = $script:RadiceRepository } else { $Radice = (Resolve-Path $Radice).Path }

# --- Regole ------------------------------------------------------------------------------------

function New-Regola([string]$Id, [string]$Gravita, [bool]$Informativa, [string]$Testo) {
  [pscustomobject]@{ Id = $Id; Gravita = $Gravita; Informativa = $Informativa; Testo = $Testo }
}

$script:TabellaRegole = @(
  (New-Regola 'S02' 'media' $false 'intestazione di licenza {****...} nelle prime righe'),
  (New-Regola 'S03' 'media' $false '{$I <file>} subito dopo la riga unit'),
  (New-Regola 'S04' 'bassa' $false 'direttive {$IFDEF/IFNDEF/ELSE/ENDIF/IF} a colonna 0'),
  (New-Regola 'S05' 'alta' $false 'una sola classe, record o interfaccia principale per unit'),
  (New-Regola 'S06' 'media' $false 'nomi dei tipi T/I/E + PascalCase (eccezioni E...)'),
  (New-Regola 'S07' 'media' $false 'campi privati e protetti con prefisso F'),
  (New-Regola 'S08' 'media' $false 'parametri con prefisso A'),
  (New-Regola 'S09' 'media' $false 'variabili locali con prefisso L'),
  (New-Regola 'S10' 'media' $false 'string e record per valore con const, var o out'),
  (New-Regola 'S11' 'alta' $false '"except end" vuoto'),
  (New-Regola 'S12' 'media' $false 'begin su riga propria'),
  (New-Regola 'S13' 'bassa' $false 'membri pubblici con /// <summary>'),
  (New-Regola 'S14' 'media' $false 'Assigned() al posto di = nil e <> nil'),
  (New-Regola 'S15' 'bassa' $false 'nessun TAB nei sorgenti'),
  (New-Regola 'S16' 'alta' $false 'niente asm ne {$L} nel codice'),
  (New-Regola 'S17' 'bassa' $true 'righe fino a 120 colonne (informativa)'),
  (New-Regola 'S18' 'media' $false 'messaggi delle eccezioni in costanti S..., non stringhe letterali')
)
$script:IdRegole = @($script:TabellaRegole | ForEach-Object { $_.Id })

function ConvertTo-ListaRegole($Valore) {
  $lista = @()
  foreach ($v in @($Valore)) {
    if ($null -eq $v) { continue }
    foreach ($p in ([string]$v -split '[,;\s]+')) {
      if ($p -ne '') { $lista += $p.ToUpperInvariant() }
    }
  }
  return $lista
}

# --- Motore (C#, compilato una volta: lessico, strutture, regole) ------------------------------

if (-not ('Stile.Engine' -as [type])) {
  $sorgenteMotore = @'
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;

namespace Stile
{
  public sealed class Violation
  {
    public string Rule;
    public int Line;
    public string Message;
    public bool Procedural;
  }

  public sealed class RoutineRange
  {
    public int First;
    public int Last;
  }

  public sealed class Result
  {
    public string Name;
    public int Lines;
    public bool Failed;
    public string Error;
    public List<Violation> Violations = new List<Violation>();
    public List<RoutineRange> Routines = new List<RoutineRange>();
  }

  struct Tok
  {
    public int Pos;
    public int Len;
    public int Line;
    public byte Kind; // 1 word, 2 symbol, 3 number, 4 string
    public byte Flags; // 1 after '.', 2 after '@' or '&'
    public short Id;
  }

  struct Dir
  {
    public int Pos;
    public int Line;
    public int Col;
    public string Name;
    public string Text;
  }

  static class Kw
  {
    public const short None = 0, Begin = 1, End = 2, Case = 3, Try = 4, Asm = 5, Record = 6, Class = 7,
      Object = 8, Interface = 9, DispInterface = 10, Packed = 11, Procedure = 12, Function = 13,
      Constructor = 14, Destructor = 15, Operator = 16, Property = 17, Var = 18, Const = 19, Type = 20,
      Label = 21, ThreadVar = 22, ResourceString = 23, Implementation = 24, Initialization = 25,
      Finalization = 26, Unit = 27, Program = 28, Library = 29, Private = 30, Protected = 31,
      Public = 32, Published = 33, Automated = 34, Strict = 35, Except = 36, Raise = 37, Nil = 38,
      Sealed = 39, Abstract = 40, Helper = 41, Of = 42, Out = 43, Uses = 44, Exports = 45,
      For = 46;

    public static readonly Dictionary<string, short> Map = Build();

    static Dictionary<string, short> Build()
    {
      Dictionary<string, short> d = new Dictionary<string, short>(StringComparer.OrdinalIgnoreCase);
      d["begin"] = Begin; d["end"] = End; d["case"] = Case; d["try"] = Try; d["asm"] = Asm;
      d["record"] = Record; d["class"] = Class; d["object"] = Object; d["interface"] = Interface;
      d["dispinterface"] = DispInterface; d["packed"] = Packed; d["procedure"] = Procedure;
      d["function"] = Function; d["constructor"] = Constructor; d["destructor"] = Destructor;
      d["operator"] = Operator; d["property"] = Property; d["var"] = Var; d["const"] = Const;
      d["type"] = Type; d["label"] = Label; d["threadvar"] = ThreadVar;
      d["resourcestring"] = ResourceString; d["implementation"] = Implementation;
      d["initialization"] = Initialization; d["finalization"] = Finalization; d["unit"] = Unit;
      d["program"] = Program; d["library"] = Library; d["private"] = Private;
      d["protected"] = Protected; d["public"] = Public; d["published"] = Published;
      d["automated"] = Automated; d["strict"] = Strict; d["except"] = Except; d["raise"] = Raise;
      d["nil"] = Nil; d["sealed"] = Sealed; d["abstract"] = Abstract; d["helper"] = Helper;
      d["of"] = Of; d["out"] = Out; d["uses"] = Uses; d["exports"] = Exports; d["for"] = For;
      return d;
    }
  }

  sealed class Lexed
  {
    public string Raw;
    public string Mask;
    public List<int> LineStarts = new List<int>();
    public List<Dir> Dirs = new List<Dir>();
    public Tok[] Toks;
    public int N;
    public bool[] Excl1;
    public bool[] Excl2;
    public bool HasElse;

    public int LineOf(int pos)
    {
      int lo = 0, hi = LineStarts.Count - 1;
      while (lo < hi)
      {
        int mid = (lo + hi + 1) / 2;
        if (LineStarts[mid] <= pos) lo = mid; else hi = mid - 1;
      }
      return lo + 1;
    }

    public string LineText(int line)
    {
      if (line < 1 || line > LineStarts.Count) return "";
      int s = LineStarts[line - 1];
      int e = line < LineStarts.Count ? LineStarts[line] : Raw.Length;
      while (e > s && (Raw[e - 1] == '\n' || Raw[e - 1] == '\r')) e--;
      return Raw.Substring(s, e - s);
    }
  }

  public static class Engine
  {
    static readonly Regex DirName = new Regex(@"^\{\$([A-Za-z]+)", RegexOptions.Compiled);

    static Lexed Lex(string raw)
    {
      Lexed lx = new Lexed();
      lx.Raw = raw;
      int n = raw.Length;
      char[] m = raw.ToCharArray();
      List<int> starts = lx.LineStarts;
      starts.Add(0);
      int i = 0;
      while (i < n)
      {
        char c = raw[i];
        if (c == '\n') { starts.Add(i + 1); i++; continue; }
        if (c == '/' && i + 1 < n && raw[i + 1] == '/')
        {
          int j = i;
          while (j < n && raw[j] != '\n' && raw[j] != '\r') { m[j] = ' '; j++; }
          i = j;
          continue;
        }
        if (c == '{' || (c == '(' && i + 1 < n && raw[i + 1] == '*'))
        {
          int j;
          if (c == '{')
          {
            j = raw.IndexOf('}', i + 1);
            if (j < 0) j = n - 1;
          }
          else
          {
            j = raw.IndexOf("*)", i + 2, StringComparison.Ordinal);
            if (j < 0) j = n - 2;
            j = j + 1;
          }
          if (c == '{' && i + 1 < n && raw[i + 1] == '$')
          {
            Dir d = new Dir();
            d.Pos = i;
            d.Text = raw.Substring(i, j - i + 1);
            Match mt = DirName.Match(d.Text);
            d.Name = mt.Success ? mt.Groups[1].Value.ToUpperInvariant() : "";
            lx.Dirs.Add(d);
          }
          for (int k = i; k <= j; k++)
          {
            if (raw[k] == '\n') starts.Add(k + 1);
            else if (raw[k] != '\r') m[k] = ' ';
          }
          i = j + 1;
          continue;
        }
        if (c == '\'')
        {
          int j = i + 1;
          while (j < n)
          {
            char d = raw[j];
            if (d == '\n' || d == '\r') break;
            if (d == '\'')
            {
              if (j + 1 < n && raw[j + 1] == '\'') { m[j] = ' '; m[j + 1] = ' '; j += 2; continue; }
              break;
            }
            m[j] = ' ';
            j++;
          }
          i = (j < n && raw[j] == '\'') ? j + 1 : j;
          continue;
        }
        i++;
      }
      lx.Mask = new string(m);
      for (int k = 0; k < lx.Dirs.Count; k++)
      {
        Dir d = lx.Dirs[k];
        d.Line = lx.LineOf(d.Pos);
        d.Col = d.Pos - starts[d.Line - 1];
        lx.Dirs[k] = d;
      }
      Tokenize(lx);
      return lx;
    }

    sealed class Frame
    {
      public int Start;
      public int Else = -1;
    }

    static void Tokenize(Lexed lx)
    {
      string m = lx.Mask;
      int n = m.Length;
      Tok[] toks = new Tok[Math.Max(64, n / 5)];
      int cnt = 0;
      int line = 1;
      int p = 0;
      int di = 0;
      List<Dir> dirs = lx.Dirs;
      Stack<Frame> frames = new Stack<Frame>();
      List<int[]> ex1 = new List<int[]>();
      List<int[]> ex2 = new List<int[]>();
      while (true)
      {
        while (p < n && char.IsWhiteSpace(m[p])) { if (m[p] == '\n') line++; p++; }
        while (di < dirs.Count && (p >= n || dirs[di].Pos < p))
        {
          string dn = dirs[di].Name;
          if (dn == "IFDEF" || dn == "IFNDEF" || dn == "IF" || dn == "IFOPT")
          {
            Frame f = new Frame(); f.Start = cnt; frames.Push(f);
          }
          else if (dn == "ELSE" || dn == "ELSEIF")
          {
            if (frames.Count > 0 && frames.Peek().Else < 0) frames.Peek().Else = cnt;
          }
          else if (dn == "ENDIF" || dn == "IFEND")
          {
            if (frames.Count > 0)
            {
              Frame f = frames.Pop();
              if (f.Else >= 0)
              {
                ex1.Add(new int[] { f.Else, cnt });
                ex2.Add(new int[] { f.Start, f.Else });
              }
            }
          }
          di++;
        }
        if (p >= n) break;
        if (cnt == toks.Length) Array.Resize(ref toks, toks.Length * 2);
        Tok t = new Tok();
        t.Pos = p; t.Line = line;
        char c = m[p];
        if (char.IsLetter(c) || c == '_')
        {
          int s = p;
          while (p < n && (char.IsLetterOrDigit(m[p]) || m[p] == '_')) p++;
          t.Kind = 1; t.Len = p - s;
          if (s > 0 && m[s - 1] == '.' && !(s > 1 && m[s - 2] == '.')) t.Flags |= 1;
          if (s > 0 && (m[s - 1] == '@' || m[s - 1] == '&')) t.Flags |= 2;
          short id;
          if (t.Len <= 14 && Kw.Map.TryGetValue(m.Substring(s, t.Len), out id)) t.Id = id;
        }
        else if (c >= '0' && c <= '9')
        {
          int s = p;
          while (p < n && m[p] >= '0' && m[p] <= '9') p++;
          if (p + 1 < n && m[p] == '.' && m[p + 1] >= '0' && m[p + 1] <= '9')
          {
            p++;
            while (p < n && m[p] >= '0' && m[p] <= '9') p++;
          }
          if (p < n && (m[p] == 'e' || m[p] == 'E'))
          {
            int q = p + 1;
            if (q < n && (m[q] == '+' || m[q] == '-')) q++;
            if (q < n && m[q] >= '0' && m[q] <= '9')
            {
              while (q < n && m[q] >= '0' && m[q] <= '9') q++;
              p = q;
            }
          }
          t.Kind = 3; t.Len = p - s;
        }
        else if ((c == '$' || c == '#') && p + 1 < n && (Uri.IsHexDigit(m[p + 1]) || m[p + 1] == '$'))
        {
          int s = p;
          p++;
          if (m[p] == '$') p++;
          while (p < n && Uri.IsHexDigit(m[p])) p++;
          t.Kind = 3; t.Len = p - s;
        }
        else if (c == '\'')
        {
          int s = p;
          p++;
          while (p < n && m[p] != '\'' && m[p] != '\n' && m[p] != '\r') p++;
          if (p < n && m[p] == '\'') p++;
          t.Kind = 4; t.Len = p - s;
        }
        else
        {
          t.Kind = 2; t.Len = 1;
          if (p + 1 < n)
          {
            char d = m[p + 1];
            if ((c == ':' && d == '=') || (c == '<' && (d == '>' || d == '=')) || (c == '>' && d == '=') || (c == '.' && d == '.'))
              t.Len = 2;
          }
          p += t.Len;
        }
        toks[cnt++] = t;
      }
      while (frames.Count > 0)
      {
        Frame f = frames.Pop();
        if (f.Else >= 0)
        {
          ex1.Add(new int[] { f.Else, cnt });
          ex2.Add(new int[] { f.Start, f.Else });
        }
      }
      lx.Toks = toks;
      lx.N = cnt;
      if (ex1.Count > 0)
      {
        lx.HasElse = true;
        lx.Excl1 = new bool[cnt + 1];
        lx.Excl2 = new bool[cnt + 1];
        foreach (int[] r in ex1) for (int k = r[0]; k < r[1]; k++) lx.Excl1[k] = true;
        foreach (int[] r in ex2) for (int k = r[0]; k < r[1]; k++) lx.Excl2[k] = true;
      }
    }

    public static Result Analyze(string name, string text, bool isProgram, string[] rules)
    {
      Result res = new Result();
      res.Name = name;
      try
      {
        Lexed lx = Lex(text);
        res.Lines = lx.LineStarts.Count;
        Analyzer a = new Analyzer(lx, isProgram, rules, res);
        a.Run();
      }
      catch (Exception ex)
      {
        res.Failed = true;
        res.Error = ex.GetType().Name + ": " + ex.Message;
      }
      return res;
    }

    // Analizza piu' file in parallelo; i file illeggibili finiscono in Failed
    public static Result[] AnalyzeFiles(string[] paths, string[] names, string[] rules, int parallelism)
    {
      Result[] results = new Result[paths.Length];
      ParallelOptions po = new ParallelOptions();
      if (parallelism > 0) po.MaxDegreeOfParallelism = parallelism;
      Parallel.For(0, paths.Length, po, delegate (int k)
      {
        try
        {
          string text = System.IO.File.ReadAllText(paths[k]);
          bool prog = paths[k].EndsWith(".dpr", StringComparison.OrdinalIgnoreCase);
          results[k] = Analyze(names[k], text, prog, rules);
        }
        catch (Exception ex)
        {
          Result r = new Result();
          r.Name = names[k];
          r.Failed = true;
          r.Error = ex.GetType().Name + ": " + ex.Message;
          results[k] = r;
        }
      });
      return results;
    }
  }

  sealed class HeaderInfo
  {
    public bool Qualified;
    public bool IsOverride;
    public bool IsExternal;
    public bool IsForward;
    public string Name = "";
    public List<Violation> Pending = new List<Violation>();
  }

  sealed class Analyzer
  {
    readonly Lexed L;
    readonly string M;
    readonly bool IsProgram;
    readonly HashSet<string> Rules;
    readonly Result Res;
    readonly HashSet<string> Seen = new HashSet<string>();
    readonly HashSet<string> RecordNames = new HashSet<string>();
    readonly Dictionary<string, int> TopTypes = new Dictionary<string, int>();
    readonly List<string> TopTypeOrder = new List<string>();
    Tok[] T;
    int N;

    static readonly Regex ParamName = new Regex(@"^[A-Za-z_][A-Za-z0-9_.]*$", RegexOptions.Compiled);
    static readonly Regex ParamOk = new Regex(@"^A[A-Z0-9_]", RegexOptions.Compiled);
    static readonly Regex LocalOk = new Regex(@"^L[A-Z0-9_]", RegexOptions.Compiled);
    static readonly Regex FieldOk = new Regex(@"^F[A-Z0-9_]", RegexOptions.Compiled);
    static readonly Regex TypeOk = new Regex(@"^[TIE][A-Z][A-Za-z0-9_]*$", RegexOptions.Compiled);
    static readonly Regex ExceptionBase = new Regex(@"^(Exception|E[A-Z]\w*)$", RegexOptions.Compiled);
    static readonly Regex SuppressRx = new Regex(@"stile-ok:\s*([^\r\n]*)", RegexOptions.Compiled | RegexOptions.IgnoreCase);
    static readonly Regex RuleId = new Regex(@"^S\d\d", RegexOptions.Compiled | RegexOptions.IgnoreCase);
    static readonly Regex LicenseRx = new Regex(@"^\s*\{\*{10,}", RegexOptions.Compiled);
    static readonly Regex IncludeDir = new Regex(@"^\{\$(I|INCLUDE)\s+\S", RegexOptions.Compiled | RegexOptions.IgnoreCase);
    static readonly Regex LinkDir = new Regex(@"^\{\$(L|LINK)\s+\S", RegexOptions.Compiled | RegexOptions.IgnoreCase);

    static readonly HashSet<string> Directives = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
    {
      "overload", "inline", "stdcall", "cdecl", "pascal", "register", "safecall", "forward", "external",
      "static", "virtual", "override", "abstract", "reintroduce", "dynamic", "message", "deprecated",
      "platform", "experimental", "final", "varargs", "assembler", "export", "far", "near", "dispid",
      "unsafe", "winapi", "library"
    };

    static readonly HashSet<string> ValueTypes = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
    {
      "string", "ansistring", "unicodestring", "widestring", "rawbytestring", "utf8string", "shortstring",
      "TRect", "TPoint", "TSize", "TGUID", "TFormatSettings", "TSystemTime", "TFileTime"
    };

    static readonly HashSet<string> NoThrowLiteral = new HashSet<string>(StringComparer.Ordinal)
    {
      "EArgumentNilException", "EAbort"
    };

    public Analyzer(Lexed lx, bool isProgram, string[] rules, Result res)
    {
      L = lx;
      M = lx.Mask;
      IsProgram = isProgram;
      Res = res;
      Rules = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
      foreach (string r in rules) Rules.Add(r);
      // S13 (la documentazione XML) non vale per i sorgenti di test: la cartella Tests\ alla radice
      if (res.Name.Replace('/', '\\').StartsWith(@"Tests\", StringComparison.OrdinalIgnoreCase)) Rules.Remove("S13");
    }

    bool On(string rule) { return Rules.Contains(rule); }

    void Emit(string rule, int line, string message, bool procedural)
    {
      if (!Rules.Contains(rule)) return;
      string key = rule + "|" + line + "|" + message;
      if (!Seen.Add(key)) return;
      Violation v = new Violation();
      v.Rule = rule; v.Line = line; v.Message = message; v.Procedural = procedural;
      Res.Violations.Add(v);
    }

    void Emit(string rule, int line, string message)
    {
      Emit(rule, line, message, false);
    }

    public void Run()
    {
      LineRules();
      DirectiveRules();
      T = L.Toks; N = L.N;
      TokenRules();
      StructureRules();
      ApplySuppressions();
      Res.Violations.Sort(delegate (Violation a, Violation b)
      {
        int c = a.Line.CompareTo(b.Line);
        return c != 0 ? c : string.CompareOrdinal(a.Rule, b.Rule);
      });
    }

    // ---- regole sulle righe -------------------------------------------------

    void LineRules()
    {
      string raw = L.Raw;
      if (On("S02") && !IsProgram)
      {
        bool found = false;
        for (int ln = 1; ln <= 5 && ln <= L.LineStarts.Count; ln++)
          if (LicenseRx.IsMatch(L.LineText(ln))) { found = true; break; }
        // the historic header of the original project: a block of // that opens with dashes and names the GPL
        if (!found && L.LineStarts.Count >= 1 && L.LineText(1).StartsWith("//----------"))
          for (int ln = 2; ln <= 25 && ln <= L.LineStarts.Count; ln++)
          {
            string line = L.LineText(ln);
            if (!line.StartsWith("//")) break;
            if (line.IndexOf("GNU General Public License", StringComparison.Ordinal) >= 0) { found = true; break; }
          }
        if (!found) Emit("S02", 1, "manca l'intestazione di licenza {*****} nelle prime righe");
      }
      bool s15 = On("S15");
      bool s17 = On("S17");
      if (!s15 && !s17) return;
      if (s15 && raw.IndexOf('\t') < 0) s15 = false;
      if (!s15 && !s17) return;
      int count = L.LineStarts.Count;
      for (int ln = 1; ln <= count; ln++)
      {
        int s = L.LineStarts[ln - 1];
        int e = ln < count ? L.LineStarts[ln] : raw.Length;
        while (e > s && (raw[e - 1] == '\n' || raw[e - 1] == '\r')) e--;
        if (s17 && e - s > 120) Emit("S17", ln, "riga di " + (e - s) + " colonne (oltre 120)");
        if (s15 && raw.IndexOf('\t', s, e - s) >= 0) Emit("S15", ln, "TAB nel sorgente: usare spazi");
      }
    }

    void DirectiveRules()
    {
      bool s04 = On("S04");
      bool s16 = On("S16");
      foreach (Dir d in L.Dirs)
      {
        if (s04 && d.Col != 0 && (d.Name == "IFDEF" || d.Name == "IFNDEF" || d.Name == "ELSE" ||
          d.Name == "ENDIF" || d.Name == "IF" || d.Name == "IFEND" || d.Name == "ELSEIF" || d.Name == "IFOPT"))
          Emit("S04", d.Line, "direttiva {$" + d.Name + "} non a colonna 0");
        if (s16 && LinkDir.IsMatch(d.Text))
          Emit("S16", d.Line, "{$L}/{$LINK} nel codice: niente file oggetto nel codice nuovo");
      }
    }

    // ---- regole sui token ---------------------------------------------------

    void TokenRules()
    {
      bool s11 = On("S11"), s12 = On("S12"), s14 = On("S14"), s16 = On("S16"), s18 = On("S18");
      if (!(s11 || s12 || s14 || s16 || s18)) return;
      for (int i = 0; i < N; i++)
      {
        Tok t = T[i];
        if (t.Kind == 1)
        {
          if (t.Flags != 0) continue;
          switch (t.Id)
          {
            case Kw.Begin:
              if (s12 && ((i > 0 && T[i - 1].Line == t.Line) || (i + 1 < N && T[i + 1].Line == t.Line)))
                Emit("S12", t.Line, "begin non su riga propria");
              break;
            case Kw.Asm:
              if (s16) Emit("S16", t.Line, "asm nel codice: Pascal puro");
              break;
            case Kw.Except:
              if (s11 && Kwd(i + 1, Kw.End)) Emit("S11", t.Line, "except end vuoto: l'errore viene ingoiato");
              break;
            case Kw.Raise:
              if (s18) CheckRaise(i);
              break;
          }
        }
        else if (t.Kind == 2 && s14)
        {
          bool eq = t.Len == 1 && M[t.Pos] == '=';
          bool ne = t.Len == 2 && M[t.Pos] == '<' && M[t.Pos + 1] == '>';
          if (!eq && !ne) continue;
          bool nilNext = Kwd(i + 1, Kw.Nil);
          bool nilPrev = Kwd(i - 1, Kw.Nil);
          if (!nilNext && !nilPrev) continue;
          // = nil in una dichiarazione (costante tipizzata, valore predefinito): "Ident: Tipo = nil"
          if (eq && nilNext && IsTypedDeclaration(i)) continue;
          Emit("S14", t.Line, "usare Assigned() al posto del confronto con nil");
        }
      }
    }

    // "Nome: Tipo = nil" (costante tipizzata, variabile inizializzata, valore predefinito): non e' un confronto
    bool IsTypedDeclaration(int eqIdx)
    {
      int j = eqIdx - 1;
      if (IsSym(j, '>'))
      {
        int depth = 0;
        while (j >= 0)
        {
          if (IsSym(j, '>')) depth++;
          else if (IsSym(j, '<')) { depth--; if (depth == 0) { j--; break; } }
          j--;
        }
      }
      if (IsSym(j, '^')) j--;
      while (IsWord(j))
      {
        j--;
        if (IsSym(j, '.')) { j--; continue; }
        break;
      }
      return j >= 0 && j < eqIdx - 1 && IsSym(j, ':');
    }

    void CheckRaise(int i)
    {
      int j = i + 1;
      int typeIdx = -1;
      while (IsWord(j) && IsSym(j + 1, '.'))
      {
        string w = Text(j);
        if (w == "Exception" || (w.Length > 1 && w[0] == 'E' && char.IsUpper(w[1]))) typeIdx = j;
        j += 2;
      }
      if (typeIdx < 0 || !IsWord(j)) return;
      string meth = Text(j);
      if (!(string.Equals(meth, "Create", StringComparison.OrdinalIgnoreCase) || string.Equals(meth, "CreateFmt", StringComparison.OrdinalIgnoreCase))) return;
      if (!IsSym(j + 1, '(') || !(j + 2 < N && T[j + 2].Kind == 4)) return;
      if (NoThrowLiteral.Contains(Text(typeIdx))) return;
      // EArgument*Exception.Create('ANome'): il testo e' il nome del parametro, non un messaggio
      if (Text(typeIdx).StartsWith("EArgument", StringComparison.Ordinal))
      {
        Tok s = T[j + 2];
        string literal = L.Raw.Substring(s.Pos + 1, Math.Max(0, s.Len - 2));
        if (ParamName.IsMatch(literal)) return;
      }
      Emit("S18", T[i].Line, "messaggio dell'eccezione come stringa letterale: usare una costante S...");
    }

    // ---- struttura ----------------------------------------------------------

    void StructureRules()
    {
      Tok[] all = L.Toks;
      int allN = L.N;
      Tok[] v1 = Variant(all, allN, L.Excl1, out N);
      T = v1;
      CheckUnitHeader();
      CollectRecordNames();
      RunVariant(true);
      if (L.HasElse)
      {
        int n2;
        Tok[] v2 = Variant(all, allN, L.Excl2, out n2);
        T = v2; N = n2;
        RunVariant(false);
      }
      FinishTypes();
    }

    static Tok[] Variant(Tok[] all, int n, bool[] excl, out int count)
    {
      if (excl == null) { count = n; return all; }
      Tok[] r = new Tok[n];
      int c = 0;
      for (int i = 0; i < n; i++) if (!excl[i]) r[c++] = all[i];
      count = c;
      return r;
    }

    void RunVariant(bool first)
    {
      if (IsProgram)
      {
        ParseDecls(0, N, false);
        return;
      }
      int iIntf = -1, iImpl = -1;
      for (int i = 0; i < N; i++)
      {
        if (iIntf < 0 && Kwd(i, Kw.Interface) && (IsSym(i - 1, ';') || (i > 0 && T[i - 1].Kind == 1))) { iIntf = i; continue; }
        if (iIntf >= 0 && Kwd(i, Kw.Implementation)) { iImpl = i; break; }
      }
      if (iIntf < 0)
      {
        ParseDecls(0, N, false);
        return;
      }
      if (iImpl < 0) iImpl = N;
      ParseDecls(iIntf + 1, iImpl, true);
      if (iImpl < N) ParseDecls(iImpl + 1, N, false);
    }

    void CheckUnitHeader()
    {
      if (IsProgram || !On("S03")) return;
      int u = -1;
      for (int i = 0; i < N && i < 20; i++) if (Kwd(i, Kw.Unit)) { u = i; break; }
      if (u < 0) return;
      int e = u;
      while (e < N && !IsSym(e, ';')) e++;
      if (e >= N) return;
      int endPos = T[e].Pos;
      int nextPos = e + 1 < N ? T[e + 1].Pos : M.Length;
      bool ok = false;
      foreach (Dir d in L.Dirs)
      {
        if (d.Pos > endPos && d.Pos < nextPos) { if (IncludeDir.IsMatch(d.Text)) { ok = true; break; } }
        else if (d.Pos >= nextPos) break;
      }
      if (!ok) Emit("S03", T[u].Line, "manca {$I <file>} subito dopo la riga unit");
    }

    string UnitName()
    {
      for (int i = 0; i < N && i < 20; i++)
        if (Kwd(i, Kw.Unit))
        {
          StringBuilder sb = new StringBuilder();
          int j = i + 1;
          while (IsWord(j) || IsSym(j, '.')) { sb.Append(Text(j)); j++; }
          return sb.ToString();
        }
      return "";
    }

    void CollectRecordNames()
    {
      for (int i = 0; i + 2 < N; i++)
      {
        if (T[i].Kind == 1 && IsSym(i + 1, '=') && (Kwd(i + 2, Kw.Record) || (Kwd(i + 2, Kw.Packed) && Kwd(i + 3, Kw.Record))))
          RecordNames.Add(Text(i));
      }
    }

    // ---- utilita' sui token -------------------------------------------------

    bool Kwd(int i, short id) { return i >= 0 && i < N && T[i].Kind == 1 && T[i].Id == id && T[i].Flags == 0; }
    bool IsWord(int i) { return i >= 0 && i < N && T[i].Kind == 1; }
    bool IsSym(int i, char c) { return i >= 0 && i < N && T[i].Kind == 2 && T[i].Len == 1 && M[T[i].Pos] == c; }
    bool IsSym2(int i, char a, char b) { return i >= 0 && i < N && T[i].Kind == 2 && T[i].Len == 2 && M[T[i].Pos] == a && M[T[i].Pos + 1] == b; }
    string Text(int i) { return M.Substring(T[i].Pos, T[i].Len); }

    int Column(int i) { return T[i].Pos - L.LineStarts[T[i].Line - 1]; }

    bool IsRoutineKw(int i)
    {
      return i >= 0 && i < N && T[i].Kind == 1 && T[i].Flags == 0 &&
        (T[i].Id == Kw.Procedure || T[i].Id == Kw.Function || T[i].Id == Kw.Constructor || T[i].Id == Kw.Destructor);
    }

    // dopo "class": procedure/function/constructor/destructor/operator/property
    bool ClassModifierFollows(int i)
    {
      int j = i + 1;
      return IsRoutineKw(j) || Kwd(j, Kw.Operator) || Kwd(j, Kw.Property);
    }

    int MatchClose(int i)
    {
      int depth = 0;
      for (int j = i; j < N; j++)
      {
        if (IsSym(j, '(')) depth++;
        else if (IsSym(j, ')')) { depth--; if (depth == 0) return j; }
      }
      return N - 1;
    }

    int MatchBracket(int i)
    {
      int depth = 0;
      for (int j = i; j < N; j++)
      {
        if (IsSym(j, '[')) depth++;
        else if (IsSym(j, ']')) { depth--; if (depth == 0) return j; }
      }
      return N - 1;
    }

    int SkipGenerics(int i)
    {
      int depth = 0;
      for (int j = i; j < N; j++)
      {
        if (IsSym(j, '<')) depth++;
        else if (IsSym(j, '>')) { depth--; if (depth == 0) return j + 1; }
        else if (IsSym(j, ';') || IsSym(j, '=')) return j;
      }
      return N;
    }

    bool IsClassOpener(int i)
    {
      int j = i + 1;
      if (j >= N) return false;
      bool afterEq = IsSym(i - 1, '=') || Kwd(i - 1, Kw.Packed);
      Tok t = T[j];
      if (t.Kind == 1)
      {
        if (t.Id == Kw.Of && t.Flags == 0) return false;
        if (!afterEq && (IsRoutineKw(j) || Kwd(j, Kw.Operator) || Kwd(j, Kw.Var) || Kwd(j, Kw.Property) || Kwd(j, Kw.ThreadVar))) return false;
        if (Kwd(j, Kw.Sealed) || Kwd(j, Kw.Abstract)) j++;
        else return true;
        if (IsSym(j, '(')) j = MatchClose(j) + 1;
        return !IsSym(j, ';');
      }
      if (IsSym(j, '(')) return !IsSym(MatchClose(j) + 1, ';');
      return false;
    }

    bool IsSectionExit(int i, bool inClass)
    {
      if (!(i < N && T[i].Kind == 1 && T[i].Flags == 0)) return false;
      switch (T[i].Id)
      {
        case Kw.Begin: case Kw.Asm: case Kw.Procedure: case Kw.Function: case Kw.Constructor: case Kw.Destructor:
        case Kw.Class: case Kw.Type: case Kw.Var: case Kw.Const: case Kw.Label: case Kw.ThreadVar:
        case Kw.ResourceString: case Kw.Implementation: case Kw.Initialization: case Kw.Finalization:
        case Kw.Uses: case Kw.Exports: case Kw.End: case Kw.Property:
          return true;
        case Kw.Private: case Kw.Protected: case Kw.Public: case Kw.Published: case Kw.Automated: case Kw.Strict:
          return inClass && !IsSym(i + 1, ':') && !IsSym(i + 1, ',');
      }
      return false;
    }

    const byte BlockB = 1, BlockR = 2, BlockC = 3;

    int SkipStatement(int i)
    {
      int paren = 0, sp = 0;
      byte[] st = new byte[64];
      while (i < N)
      {
        Tok t = T[i];
        if (t.Kind == 2 && t.Len == 1)
        {
          char c = M[t.Pos];
          if (c == '(' || c == '[') paren++;
          else if (c == ')' || c == ']')
          {
            if (paren > 0) paren--;
            else if (sp == 0) return i;
          }
          else if (c == ';' && paren == 0 && sp == 0) return i + 1;
        }
        else if (t.Kind == 1 && t.Flags == 0)
        {
          switch (t.Id)
          {
            case Kw.Record: if (sp < 64) st[sp++] = BlockR; else sp++; break;
            case Kw.Class: if (IsClassOpener(i)) { if (sp < 64) st[sp++] = BlockC; else sp++; } break;
            case Kw.Object: if (IsSym(i - 1, '=') || Kwd(i - 1, Kw.Packed)) { if (sp < 64) st[sp++] = BlockC; else sp++; } break;
            case Kw.Interface: case Kw.DispInterface: if (IsSym(i - 1, '=')) { if (sp < 64) st[sp++] = BlockC; else sp++; } break;
            case Kw.Begin: case Kw.Try: case Kw.Asm: if (sp < 64) st[sp++] = BlockB; else sp++; break;
            case Kw.Case: if (sp == 0 || sp > 64 || st[sp - 1] != BlockR) { if (sp < 64) st[sp++] = BlockB; else sp++; } break;
            case Kw.End:
              if (sp > 0) sp--; else return i;
              break;
          }
        }
        i++;
      }
      return i;
    }

    int SkipSection(int i, bool inClass)
    {
      while (i < N)
      {
        if (IsSym(i, '[')) { i = MatchBracket(i) + 1; continue; }
        if (IsSectionExit(i, inClass)) return i;
        if (!IsWord(i)) { i++; continue; }
        int ni = SkipStatement(i);
        i = ni > i ? ni : i + 1;
      }
      return i;
    }

    // ---- dichiarazioni ------------------------------------------------------

    void AddRange(int firstLine, int lastLine)
    {
      foreach (RoutineRange r in Res.Routines) if (r.First == firstLine) return;
      RoutineRange rr = new RoutineRange();
      rr.First = firstLine; rr.Last = lastLine;
      Res.Routines.Add(rr);
    }

    void ParseDecls(int i, int end, bool intf)
    {
      while (i < end)
      {
        Tok t = T[i];
        if (t.Kind != 1 || t.Flags != 0) { i++; continue; }
        switch (t.Id)
        {
          case Kw.Type: i = ParseTypeSection(i + 1, end, intf, false); break;
          case Kw.Var: case Kw.ThreadVar: case Kw.Const: case Kw.ResourceString: case Kw.Label:
            i = SkipSection(i + 1, false); break;
          case Kw.Procedure: case Kw.Function: case Kw.Constructor: case Kw.Destructor:
            i = ParseRoutine(i, i, end, intf, false); break;
          case Kw.Class:
            if (ClassModifierFollows(i)) i = ParseRoutine(i, i + 1, end, intf, false); else i++;
            break;
          case Kw.Begin:
            {
              int b = i;
              i = ParseBlock(i, false, true);
              if (!intf) AddRange(T[b].Line, T[Math.Min(i, N) - 1].Line);
              break;
            }
          case Kw.Initialization:
            if (!intf) AddRange(T[i].Line, L.LineStarts.Count);
            i = end;
            break;
          case Kw.Uses: case Kw.Exports: case Kw.Unit: case Kw.Program: case Kw.Library:
            { int ni = SkipStatement(i); i = ni > i ? ni : i + 1; break; }
          default: i++; break;
        }
      }
    }

    int ParseTypeSection(int i, int end, bool intf, bool inClass)
    {
      while (i < end)
      {
        while (IsSym(i, '[')) i = MatchBracket(i) + 1;
        if (i >= end) return i;
        if (!IsWord(i) || IsSectionExit(i, inClass)) return i;
        int nameIdx = i;
        int j = i + 1;
        if (IsSym(j, '<')) j = SkipGenerics(j);
        if (!IsSym(j, '='))
        {
          int ni = SkipStatement(i);
          i = ni > i ? ni : i + 1;
          continue;
        }
        int k = j + 1;
        if (Kwd(k, Kw.Packed)) k++;
        bool classLike = Kwd(k, Kw.Record) || Kwd(k, Kw.Interface) || Kwd(k, Kw.DispInterface) ||
          (Kwd(k, Kw.Object) && true) || (Kwd(k, Kw.Class) && !Kwd(k + 1, Kw.Of));
        if (classLike)
        {
          i = ParseClassLike(nameIdx, k, intf, inClass);
          continue;
        }
        int n2 = SkipStatement(i);
        i = n2 > i ? n2 : i + 1;
      }
      return i;
    }

    int ParseClassLike(int nameIdx, int openIdx, bool intf, bool nested)
    {
      short kid = T[openIdx].Id;
      string name = Text(nameIdx);
      int line = T[nameIdx].Line;
      int j = openIdx + 1;
      while (Kwd(j, Kw.Sealed) || Kwd(j, Kw.Abstract)) j++;
      bool helper = false;
      if (kid == Kw.Class || kid == Kw.Record)
      {
        if (Kwd(j, Kw.Helper)) { helper = true; j++; }
      }
      List<string> ancestors = new List<string>();
      if (IsSym(j, '('))
      {
        int c = MatchClose(j);
        StringBuilder cur = new StringBuilder();
        for (int q = j + 1; q < c; q++)
        {
          if (IsSym(q, ',')) { if (cur.Length > 0) ancestors.Add(cur.ToString()); cur.Length = 0; }
          else cur.Append(Text(q));
        }
        if (cur.Length > 0) ancestors.Add(cur.ToString());
        j = c + 1;
      }
      if (helper && Kwd(j, Kw.For))
      {
        j++;
        while (IsWord(j) || IsSym(j, '.')) j++;
      }
      bool noBody = IsSym(j, ';');
      bool forward = noBody && ancestors.Count == 0 && kid != Kw.Record && !helper;
      bool isException = false;
      if (kid == Kw.Class && ancestors.Count > 0)
      {
        string first = ancestors[0];
        int dot = first.LastIndexOf('.');
        if (dot >= 0) first = first.Substring(dot + 1);
        isException = ExceptionBase.IsMatch(first);
      }
      if (!forward)
      {
        CheckTypeName(name, kid, isException, line);
        if (!nested && intf && !isException && !TopTypes.ContainsKey(name))
        {
          TopTypes[name] = line;
          TopTypeOrder.Add(name);
        }
      }
      if (noBody) return j + 1;
      bool eligible = intf && !nested;
      return ParseMembers(j, kid, eligible);
    }

    void CheckTypeName(string name, short kid, bool isException, int line)
    {
      if (!On("S06")) return;
      char prefix;
      string kind;
      if (kid == Kw.Interface || kid == Kw.DispInterface) { prefix = 'I'; kind = "interfaccia"; }
      else if (kid == Kw.Class && isException) { prefix = 'E'; kind = "eccezione"; }
      else { prefix = 'T'; kind = kid == Kw.Class ? "classe" : (kid == Kw.Record ? "record" : "oggetto"); }
      if (!TypeOk.IsMatch(name) || name[0] != prefix)
        Emit("S06", line, "nome del tipo '" + name + "' non conforme: " + kind + " attesa '" + prefix + "' + PascalCase");
    }

    int ParseMembers(int i, short kid, bool eligible)
    {
      int vis = 2; // 0 private, 1 protected, 2 public, 3 published
      bool isClass = kid == Kw.Class || kid == Kw.Object;
      while (i < N)
      {
        int prev = i;
        Tok t = T[i];
        if (t.Kind == 2)
        {
          if (IsSym(i, '[')) i = MatchBracket(i) + 1; else i++;
          continue;
        }
        if (t.Kind != 1 || t.Flags != 0)
        {
          i++;
          continue;
        }
        switch (t.Id)
        {
          case Kw.End:
            i++;
            if (IsSym(i, ';')) i++;
            return i;
          case Kw.Private: case Kw.Protected: case Kw.Public: case Kw.Published: case Kw.Automated:
            if (!IsSym(i + 1, ':') && !IsSym(i + 1, ','))
            {
              vis = t.Id == Kw.Private ? 0 : (t.Id == Kw.Protected ? 1 : (t.Id == Kw.Published ? 3 : 2));
              i++;
              continue;
            }
            break;
          case Kw.Strict:
            if (Kwd(i + 1, Kw.Private) || Kwd(i + 1, Kw.Protected))
            {
              vis = Kwd(i + 1, Kw.Private) ? 0 : 1;
              i += 2;
              continue;
            }
            break;
          case Kw.Class:
            if (Kwd(i + 1, Kw.Var)) { i += 2; continue; }
            if (ClassModifierFollows(i))
            {
              if (Kwd(i + 1, Kw.Property)) i = ParseProperty(i, i + 1, eligible, vis, kid);
              else i = ParseMember(i, i + 1, eligible, vis, kid);
              continue;
            }
            i++;
            continue;
          case Kw.Procedure: case Kw.Function: case Kw.Constructor: case Kw.Destructor:
            i = ParseMember(i, i, eligible, vis, kid);
            continue;
          case Kw.Property:
            i = ParseProperty(i, i, eligible, vis, kid);
            continue;
          case Kw.Var: i++;
            continue;
          case Kw.Type:
            i = ParseTypeSection(i + 1, N, false, true);
            continue;
          case Kw.Const:
            i = SkipSection(i + 1, true);
            continue;
          case Kw.Case:
            i++;
            continue;
        }
        // campo
        int j = i;
        List<int> names = new List<int>();
        while (IsWord(j))
        {
          names.Add(j);
          j++;
          if (IsSym(j, ',')) { j++; continue; }
          break;
        }
        if (IsSym(j, ':') && (isClass || kid == Kw.Record) && (vis == 0 || vis == 1))
        {
          foreach (int nIdx in names)
          {
            string fn = Text(nIdx);
            if (!FieldOk.IsMatch(fn)) Emit("S07", T[nIdx].Line, "campo '" + fn + "' senza prefisso F");
          }
        }
        int ni = SkipStatement(j > i ? j : i);
        i = ni > prev ? ni : prev + 1;
      }
      return i;
    }

    int ParseMember(int startIdx, int kwIdx, bool eligible, int vis, short kid)
    {
      bool savedCtx = IsMemberContext;
      IsMemberContext = true;
      HeaderInfo h = ParseHeader(startIdx, kwIdx, N, false);
      IsMemberContext = savedCtx;
      foreach (Violation v in h.Pending) Emit(v.Rule, v.Line, v.Message, v.Procedural);
      if (eligible && (vis == 2 || vis == 3) && !h.IsOverride)
        CheckDoc(T[startIdx].Line, h.Name, kid);
      return Math.Max(startIdx + 1, NextIndex);
    }

    int ParseProperty(int startIdx, int kwIdx, bool eligible, int vis, short kid)
    {
      string name = IsWord(kwIdx + 1) ? Text(kwIdx + 1) : "";
      int ni = SkipStatement(kwIdx + 1);
      if (eligible && (vis == 2 || vis == 3)) CheckDoc(T[startIdx].Line, name, kid);
      return ni > startIdx ? ni : startIdx + 1;
    }

    void CheckDoc(int line, string name, short kid)
    {
      if (!On("S13")) return;
      int ln = line - 1;
      bool exempt = false;
      while (ln >= 1)
      {
        string s = L.LineText(ln).TrimStart();
        if (s.StartsWith("[", StringComparison.Ordinal))
        {
          if (s.StartsWith("[Test", StringComparison.Ordinal) || s.StartsWith("[Setup", StringComparison.Ordinal) ||
              s.StartsWith("[TearDown", StringComparison.Ordinal) || s.StartsWith("[Ignore", StringComparison.Ordinal))
            exempt = true;
          ln--;
          continue;
        }
        break;
      }
      if (exempt) return;
      bool any = false, summary = false;
      while (ln >= 1)
      {
        string s = L.LineText(ln).TrimStart();
        if (!s.StartsWith("///", StringComparison.Ordinal)) break;
        any = true;
        if (s.IndexOf("<summary", StringComparison.OrdinalIgnoreCase) >= 0 || s.IndexOf("<inheritdoc", StringComparison.OrdinalIgnoreCase) >= 0) summary = true;
        ln--;
      }
      if (!(any && summary))
      {
        string kind = (kid == Kw.Interface || kid == Kw.DispInterface) ? "interfaccia" : (kid == Kw.Record ? "record" : "classe");
        Emit("S13", line, "membro pubblico '" + name + "' (" + kind + ") senza /// <summary>");
      }
    }

    // ---- routine ------------------------------------------------------------

    int NextIndex; // indice dopo l'ultima intestazione analizzata

    HeaderInfo ParseHeader(int startIdx, int kwIdx, int end, bool procedural)
    {
      HeaderInfo h = new HeaderInfo();
      int i = kwIdx + 1;
      StringBuilder nameSb = new StringBuilder();
      while (i < end && IsWord(i))
      {
        nameSb.Length = 0;
        nameSb.Append(Text(i));
        i++;
        if (IsSym(i, '<')) i = SkipGenerics(i);
        if (IsSym(i, '.')) { h.Qualified = true; i++; continue; }
        break;
      }
      h.Name = nameSb.ToString();
      bool proc = procedural || (!h.Qualified && !IsMemberContext);
      if (IsSym(i, '(')) i = ParseParams(i, proc, h.Pending);
      if (IsSym(i, ':'))
      {
        i++;
        while (i < end && !IsSym(i, ';')) i++;
      }
      else if (IsSym(i, '='))
      {
        while (i < end && !IsSym(i, ';')) i++;
      }
      if (IsSym(i, ';')) i++;
      while (i < end && IsWord(i) && T[i].Flags == 0 && Directives.Contains(Text(i)))
      {
        string d = Text(i);
        if (string.Equals(d, "override", StringComparison.OrdinalIgnoreCase)) h.IsOverride = true;
        if (string.Equals(d, "external", StringComparison.OrdinalIgnoreCase)) h.IsExternal = true;
        if (string.Equals(d, "forward", StringComparison.OrdinalIgnoreCase)) h.IsForward = true;
        int ni = i;
        while (ni < end && !IsSym(ni, ';')) ni++;
        i = ni + 1;
      }
      if (h.IsExternal) h.Pending.Clear();
      foreach (Violation v in h.Pending) v.Procedural = proc;
      NextIndex = i;
      return h;
    }

    bool IsMemberContext;

    int ParseParams(int i, bool procedural, List<Violation> pending)
    {
      int j = i + 1;
      while (j < N)
      {
        if (IsSym(j, ')')) return j + 1;
        if (IsRoutineKw(j)) return j; // intestazioni alternative in {$IFDEF} senza ELSE: la lista non e' chiusa
        while (IsSym(j, '[')) j = MatchBracket(j) + 1;
        string mod = null;
        if (Kwd(j, Kw.Const) || Kwd(j, Kw.Var) || Kwd(j, Kw.Out)) { mod = Text(j); j++; }
        while (IsSym(j, '[')) j = MatchBracket(j) + 1;
        List<int> names = new List<int>();
        while (IsWord(j))
        {
          names.Add(j);
          j++;
          if (IsSym(j, ',')) { j++; continue; }
          break;
        }
        string typeName = null;
        if (IsSym(j, ':'))
        {
          j++;
          if (IsWord(j) && (IsSym(j + 1, ';') || IsSym(j + 1, ')') || IsSym(j + 1, '='))) typeName = Text(j);
        }
        foreach (int nIdx in names)
        {
          string nm = Text(nIdx);
          bool exempt = string.Equals(nm, "Self", StringComparison.OrdinalIgnoreCase) || string.Equals(nm, "Result", StringComparison.OrdinalIgnoreCase) ||
            (nm == "Sender" && typeName == "TObject");
          if (!exempt && On("S08") && !ParamOk.IsMatch(nm))
            pending.Add(MakeViolation("S08", T[nIdx].Line, "parametro '" + nm + "' senza prefisso A"));
          if (mod == null && typeName != null && On("S10") && (ValueTypes.Contains(typeName) || RecordNames.Contains(typeName)))
            pending.Add(MakeViolation("S10", T[nIdx].Line, "parametro '" + nm + ": " + typeName + "' per valore: usare const (o var/out)"));
        }
        int depth = 0;
        bool closed = false;
        while (j < N)
        {
          if (IsSym(j, '(') || IsSym(j, '[')) depth++;
          else if (IsSym(j, ')') || IsSym(j, ']'))
          {
            if (depth > 0) depth--;
            else { closed = true; break; }
          }
          else if (IsSym(j, ';') && depth == 0) { j++; break; }
          j++;
        }
        if (closed) return j + 1;
      }
      return j;
    }

    static Violation MakeViolation(string rule, int line, string message)
    {
      Violation v = new Violation();
      v.Rule = rule; v.Line = line; v.Message = message;
      return v;
    }

    int ParseRoutine(int startIdx, int kwIdx, int end, bool intf, bool nested)
    {
      bool savedCtx = IsMemberContext;
      IsMemberContext = false;
      HeaderInfo h = ParseHeader(startIdx, kwIdx, end, nested);
      IsMemberContext = savedCtx;
      int i = NextIndex;
      bool procedural = nested || !h.Qualified;
      foreach (Violation v in h.Pending) Emit(v.Rule, v.Line, v.Message, v.Procedural);
      if (intf || h.IsExternal || h.IsForward) return i;
      int first = T[startIdx].Line;
      bool body = false;
      while (i < end)
      {
        if (!(T[i].Kind == 1 && T[i].Flags == 0)) { i++; continue; }
        short id = T[i].Id;
        if ((IsRoutineKw(i) || (id == Kw.Class && ClassModifierFollows(i))) && Column(i) == 0)
        {
          // una nuova routine a colonna 0 non e' annidata: la precedente non ha corpo qui (arriva da un {$I})
          if (!nested) AddRange(first, Math.Max(first, T[i].Line - 1));
          return i;
        }
        if (id == Kw.Var) { i = ParseLocalVars(i + 1, procedural); body = true; }
        else if (id == Kw.Const || id == Kw.Label || id == Kw.ResourceString) { i = SkipSection(i + 1, false); body = true; }
        else if (id == Kw.Type) { i = ParseTypeSection(i + 1, end, false, false); body = true; }
        else if (id == Kw.Procedure || id == Kw.Function || id == Kw.Constructor || id == Kw.Destructor)
        {
          i = ParseRoutine(i, i, end, false, true);
          body = true;
        }
        else if (id == Kw.Class && ClassModifierFollows(i)) { i = ParseRoutine(i, i + 1, end, false, true); body = true; }
        else if (id == Kw.Begin)
        {
          i = ParseBlock(i, true, procedural);
          if (!nested) AddRange(first, T[Math.Min(i, N) - 1].Line);
          if (IsSym(i, ';')) i++;
          return i;
        }
        else if (id == Kw.Asm)
        {
          int e = i + 1;
          while (e < N && !Kwd(e, Kw.End)) e++;
          i = Math.Min(e + 1, N);
          if (!nested) AddRange(first, T[Math.Min(i, N) - 1].Line);
          if (IsSym(i, ';')) i++;
          return i;
        }
        else if (!body)
        {
          // senza corpo nel file (il corpo arriva da un {$I}): l'intervallo va fino alla riga prima del token seguente
          if (!nested)
          {
            int lastLine = i < N ? Math.Max(first, T[i].Line - 1) : L.LineStarts.Count;
            AddRange(first, lastLine);
          }
          return i;
        }
        else return i; // parola inattesa nella parte dichiarativa: la routine e' finita o il parsing ha perso il passo
      }
      return i;
    }

    int ParseLocalVars(int i, bool procedural)
    {
      while (i < N)
      {
        if (IsSym(i, '[')) { i = MatchBracket(i) + 1; continue; }
        if (!IsWord(i)) { i++; continue; }
        if (IsSectionExit(i, false)) return i;
        int j = i;
        List<int> names = new List<int>();
        while (IsWord(j))
        {
          names.Add(j);
          j++;
          if (IsSym(j, ',')) { j++; continue; }
          break;
        }
        if (IsSym(j, ':')) foreach (int nIdx in names) CheckLocal(nIdx, procedural);
        int ni = SkipStatement(j > i ? j : i);
        i = ni > i ? ni : i + 1;
      }
      return i;
    }

    void CheckLocal(int nameIdx, bool procedural)
    {
      string nm = Text(nameIdx);
      if (!LocalOk.IsMatch(nm))
        Emit("S09", T[nameIdx].Line, "variabile locale '" + nm + "' senza prefisso L", procedural);
    }

    int ParseBlock(int i, bool check, bool procedural)
    {
      int sp = 0, paren = 0;
      while (i < N)
      {
        Tok t = T[i];
        if (t.Kind == 2 && t.Len == 1)
        {
          char c = M[t.Pos];
          if (c == '(' || c == '[') paren++;
          else if ((c == ')' || c == ']') && paren > 0) paren--;
        }
        else if (t.Kind == 1 && t.Flags == 0)
        {
          switch (t.Id)
          {
            case Kw.Begin: case Kw.Try: case Kw.Case: case Kw.Asm: case Kw.Record:
              sp++;
              break;
            case Kw.End:
              sp--;
              if (sp <= 0) return i + 1;
              break;
            case Kw.Var:
              if (check && paren == 0 && sp > 0 && IsWord(i + 1) && (IsSym(i + 2, ':') || IsSym2(i + 2, ':', '=') || IsSym(i + 2, ',')))
              {
                int j = i + 1;
                while (IsWord(j))
                {
                  CheckLocal(j, procedural);
                  j++;
                  if (IsSym(j, ',')) { j++; continue; }
                  break;
                }
              }
              break;
          }
        }
        i++;
      }
      return i;
    }

    // ---- chiusura -----------------------------------------------------------

    void FinishTypes()
    {
      if (!On("S05") || IsProgram) return;
      string un = UnitName();
      if (un.EndsWith(".Types", StringComparison.OrdinalIgnoreCase)) return;
      if (TopTypeOrder.Count <= 1) return;
      // ordine per riga
      List<string> ordered = new List<string>(TopTypeOrder);
      ordered.Sort(delegate (string a, string b) { return TopTypes[a].CompareTo(TopTypes[b]); });
      StringBuilder sb = new StringBuilder();
      for (int k = 0; k < ordered.Count && k < 6; k++) { if (k > 0) sb.Append(", "); sb.Append(ordered[k]); }
      if (ordered.Count > 6) sb.Append(", ...");
      Emit("S05", TopTypes[ordered[1]], "la unit dichiara " + ordered.Count + " tipi principali (" + sb + "): una classe per unit");
    }

    void ApplySuppressions()
    {
      if (Res.Violations.Count == 0) return;
      if (L.Raw.IndexOf("stile-ok", StringComparison.OrdinalIgnoreCase) < 0) return;
      Dictionary<int, HashSet<string>> sup = new Dictionary<int, HashSet<string>>();
      foreach (Match m in SuppressRx.Matches(L.Raw))
      {
        int line = L.LineOf(m.Index);
        string rest = m.Groups[1].Value.Trim();
        HashSet<string> set;
        if (!sup.TryGetValue(line, out set)) { set = new HashSet<string>(StringComparer.OrdinalIgnoreCase); sup[line] = set; }
        while (true)
        {
          Match rm = RuleId.Match(rest);
          if (!rm.Success) break;
          set.Add(rm.Value);
          rest = rest.Substring(rm.Length).TrimStart(',', ';', ' ');
        }
      }
      Res.Violations.RemoveAll(delegate (Violation v)
      {
        HashSet<string> s;
        if (sup.TryGetValue(v.Line, out s) && s.Contains(v.Rule)) return true;
        if (sup.TryGetValue(v.Line - 1, out s) && s.Contains(v.Rule)) return true;
        return false;
      });
    }
  }
}
'@
  Add-Type -TypeDefinition $sorgenteMotore -Language CSharp -ReferencedAssemblies 'System.Core.dll'
}

# --- Elenchi (esclusi, enormi) -----------------------------------------------------------------

function Read-ElencoPercorsi([string]$File) {
  $voci = New-Object Collections.Generic.List[string]
  if (Test-Path -LiteralPath $File) {
    foreach ($riga in (Get-Content -LiteralPath $File)) {
      $r = $riga.Trim()
      if ($r -eq '' -or $r.StartsWith('#')) { continue }
      $voci.Add($r.Replace('/', '\').TrimEnd('\'))
    }
  }
  return ,$voci.ToArray()
}

# Una voce "**\nome" vale per ogni cartella o file con quel nome; altrimenti e' un prefisso del
# percorso relativo alla radice (cartella o file).
function Test-VoceCorrisponde([string]$Rel, [string]$Voce) {
  if ($Voce.StartsWith('**\')) {
    $nome = $Voce.Substring(3)
    foreach ($segmento in $Rel.Split('\')) {
      if ([string]::Equals($segmento, $nome, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
  }
  if ([string]::Equals($Rel, $Voce, [StringComparison]::OrdinalIgnoreCase)) { return $true }
  return $Rel.StartsWith($Voce + '\', [StringComparison]::OrdinalIgnoreCase)
}

function Find-VoceEsclusione([string]$Rel, [string[]]$Voci) {
  foreach ($v in $Voci) { if (Test-VoceCorrisponde $Rel $v) { return $v } }
  return $null
}

function Get-ElencoEsclusi([string]$Root) {
  $voci = Read-ElencoPercorsi (Join-Path $Root 'docs\StileEsclusi.txt')
  if ($voci.Count -eq 0 -and -not $script:RadiceFornita) {
    return @('Framework\Scripting\PascalScript', 'Framework\Sistema\OpenGlBinding\dglOpenGL.pas', 'Reference', '.claude', 'bin', 'dcu', 'logs', '**\__history', '**\Win32', '**\Win64')
  }
  return $voci
}

function Get-ElencoEnormi([string]$Root) {
  return (Read-ElencoPercorsi (Join-Path $Root 'docs\StileEnormi.txt'))
}

# --- git ---------------------------------------------------------------------------------------

function Invoke-Git([string]$Root, [string[]]$Argomenti) {
  $info = New-Object Diagnostics.ProcessStartInfo
  $info.FileName = 'git'
  $citati = @('-C', ('"' + $Root + '"'), '-c', 'core.quotepath=off') + ($Argomenti | ForEach-Object { if ($_ -match '[\s"]') { '"' + $_.Replace('"', '\"') + '"' } else { $_ } })
  $info.Arguments = ($citati -join ' ')
  $info.UseShellExecute = $false
  $info.RedirectStandardOutput = $true
  $info.RedirectStandardError = $true
  $info.CreateNoWindow = $true
  $processo = [Diagnostics.Process]::Start($info)
  $memoria = New-Object IO.MemoryStream
  $errori = $processo.StandardError.ReadToEndAsync()
  $processo.StandardOutput.BaseStream.CopyTo($memoria)
  $processo.WaitForExit()
  $testo = (New-Object Text.UTF8Encoding($false)).GetString($memoria.ToArray())
  if ($testo.Length -gt 0 -and $testo[0] -eq [char]0xFEFF) { $testo = $testo.Substring(1) }
  return [pscustomobject]@{ Codice = $processo.ExitCode; Testo = $testo; Errori = $errori.Result }
}

# --- Enumerazione dei file ---------------------------------------------------------------------

function Get-FileSorgenti([string]$Root, [string[]]$Esclusi) {
  # Con la radice del repository si usa l'elenco di git (niente file generati ne' non tracciati);
  # con una radice di prova, il file system.
  $tutti = New-Object Collections.Generic.List[string]
  if (-not $script:RadiceFornita) {
    $g = Invoke-Git $Root @('ls-files', '--', '*.pas', '*.dpr')
    if ($g.Codice -ne 0) { throw "git ls-files non riuscito: $($g.Errori)" }
    foreach ($riga in ($g.Testo -split "`n")) {
      $r = $riga.Trim()
      if ($r -ne '') { $tutti.Add($r.Replace('/', '\')) }
    }
  }
  else {
    $pila = New-Object Collections.Generic.Stack[string]
    $pila.Push('')
    while ($pila.Count -gt 0) {
      $relDir = $pila.Pop()
      $dir = if ($relDir -eq '') { $Root } else { Join-Path $Root $relDir }
      foreach ($d in [IO.Directory]::GetDirectories($dir)) {
        $nome = [IO.Path]::GetFileName($d)
        $rel = if ($relDir -eq '') { $nome } else { "$relDir\$nome" }
        if ($null -ne (Find-VoceEsclusione $rel $Esclusi)) { continue }
        $pila.Push($rel)
      }
      foreach ($f in [IO.Directory]::GetFiles($dir)) {
        if ($f.EndsWith('.pas', [StringComparison]::OrdinalIgnoreCase) -or $f.EndsWith('.dpr', [StringComparison]::OrdinalIgnoreCase)) {
          $nome = [IO.Path]::GetFileName($f)
          $tutti.Add($(if ($relDir -eq '') { $nome } else { "$relDir\$nome" }))
        }
      }
    }
  }
  $r = $tutti.ToArray()
  [Array]::Sort($r, [StringComparer]::Ordinal)
  return ,$r
}

# --- Formato delle violazioni ------------------------------------------------------------------

function Format-Violazione([string]$Rel, $V) {
  $s = '{0}({1}) {2} {3}' -f $Rel, $V.Line, $V.Rule, $V.Message
  if ($V.Procedural) { $s += ' [procedurale]' }
  if ($V.Rule -eq 'S17') { $s += ' (info)' }
  return $s
}

function Get-RegoleAttive {
  $incluse = ConvertTo-ListaRegole $Regole
  $escluse = ConvertTo-ListaRegole $Escludi
  foreach ($r in ($incluse + $escluse)) {
    if ($script:IdRegole -notcontains $r) { throw "Regola sconosciuta: $r (valide: $($script:IdRegole -join ', '))" }
  }
  $attive = if ($incluse.Count -gt 0) { $incluse } else { $script:IdRegole }
  $risultato = @($attive | Where-Object { $escluse -notcontains $_ })
  return ,$risultato
}

# Le violazioni delle regole informative non fanno fallire il controllo, salvo richiesta esplicita
function Test-ViolazioneBloccante($V) {
  if ($V.Rule -ne 'S17') { return $true }
  return ((ConvertTo-ListaRegole $Regole) -contains 'S17')
}

# --- Modo diff ---------------------------------------------------------------------------------

# Tocchi: hashtable percorso relativo -> HashSet[int] delle righe toccate, o $null se il file e' nuovo
# (tutto il file e' toccato). Leggi: scriptblock che dato il percorso relativo restituisce il testo.
function Invoke-ControlloDiff($Root, $Tocchi, [scriptblock]$Leggi, [string[]]$RegoleAttive, [string[]]$Esclusi, [string[]]$Enormi) {
  $righe = New-Object Collections.Generic.List[string]
  $bloccanti = 0
  $file = 0
  $chiavi = @($Tocchi.Keys)
  [Array]::Sort($chiavi, [StringComparer]::Ordinal)
  foreach ($rel in $chiavi) {
    if ($null -ne (Find-VoceEsclusione $rel $Esclusi)) { continue }
    $testo = & $Leggi $rel
    if ($null -eq $testo) { continue }
    $file++
    $res = [Stile.Engine]::Analyze($rel, $testo, $rel.EndsWith('.dpr', [StringComparison]::OrdinalIgnoreCase), [string[]]$RegoleAttive)
    if ($res.Failed) {
      $righe.Add("$rel(1) ERRORE analisi non riuscita: $($res.Error)")
      $bloccanti++
      continue
    }
    $tocche = $Tocchi[$rel]
    $enorme = ($res.Lines -gt $SogliaEnorme) -or ($null -ne (Find-VoceEsclusione $rel $Enormi))
    foreach ($v in $res.Violations) {
      if ($enorme -and $null -ne $tocche) {
        # unit enorme: solo le routine con almeno una riga modificata (e le righe toccate fuori da ogni routine)
        $dentro = $false
        $inQualcuna = $false
        foreach ($r in $res.Routines) {
          if ($v.Line -ge $r.First -and $v.Line -le $r.Last) {
            $inQualcuna = $true
            foreach ($l in $tocche) { if ($l -ge $r.First -and $l -le $r.Last) { $dentro = $true; break } }
            if ($dentro) { break }
          }
        }
        if (-not $dentro) {
          if ($inQualcuna -or -not $tocche.Contains($v.Line)) { continue }
        }
      }
      $righe.Add((Format-Violazione $rel $v))
      if (Test-ViolazioneBloccante $v) { $bloccanti++ }
    }
  }
  return [pscustomobject]@{ Righe = $righe; Bloccanti = $bloccanti; File = $file }
}

function ConvertFrom-DiffGit([string]$Testo) {
  # Estrae i file e le righe nuove toccate da un "git diff -U0"
  $tocchi = @{}
  $corrente = $null
  foreach ($riga in ($Testo -split "`n")) {
    $riga = $riga.TrimEnd("`r")
    if ($riga.StartsWith('+++ ')) {
      if ($riga -eq '+++ /dev/null') { $corrente = $null }
      else {
        $corrente = $riga.Substring(4)
        if ($corrente.StartsWith('b/')) { $corrente = $corrente.Substring(2) }
        $corrente = $corrente.Replace('/', '\')
        $tocchi[$corrente] = New-Object Collections.Generic.HashSet[int]
      }
      continue
    }
    if ($null -ne $corrente -and $riga.StartsWith('@@')) {
      $m = [regex]::Match($riga, '^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@')
      if ($m.Success) {
        $inizio = [int]$m.Groups[1].Value
        $conta = if ($m.Groups[2].Success) { [int]$m.Groups[2].Value } else { 1 }
        if ($conta -eq 0) { if ($inizio -ge 1) { [void]$tocchi[$corrente].Add($inizio) } }
        else { for ($l = $inizio; $l -lt $inizio + $conta; $l++) { [void]$tocchi[$corrente].Add($l) } }
      }
    }
  }
  return $tocchi
}

function Invoke-ModoDiff([string[]]$RegoleAttive) {
  $root = $script:RadiceRepository
  $esclusi = Get-ElencoEsclusi $root
  $enormi = Get-ElencoEnormi $root
  $argomenti = @('diff', '-U0', '--no-color', '--no-ext-diff', '--no-renames', '--diff-filter=ACMR')
  $lettura = 'lavoro'
  $etichetta = ''
  if ($Indice) { $argomenti += '--cached'; $lettura = 'indice'; $etichetta = 'indice' }
  elseif ($Lavoro) { $argomenti += 'HEAD'; $lettura = 'lavoro'; $etichetta = 'lavoro' }
  else {
    $spec = if ($Diff) { $Diff } else { 'HEAD~1..HEAD' }
    if ($spec -notmatch '\.\.') { $spec = "$spec..HEAD" }
    $argomenti += $spec
    $testa = ($spec -split '\.\.', 2)[1]
    if ($testa -eq '') { $testa = 'HEAD' }
    $lettura = $testa
    $etichetta = $spec
  }
  $argomenti += @('--', '*.pas', '*.dpr')
  $g = Invoke-Git $root $argomenti
  if ($g.Codice -ne 0) { Write-Host "git diff non riuscito: $($g.Errori)" -ForegroundColor Red; return 2 }
  $tocchi = ConvertFrom-DiffGit $g.Testo
  if ($Lavoro) {
    $nt = Invoke-Git $root @('ls-files', '--others', '--exclude-standard', '--', '*.pas', '*.dpr')
    foreach ($riga in ($nt.Testo -split "`n")) {
      $r = $riga.Trim()
      if ($r -ne '') { $tocchi[$r.Replace('/', '\')] = $null }
    }
  }
  # i file nuovi (--- /dev/null) hanno un solo hunk che li copre: la selezione per routine li riguarda comunque
  $leggi = {
    param($rel)
    $gitPath = $rel.Replace('\', '/')
    if ($lettura -eq 'lavoro') {
      $p = Join-Path $root $rel
      if (Test-Path -LiteralPath $p) { return [IO.File]::ReadAllText($p) }
      return $null
    }
    $oggetto = if ($lettura -eq 'indice') { ":$gitPath" } else { "${lettura}:$gitPath" }
    $s = Invoke-Git $root @('show', $oggetto)
    if ($s.Codice -ne 0) { return $null }
    return $s.Testo
  }
  $esito = Invoke-ControlloDiff $root $tocchi $leggi $RegoleAttive $esclusi $enormi
  foreach ($r in $esito.Righe) { Write-Host $r }
  $etichettaTesto = if ($etichetta -ne '') { $etichetta } else { 'diff' }
  if ($esito.Bloccanti -gt 0) {
    Write-Host ("Controllo stile ({0}): {1} file, {2} violazioni: portare a norma il codice toccato (docs\STILE.md)" -f $etichettaTesto, $esito.File, $esito.Bloccanti) -ForegroundColor Red
    return 1
  }
  Write-Host ("Controllo stile ({0}): {1} file controllati, nessuna violazione" -f $etichettaTesto, $esito.File)
  return 0
}

# --- Modo completo -----------------------------------------------------------------------------

function Invoke-AnalisiCompleta([string]$Root, [string[]]$RegoleAttive, [string[]]$Esclusi, [string[]]$Enormi) {
  $tutti = Get-FileSorgenti $Root $Esclusi
  $scelti = New-Object Collections.Generic.List[string]
  $contaEsclusi = [ordered]@{}
  foreach ($rel in $tutti) {
    $voce = Find-VoceEsclusione $rel $Esclusi
    if ($null -ne $voce) {
      if ($contaEsclusi.Contains($voce)) { $contaEsclusi[$voce]++ } else { $contaEsclusi[$voce] = 1 }
    }
    else { $scelti.Add($rel) }
  }
  $percorsi = New-Object string[] $scelti.Count
  for ($i = 0; $i -lt $scelti.Count; $i++) { $percorsi[$i] = Join-Path $Root $scelti[$i] }
  $risultati = [Stile.Engine]::AnalyzeFiles($percorsi, $scelti.ToArray(), [string[]]$RegoleAttive, $Parallelismo)
  $unita = New-Object Collections.Generic.List[object]
  for ($i = 0; $i -lt $risultati.Length; $i++) {
    $r = $risultati[$i]
    $conta = @{}
    $bloccanti = 0
    $procedurali = 0
    foreach ($v in $r.Violations) {
      if ($conta.ContainsKey($v.Rule)) { $conta[$v.Rule]++ } else { $conta[$v.Rule] = 1 }
      if ($v.Rule -ne 'S17') { $bloccanti++ }
      if ($v.Procedural) { $procedurali++ }
    }
    $enorme = ($r.Lines -gt $SogliaEnorme) -or ($null -ne (Find-VoceEsclusione $scelti[$i] $Enormi))
    $unita.Add([pscustomobject]@{
        Rel = $scelti[$i]; Righe = $r.Lines; Enorme = $enorme; Fallita = $r.Failed; Errore = $r.Error
        Conta = $conta; Bloccanti = $bloccanti; Totale = $r.Violations.Count; Violazioni = $r.Violations
      })
  }
  return [pscustomobject]@{ Unita = $unita; Esclusi = $contaEsclusi; TotaleCandidati = $tutti.Length }
}

function Write-FileTesto([string]$Percorso, [string]$Contenuto) {
  $dir = Split-Path -Parent $Percorso
  if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $testo = $Contenuto.Replace("`r`n", "`n").Replace("`n", "`r`n")
  [IO.File]::WriteAllText($Percorso, $testo, (New-Object Text.UTF8Encoding($false)))
}

function Write-RapportoCsv([string]$Percorso, $Analisi, [string[]]$RegoleAttive) {
  $sb = New-Object Text.StringBuilder
  [void]$sb.AppendLine('unita;righe;enorme;conforme;' + ($script:IdRegole -join ';') + ';totale')
  foreach ($u in $Analisi.Unita) {
    $celle = New-Object Collections.Generic.List[string]
    $celle.Add($u.Rel); $celle.Add([string]$u.Righe)
    $celle.Add($(if ($u.Enorme) { '1' } else { '0' }))
    $celle.Add($(if ($u.Bloccanti -eq 0 -and -not $u.Fallita) { '1' } else { '0' }))
    foreach ($id in $script:IdRegole) { $celle.Add($(if ($u.Conta.ContainsKey($id)) { [string]$u.Conta[$id] } else { '0' })) }
    $celle.Add([string]$u.Totale)
    [void]$sb.AppendLine(($celle -join ';'))
  }
  Write-FileTesto $Percorso $sb.ToString()
}

function Get-Cartella([string]$Rel, [int]$Livelli) {
  $parti = $Rel.Split('\')
  if ($parti.Length -le 1) { return '(radice)' }
  $n = [Math]::Min($Livelli, $parti.Length - 1)
  return ($parti[0..($n - 1)] -join '\')
}

function Write-RapportoMarkdown([string]$Percorso, $Analisi, [string[]]$RegoleAttive, [string[]]$Enormi, [double]$Secondi) {
  $unita = $Analisi.Unita.ToArray()
  $conformi = @($unita | Where-Object { $_.Bloccanti -eq 0 -and -not $_.Fallita })
  $fallite = @($unita | Where-Object { $_.Fallita })
  $enormiUnita = @($unita | Where-Object { $_.Enorme })
  $sha = ''
  if (-not $script:RadiceFornita) {
    $g = Invoke-Git $script:RadiceRepository @('rev-parse', '--short', 'HEAD')
    if ($g.Codice -eq 0) { $sha = $g.Testo.Trim() }
  }
  $md = New-Object Text.StringBuilder
  $null = $md.AppendLine('# Stato dello stile del codice')
  $null = $md.AppendLine('')
  $null = $md.AppendLine(('File generato da `Tools\Verifica\Controlla-Stile.ps1 -Completo` il {0}{1}: non si modifica a mano. Regole, modi ed eccezioni: [STILE.md](STILE.md) (issue #260).' -f (Get-Date -Format 'yyyy-MM-dd'), $(if ($sha) { " (commit di partenza $sha)" } else { '' })))
  $null = $md.AppendLine('')
  $null = $md.AppendLine('## Riepilogo')
  $null = $md.AppendLine('')
  $null = $md.AppendLine('| Voce | Valore |')
  $null = $md.AppendLine('|---|---:|')
  $perc = if ($unita.Count -gt 0) { ([string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:N1}%', (100.0 * $conformi.Count / $unita.Count))) } else { '-' }
  $totBloccanti = 0; $totInfo = 0
  foreach ($u in $unita) { $totBloccanti += $u.Bloccanti; $totInfo += ($u.Totale - $u.Bloccanti) }
  $totEsclusi = 0; foreach ($k in $Analisi.Esclusi.Keys) { $totEsclusi += $Analisi.Esclusi[$k] }
  $null = $md.AppendLine("| Unit scansionate (.pas e .dpr) | $($unita.Count) |")
  $null = $md.AppendLine("| Unit conformi (nessuna violazione, escluse le informative) | $($conformi.Count) ($perc) |")
  $null = $md.AppendLine("| Unit con violazioni | $($unita.Count - $conformi.Count - $fallite.Count) |")
  $null = $md.AppendLine("| Violazioni (escluse le informative) | $totBloccanti |")
  $null = $md.AppendLine("| Violazioni informative (S17) | $totInfo |")
  $null = $md.AppendLine("| Unit enormi (oltre $SogliaEnorme righe o in docs\StileEnormi.txt) | $($enormiUnita.Count) |")
  $null = $md.AppendLine("| Unit escluse (terze parti, docs\StileEsclusi.txt) | $totEsclusi |")
  $null = $md.AppendLine("| Unit non analizzate (errore dello strumento) | $($fallite.Count) |")
  $null = $md.AppendLine('')
  foreach ($f in $fallite) { $null = $md.AppendLine("- non analizzata: ``$($f.Rel)``: $($f.Errore)") }
  if ($fallite.Count -gt 0) { $null = $md.AppendLine('') }

  $null = $md.AppendLine('## Violazioni per regola')
  $null = $md.AppendLine('')
  $null = $md.AppendLine('| Regola | Gravita | Cosa chiede | Violazioni | Unit coinvolte | di cui procedurali |')
  $null = $md.AppendLine('|---|---|---|---:|---:|---:|')
  foreach ($regola in $script:TabellaRegole) {
    $id = $regola.Id
    $tot = 0; $nUnita = 0; $proc = 0
    foreach ($u in $unita) {
      if ($u.Conta.ContainsKey($id)) {
        $tot += $u.Conta[$id]; $nUnita++
        foreach ($v in $u.Violazioni) { if ($v.Rule -eq $id -and $v.Procedural) { $proc++ } }
      }
    }
    $attiva = $RegoleAttive -contains $id
    $procTesto = if ($id -in @('S08', 'S09', 'S10')) { [string]$proc } else { '-' }
    $null = $md.AppendLine("| $id | $($regola.Gravita) | $($regola.Testo) | $(if ($attiva) { $tot } else { 'non eseguita' }) | $nUnita | $procTesto |")
  }
  $null = $md.AppendLine('')
  $s05Intf = 0; $s05Tot = 0
  foreach ($u in $unita) { if ($u.Conta.ContainsKey('S05')) { $s05Tot += $u.Conta['S05']; if ($u.Rel -match '\.Intf\.pas$') { $s05Intf++ } } }
  $null = $md.AppendLine("Nota su S05: la regola e' applicata alla lettera (classi, record e interfacce di primo livello, escluse eccezioni, dichiarazioni anticipate, tipi annidati e unit ``*.Types``); $s05Intf unit ``*.Intf`` su $s05Tot hanno piu' interfacce e rientrano nel conteggio: se vanno ammesse, si decide qui e si aggiorna docs\STILE.md.")
  $null = $md.AppendLine('')

  $s13 = @{ classe = 0; record = 0; interfaccia = 0 }
  foreach ($u in $unita) { foreach ($v in $u.Violazioni) { if ($v.Rule -eq 'S13') { $m = [regex]::Match($v.Message, '\((classe|record|interfaccia)\)'); if ($m.Success) { $s13[$m.Groups[1].Value]++ } } } }
  $null = $md.AppendLine("Nota su S13: la regola copre i membri pubblici di classi, record e interfacce di primo livello della sezione interface; le violazioni sono $($s13['classe']) in classi, $($s13['record']) in record e $($s13['interfaccia']) in interfacce (per chiedere solo le classi si restringe la regola e si aggiorna docs\STILE.md).")
  $null = $md.AppendLine('')

  foreach ($livello in 1, 2) {
    $nomeLivello = if ($livello -eq 1) { 'primo' } else { 'secondo' }
    $null = $md.AppendLine("## Per cartella di $nomeLivello livello")
    $null = $md.AppendLine('')
    $null = $md.AppendLine('| Cartella | Unit | Conformi | Violazioni |')
    $null = $md.AppendLine('|---|---:|---:|---:|')
    $gruppi = @{}
    foreach ($u in $unita) {
      $c = Get-Cartella $u.Rel $livello
      if (-not $gruppi.ContainsKey($c)) { $gruppi[$c] = @{ N = 0; K = 0; V = 0 } }
      $gruppi[$c].N++
      if ($u.Bloccanti -eq 0 -and -not $u.Fallita) { $gruppi[$c].K++ }
      $gruppi[$c].V += $u.Bloccanti
    }
    $nomi = @($gruppi.Keys)
    [Array]::Sort($nomi, [StringComparer]::Ordinal)
    foreach ($c in $nomi) { $null = $md.AppendLine("| ``$c`` | $($gruppi[$c].N) | $($gruppi[$c].K) | $($gruppi[$c].V) |") }
    $null = $md.AppendLine('')
  }

  $null = $md.AppendLine('## Le 50 unit con piu'' violazioni')
  $null = $md.AppendLine('')
  $null = $md.AppendLine('| Unit | Righe | Violazioni | Regole principali |')
  $null = $md.AppendLine('|---|---:|---:|---|')
  $top = @($unita | Sort-Object @{ Expression = { $_.Bloccanti }; Descending = $true }, @{ Expression = { $_.Rel }; Descending = $false } | Select-Object -First 50)
  foreach ($u in $top) {
    $principali = @($u.Conta.GetEnumerator() | Where-Object { $_.Key -ne 'S17' } | Sort-Object @{ Expression = { $_.Value }; Descending = $true }, @{ Expression = { $_.Key } } | Select-Object -First 3 | ForEach-Object { "$($_.Key) x $($_.Value)" })
    $null = $md.AppendLine("| ``$($u.Rel)`` | $($u.Righe) | $($u.Bloccanti) | $($principali -join ', ') |")
  }
  $null = $md.AppendLine('')

  $null = $md.AppendLine('## Unit enormi (controllate funzione per funzione nel diff)')
  $null = $md.AppendLine('')
  $null = $md.AppendLine('| Unit | Righe | Violazioni |')
  $null = $md.AppendLine('|---|---:|---:|')
  foreach ($u in ($enormiUnita | Sort-Object @{ Expression = { $_.Righe }; Descending = $true }, @{ Expression = { $_.Rel } })) {
    $null = $md.AppendLine("| ``$($u.Rel)`` | $($u.Righe) | $($u.Bloccanti) |")
  }
  $null = $md.AppendLine('')

  $null = $md.AppendLine('## Esclusioni (terze parti, docs\StileEsclusi.txt)')
  $null = $md.AppendLine('')
  $null = $md.AppendLine('| Voce | Unit escluse |')
  $null = $md.AppendLine('|---|---:|')
  foreach ($k in $Analisi.Esclusi.Keys) { $null = $md.AppendLine("| ``$k`` | $($Analisi.Esclusi[$k]) |") }
  $null = $md.AppendLine('')

  $null = $md.AppendLine("## Unit conformi ($($conformi.Count))")
  $null = $md.AppendLine('')
  $null = $md.AppendLine('Registro delle unit senza violazioni (escluse le informative): il codice toccato di queste unit resta a norma.')
  $null = $md.AppendLine('')
  foreach ($u in $conformi) { $null = $md.AppendLine("- ``$($u.Rel)``") }
  $null = $md.AppendLine('')
  $null = $md.AppendLine(([string]::Format([Globalization.CultureInfo]::InvariantCulture, 'Tempo di esecuzione dell''analisi: {0:N1} s.', $Secondi)))
  Write-FileTesto $Percorso $md.ToString()
}

function Invoke-ModoCompleto([string[]]$RegoleAttive) {
  $cronometro = [Diagnostics.Stopwatch]::StartNew()
  $root = $Radice
  $esclusi = Get-ElencoEsclusi $root
  $enormi = Get-ElencoEnormi $root
  $analisi = Invoke-AnalisiCompleta $root $RegoleAttive $esclusi $enormi
  $secondi = $cronometro.Elapsed.TotalSeconds
  $unita = $analisi.Unita.ToArray()
  if ($Dettaglio) {
    foreach ($u in $unita) { foreach ($v in $u.Violazioni) { Write-Host (Format-Violazione $u.Rel $v) } }
  }
  if ($Campione -gt 0) {
    foreach ($id in $RegoleAttive) {
      $tutte = New-Object Collections.Generic.List[object]
      foreach ($u in $unita) { foreach ($v in $u.Violazioni) { if ($v.Rule -eq $id) { $tutte.Add([pscustomobject]@{ Rel = $u.Rel; V = $v }) } } }
      Write-Host "== $id : $($tutte.Count) violazioni, campione di $([Math]::Min($Campione, $tutte.Count))"
      $passo = [Math]::Max(1, [int][Math]::Floor($tutte.Count / [Math]::Max(1, $Campione)))
      for ($k = 0; $k -lt $tutte.Count -and $k -lt $Campione * $passo; $k += $passo) {
        $x = $tutte[$k]
        $testoRiga = (Get-Content -LiteralPath (Join-Path $root $x.Rel) -TotalCount $x.V.Line | Select-Object -Last 1)
        Write-Host (Format-Violazione $x.Rel $x.V)
        Write-Host ("      > " + "$testoRiga".Trim())
      }
    }
  }
  $cartellaCsv = $Csv
  $percorsoRapporto = $Rapporto
  if ($percorsoRapporto -eq '' -and -not $script:RadiceFornita) { $percorsoRapporto = Join-Path $root 'docs\STILE_STATO.md' }
  if ($cartellaCsv -eq '' -and -not $script:RadiceFornita) { $cartellaCsv = Join-Path $root 'logs\stile.csv' }
  if ($cartellaCsv -ne '') { Write-RapportoCsv $cartellaCsv $analisi $RegoleAttive }
  if ($percorsoRapporto -ne '') { Write-RapportoMarkdown $percorsoRapporto $analisi $RegoleAttive $enormi $secondi }
  $conformi = @($unita | Where-Object { $_.Bloccanti -eq 0 -and -not $_.Fallita }).Count
  $totali = @{}
  foreach ($u in $unita) { foreach ($k in $u.Conta.Keys) { if ($totali.ContainsKey($k)) { $totali[$k] += $u.Conta[$k] } else { $totali[$k] = $u.Conta[$k] } } }
  Write-Host ("Controllo stile (completo): {0} unit, {1} conformi, {2} escluse, {3:N1} s" -f $unita.Count, $conformi, ($analisi.TotaleCandidati - $unita.Count), $secondi)
  foreach ($id in $RegoleAttive) { Write-Host ("  {0}: {1}" -f $id, $(if ($totali.ContainsKey($id)) { $totali[$id] } else { 0 })) }
  $bloccanti = 0
  foreach ($u in $unita) {
    foreach ($v in $u.Violazioni) { if (Test-ViolazioneBloccante $v) { $bloccanti++ } }
    if ($u.Fallita) { $bloccanti++; Write-Host "non analizzata: $($u.Rel): $($u.Errore)" -ForegroundColor Red }
  }
  if ($bloccanti -gt 0) { return 1 }
  return 0
}

# --- Modo prova --------------------------------------------------------------------------------

function Get-TocchiNoIndex([string]$Prima, [string]$Dopo) {
  # Confronto tra due alberi senza repository: git diff --no-index su ogni file
  $tocchi = @{}
  $radiceDopo = (Resolve-Path $Dopo).Path
  foreach ($f in (Get-ChildItem -LiteralPath $radiceDopo -Recurse -File | Where-Object { $_.Extension -in '.pas', '.dpr' })) {
    $rel = $f.FullName.Substring($radiceDopo.Length + 1)
    $vecchio = Join-Path $Prima $rel
    if (-not (Test-Path -LiteralPath $vecchio)) { $tocchi[$rel] = $null; continue }
    $g = Invoke-Git $radiceDopo @('diff', '--no-index', '-U0', '--no-color', '--', $vecchio, $f.FullName)
    $set = New-Object Collections.Generic.HashSet[int]
    foreach ($riga in ($g.Testo -split "`n")) {
      $m = [regex]::Match($riga, '^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@')
      if (-not $m.Success) { continue }
      $inizio = [int]$m.Groups[1].Value
      $conta = if ($m.Groups[2].Success) { [int]$m.Groups[2].Value } else { 1 }
      if ($conta -eq 0) { if ($inizio -ge 1) { [void]$set.Add($inizio) } }
      else { for ($l = $inizio; $l -lt $inizio + $conta; $l++) { [void]$set.Add($l) } }
    }
    if ($set.Count -gt 0) { $tocchi[$rel] = $set }
  }
  return $tocchi
}

function Invoke-ModoProva {
  $cartellaCasi = Join-Path $script:RadiceRepository 'Tests\Data\Stile'
  $casi = @(Get-ChildItem -LiteralPath $cartellaCasi -Directory | Sort-Object Name)
  if ($Caso -ne '') { $casi = @($casi | Where-Object { $_.Name -eq $Caso }) }
  if ($casi.Count -eq 0) { Write-Host 'Nessun caso di prova trovato in Tests\Data\Stile' -ForegroundColor Red; return 1 }
  $riusciti = 0; $falliti = 0
  foreach ($c in $casi) {
    $atteso = Import-PowerShellDataFile -Path (Join-Path $c.FullName 'Atteso.psd1')
    $radiceCaso = Join-Path $c.FullName 'Radice'
    $prima = Join-Path $c.FullName 'Prima'
    $script:RadiceFornita = $true
    $script:Prova_Regole = $atteso.Regole
    $script:Prova_Escludi = $atteso.Escludi
    $script:SogliaProva = if ($atteso.ContainsKey('Soglia')) { [int]$atteso.Soglia } else { 3000 }
    $uscita = New-Object Collections.Generic.List[string]
    $codice = 0
    try {
      $Regole = $atteso.Regole
      $Escludi = $atteso.Escludi
      $SogliaEnorme = $script:SogliaProva
      $attive = Get-RegoleAttive
      $esclusi = Get-ElencoEsclusi $radiceCaso
      $enormi = Get-ElencoEnormi $radiceCaso
      if (Test-Path -LiteralPath $prima) {
        $tocchi = Get-TocchiNoIndex $prima $radiceCaso
        $leggi = { param($rel) $p = Join-Path $radiceCaso $rel; if (Test-Path -LiteralPath $p) { [IO.File]::ReadAllText($p) } else { $null } }
        $esito = Invoke-ControlloDiff $radiceCaso $tocchi $leggi $attive $esclusi $enormi
        foreach ($r in $esito.Righe) { $uscita.Add($r) }
        $codice = if ($esito.Bloccanti -gt 0) { 1 } else { 0 }
      }
      else {
        $analisi = Invoke-AnalisiCompleta $radiceCaso $attive $esclusi $enormi
        $bloccanti = 0
        foreach ($u in $analisi.Unita) {
          if ($u.Fallita) { $uscita.Add("$($u.Rel)(1) ERRORE $($u.Errore)"); $bloccanti++ }
          foreach ($v in $u.Violazioni) { $uscita.Add((Format-Violazione $u.Rel $v)); if (Test-ViolazioneBloccante $v) { $bloccanti++ } }
        }
        $uscita.Add("unita: $($analisi.Unita.ToArray().Count)")
        $codice = if ($bloccanti -gt 0) { 1 } else { 0 }
      }
    }
    catch {
      $uscita.Add("ECCEZIONE: $($_.Exception.Message)")
      $codice = 2
    }
    $testo = ($uscita -join "`n")
    $errori = New-Object Collections.Generic.List[string]
    if ($codice -ne $atteso.Uscita) { $errori.Add("codice di uscita $codice invece di $($atteso.Uscita)") }
    foreach ($s in @($atteso.Contiene)) { if ($s -and -not $testo.Contains($s)) { $errori.Add("manca: $s") } }
    foreach ($s in @($atteso.NonContiene)) { if ($s -and $testo.Contains($s)) { $errori.Add("c'e' ma non doveva: $s") } }
    if ($atteso.ContainsKey('Conta')) {
      foreach ($id in $atteso.Conta.Keys) {
        $n = @($uscita | Where-Object { $_ -match "^\S+\(\d+\) $id " }).Count
        if ($n -ne [int]$atteso.Conta[$id]) { $errori.Add("$id : $n violazioni invece di $($atteso.Conta[$id])") }
      }
    }
    if ($errori.Count -eq 0) { $riusciti++; Write-Host ("  ok      {0} (uscita {1})" -f $c.Name, $codice) }
    else {
      $falliti++
      Write-Host ("  FALLITO {0}" -f $c.Name) -ForegroundColor Red
      foreach ($e in $errori) { Write-Host "          $e" -ForegroundColor Red }
      Write-Host '          --- output ---'
      foreach ($r in $uscita) { Write-Host "          $r" }
    }
  }
  Write-Host ("Casi di prova: {0}; riusciti: {1}; falliti: {2}" -f $casi.Count, $riusciti, $falliti)
  if ($falliti -gt 0) { return 1 }
  return 0
}

# --- Avvio -------------------------------------------------------------------------------------

try {
  if ($Prova) { $esito = @(Invoke-ModoProva); exit [int]$esito[$esito.Count - 1] }
  $attive = Get-RegoleAttive
  if ($Completo) { $esito = @(Invoke-ModoCompleto $attive); exit [int]$esito[$esito.Count - 1] }
  $esito = @(Invoke-ModoDiff $attive)
  exit [int]$esito[$esito.Count - 1]
}
catch {
  Write-Host ("Controlla-Stile: " + $_.Exception.Message) -ForegroundColor Red
  Write-Verbose ($_.InvocationInfo.PositionMessage + "`n" + $_.ScriptStackTrace)
  exit 2
}
