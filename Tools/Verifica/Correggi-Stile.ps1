<#
Issue #261 (figlia di #260): correzioni MECCANICHE e sicure dello stile, regole di Controlla-Stile.ps1.

  S02  intestazione di licenza {****...} (messa in testa all'unit; se l'unit ha gia' un'altra
       intestazione di licenza o di copyright non si tocca e si segnala)
  S04  direttive {$IFDEF/IFNDEF/ELSE/ENDIF/IF/IFEND/ELSEIF/IFOPT} a colonna 0
  S11  "except end" vuoto: NON si corregge (decide l'autore cosa fare dell'errore), si segnala
  S12  begin su riga propria (then/do/else/: begin, end else begin, metodi anonimi su una riga)
  S15  TAB: fuori dalle stringhe, 2 spazi nell'indentazione e 1 spazio altrove

Cambiano solo spazi, fine riga e (S02) il commento in testa: BOM, terminatori di riga, encoding (i byte
passano 1 a 1) e spazi finali delle altre righe restano. Dopo ogni file si prova che il testo, tolti gli
spazi, e' identico a prima (a parte l'intestazione S02): se non lo e', il file non si scrive.
I casi che non si possono riscrivere in modo sicuro NON si indovinano: restano e sono elencati.

Uso:
  Tools\Verifica\Correggi-Stile.ps1 -Cartella Tests -Prova                 # a secco: cosa cambierebbe
  Tools\Verifica\Correggi-Stile.ps1 -Cartella Tests\Source -Regole S12,S04  # scrive
  Tools\Verifica\Correggi-Stile.ps1 -Autotest                              # casi di Tests\Data\CorreggiStile

Opzioni: -Cartella (relativa alla radice, predefinita Tests), -Regole (predefinite S02,S04,S11,S12,S15),
-Prova (non scrive), -Radice, -Elenco (stampa ogni file toccato), -Autotest, -Caso <nome>.
Non si scandiscono Data, __history, Win32, Win64, bin, dcu, .claude e le voci di docs\StileEsclusi.txt.
Uscita: 0 se va tutto bene, 1 se un file ha dato errore o un autotest fallisce.
#>
[CmdletBinding()]
param(
  [string]$Cartella = 'Tests',
  [string[]]$Regole = @('S02', 'S04', 'S11', 'S12', 'S15'),
  [switch]$Prova,
  [string]$Radice,
  [switch]$Elenco,
  [switch]$Autotest,
  [string]$Caso,
  [string[]]$Filtro
)

$ErrorActionPreference = 'Stop'
if (-not $Radice) { $Radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }
$Regole = @($Regole | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToUpperInvariant() } | Where-Object { $_ })

$codice = @'
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;

public class StileFixResult
{
  public byte[] Bytes;
  public bool Changed;
  public Dictionary<string, int> Counts = new Dictionary<string, int>();
  public List<string> Notes = new List<string>();
  public void Add(string rule)
  {
    int v;
    Counts.TryGetValue(rule, out v);
    Counts[rule] = v + 1;
  }
}

public static class StileFixer
{
  static readonly Encoding Latin1 = Encoding.GetEncoding(28591);
  static readonly Regex BeginRx = new Regex(@"(?<![\w.&])begin(?!\w)", RegexOptions.IgnoreCase);
  static readonly Regex LicenseRx = new Regex(@"^\s*\{\*{10,}");
  static readonly Regex ThirdPartyRx = new Regex(@"copyright|licen[sc]e|\(c\)|\xA9", RegexOptions.IgnoreCase);
  static readonly string[] Directives = { "IFDEF", "IFNDEF", "ELSE", "ENDIF", "IF", "IFEND", "ELSEIF", "IFOPT" };

  class Lexed
  {
    public char[] M;
    public byte[] Kind; // 0 codice, 1 commento, 2 stringa
    public List<int> DirPos = new List<int>();
    public List<string> DirName = new List<string>();
  }

  static void Blank(Lexed lx, string t, int from, int to, byte kind)
  {
    for (int i = from; i < to && i < t.Length; i++)
    {
      lx.Kind[i] = kind;
      if (t[i] != '\r' && t[i] != '\n') lx.M[i] = ' ';
    }
  }

  static Lexed Lex(string t)
  {
    Lexed lx = new Lexed();
    int n = t.Length;
    lx.M = t.ToCharArray();
    lx.Kind = new byte[n];
    int i = 0;
    while (i < n)
    {
      char c = t[i];
      if (c == '\'')
      {
        int j = i + 1;
        while (j < n)
        {
          if (t[j] == '\'')
          {
            if (j + 1 < n && t[j + 1] == '\'') { j += 2; continue; }
            break;
          }
          if (t[j] == '\n' || t[j] == '\r') break;
          j++;
        }
        int e = (j < n && t[j] == '\'') ? j + 1 : j;
        Blank(lx, t, i, e, 2);
        i = e;
        continue;
      }
      if (c == '/' && i + 1 < n && t[i + 1] == '/')
      {
        int j = i;
        while (j < n && t[j] != '\n' && t[j] != '\r') j++;
        Blank(lx, t, i, j, 1);
        i = j;
        continue;
      }
      if (c == '{')
      {
        int j = t.IndexOf('}', i + 1);
        int e = j < 0 ? n : j + 1;
        if (i + 1 < n && t[i + 1] == '$')
        {
          int k = i + 2;
          while (k < n && char.IsLetter(t[k])) k++;
          lx.DirPos.Add(i);
          lx.DirName.Add(t.Substring(i + 2, k - i - 2).ToUpperInvariant());
        }
        Blank(lx, t, i, e, 1);
        i = e;
        continue;
      }
      if (c == '(' && i + 1 < n && t[i + 1] == '*')
      {
        int j = t.IndexOf("*)", i + 2, StringComparison.Ordinal);
        int e = j < 0 ? n : j + 2;
        Blank(lx, t, i, e, 1);
        i = e;
        continue;
      }
      i++;
    }
    return lx;
  }

  static void SplitLines(string t, List<string> lines, List<string> eols)
  {
    int i = 0, n = t.Length, s = 0;
    while (i < n)
    {
      char c = t[i];
      if (c == '\r' || c == '\n')
      {
        int e = i;
        string eol;
        if (c == '\r' && i + 1 < n && t[i + 1] == '\n') { eol = "\r\n"; i += 2; }
        else { eol = c.ToString(); i++; }
        lines.Add(t.Substring(s, e - s));
        eols.Add(eol);
        s = i;
      }
      else i++;
    }
    if (s < n) { lines.Add(t.Substring(s)); eols.Add(""); }
  }

  static bool Has(string[] rules, string r)
  {
    for (int i = 0; i < rules.Length; i++) if (rules[i] == r) return true;
    return false;
  }

  static readonly char[] Ws = { ' ', '\t', '\r', '\n' };

  static string Strip(string s)
  {
    return Regex.Replace(s, "[ \t\r\n]+", "");
  }

  public static StileFixResult Fix(byte[] input, string name, string[] rules)
  {
    StileFixResult r = new StileFixResult();
    string text = Latin1.GetString(input);
    string bom = "";
    if (text.Length >= 3 && text[0] == (char)0xEF && text[1] == (char)0xBB && text[2] == (char)0xBF)
    {
      bom = text.Substring(0, 3);
      text = text.Substring(3);
    }
    string original = text;
    string eol = text.IndexOf("\r\n", StringComparison.Ordinal) >= 0 ? "\r\n" : (text.IndexOf('\n') >= 0 ? "\n" : "\r\n");
    bool isDpr = name.EndsWith(".dpr", StringComparison.OrdinalIgnoreCase);
    if (Has(rules, "S15")) text = FixTabs(text, r, name);
    if (Has(rules, "S04")) text = FixDirectives(text, r, eol);
    if (Has(rules, "S12")) text = FixBegin(text, r, name, eol);
    string header = "";
    if (Has(rules, "S02") && !isDpr) text = FixHeader(text, r, name, eol, out header);
    if (Has(rules, "S11")) NoteExceptEnd(text, r, name);
    string rest = text.Substring(header.Length);
    if (Strip(rest) != Strip(original))
    {
      r.Notes.Add(name + ": ERRORE interno, il testo senza spazi non coincide: file non scritto");
      r.Bytes = input;
      r.Changed = false;
      r.Counts.Clear();
      return r;
    }
    r.Changed = text != original;
    r.Bytes = r.Changed ? Latin1.GetBytes(bom + text) : input;
    return r;
  }

  // ---- S15 ---------------------------------------------------------------

  static string FixTabs(string t, StileFixResult r, string name)
  {
    if (t.IndexOf('\t') < 0) return t;
    Lexed lx = Lex(t);
    StringBuilder sb = new StringBuilder(t.Length + 64);
    bool lead = true;
    int line = 1;
    for (int i = 0; i < t.Length; i++)
    {
      char c = t[i];
      if (c == '\t')
      {
        if (lx.Kind[i] == 2)
        {
          r.Notes.Add(name + "(" + line + ") S15 TAB dentro una stringa: non toccato");
          sb.Append(c);
        }
        else
        {
          sb.Append(lead ? "  " : " ");
          r.Add("S15");
        }
        continue;
      }
      if (c == '\n') { lead = true; line++; }
      else if (c != ' ' && c != '\r') lead = false;
      sb.Append(c);
    }
    return sb.ToString();
  }

  // ---- S04 ---------------------------------------------------------------

  struct Edit { public int Pos; public int Len; public string Text; }

  static string FixDirectives(string t, StileFixResult r, string eol)
  {
    Lexed lx = Lex(t);
    List<Edit> edits = new List<Edit>();
    for (int k = 0; k < lx.DirPos.Count; k++)
    {
      if (Array.IndexOf(Directives, lx.DirName[k]) < 0) continue;
      int pos = lx.DirPos[k];
      int ls = pos == 0 ? 0 : t.LastIndexOf('\n', pos - 1) + 1;
      int col = pos - ls;
      if (col == 0) continue;
      string prefix = t.Substring(ls, col);
      Edit e = new Edit();
      if (prefix.Trim(' ', '\t').Length == 0)
      {
        e.Pos = ls; e.Len = col; e.Text = "";
      }
      else
      {
        int cut = prefix.TrimEnd(' ', '\t').Length;
        e.Pos = ls + cut; e.Len = col - cut; e.Text = eol;
      }
      edits.Add(e);
      r.Add("S04");
    }
    if (edits.Count == 0) return t;
    StringBuilder sb = new StringBuilder(t);
    for (int i = edits.Count - 1; i >= 0; i--)
    {
      sb.Remove(edits[i].Pos, edits[i].Len);
      sb.Insert(edits[i].Pos, edits[i].Text);
    }
    return sb.ToString();
  }

  // ---- S11 ---------------------------------------------------------------

  static void NoteExceptEnd(string t, StileFixResult r, string name)
  {
    Lexed lx = Lex(t);
    string m = new string(lx.M);
    foreach (Match x in Regex.Matches(m, @"\bexcept\s+end\b", RegexOptions.IgnoreCase))
    {
      int line = 1;
      for (int i = 0; i < x.Index; i++) if (m[i] == '\n') line++;
      r.Notes.Add(name + "(" + line + ") S11 non corretto: decide l'autore cosa fare dell'errore");
    }
  }

  // ---- S02 ---------------------------------------------------------------

  static string HeaderLine(string inner)
  {
    return "{" + inner.PadRight(78) + "}";
  }

  static string FixHeader(string t, StileFixResult r, string name, string eol, out string header)
  {
    header = "";
    List<string> L = new List<string>();
    List<string> E = new List<string>();
    SplitLines(t, L, E);
    for (int i = 0; i < L.Count && i < 5; i++)
      if (LicenseRx.IsMatch(L[i])) return t;
    Lexed lx = Lex(t);
    string m = new string(lx.M);
    Match first = Regex.Match(m, @"^\s*([A-Za-z_]\w*)");
    if (first.Success)
    {
      string w = first.Groups[1].Value.ToLowerInvariant();
      if (w == "program" || w == "library") return t;
    }
    for (int i = 0; i < L.Count && i < 40; i++)
      if (ThirdPartyRx.IsMatch(L[i]))
      {
        r.Notes.Add(name + "(" + (i + 1) + ") S02 ha gia' un'altra intestazione di licenza o copyright: non toccata");
        return t;
      }
    Match um = Regex.Match(m, @"\bunit\s+([\w.]+)", RegexOptions.IgnoreCase);
    string unitName = um.Success ? um.Groups[1].Value : System.IO.Path.GetFileNameWithoutExtension(name);
    string desc;
    if (unitName.StartsWith("DelphiDoom.Tests.", StringComparison.Ordinal))
      desc = "DelphiDoom: tests of " + unitName.Substring("DelphiDoom.Tests.".Length);
    else
      desc = "DelphiDoom: " + unitName;
    string stars = new string('*', 78);
    StringBuilder sb = new StringBuilder();
    sb.Append("{" + stars + "}" + eol);
    sb.Append(HeaderLine("") + eol);
    sb.Append(HeaderLine("  " + desc) + eol);
    sb.Append(HeaderLine("") + eol);
    sb.Append(HeaderLine("  Licensed under the GNU General Public License, version 2 or later") + eol);
    sb.Append(HeaderLine("") + eol);
    sb.Append("{" + stars + "}" + eol);
    header = sb.ToString();
    r.Add("S02");
    return header + t;
  }

  // ---- S12 ---------------------------------------------------------------

  static string Indent(string raw)
  {
    int i = 0;
    while (i < raw.Length && (raw[i] == ' ' || raw[i] == '\t')) i++;
    return raw.Substring(0, i);
  }

  static string FirstWord(string m)
  {
    Match x = Regex.Match(m, @"^\s*([A-Za-z_]\w*)");
    return x.Success ? x.Groups[1].Value.ToLowerInvariant() : "";
  }

  static int Balance(string m)
  {
    int b = 0;
    foreach (char c in m)
    {
      if (c == '(' || c == '[') b++;
      else if (c == ')' || c == ']') b--;
    }
    return b;
  }

  static bool IsControlWord(string w)
  {
    return w == "if" || w == "for" || w == "while" || w == "with" || w == "else" || w == "on";
  }

  static readonly Regex TerminatorRx = new Regex(@"(;|:|\b(begin|then|else|do|try|finally|except|of|repeat|end))$", RegexOptions.IgnoreCase);

  static int FindStatementStart(List<string> M, int i)
  {
    int s = i;
    while (s > 0)
    {
      int p = s - 1;
      while (p >= 0 && M[p].Trim(Ws).Length == 0) p--;
      if (p < 0) break;
      string pm = M[p].TrimEnd(Ws);
      if (TerminatorRx.IsMatch(pm)) break;
      s = p;
    }
    return s;
  }

  static bool ParseBody(string post, string mpost, List<string> stmts, out string suffix, out string why)
  {
    suffix = null;
    why = null;
    int depth = 0, start = 0, k = 0, n = mpost.Length;
    while (k < n)
    {
      char c = mpost[k];
      if (c == '(' || c == '[') depth++;
      else if (c == ')' || c == ']')
      {
        depth--;
        if (depth < 0) { why = "parentesi non bilanciata"; return false; }
      }
      else if (c == ';' && depth == 0)
      {
        string s = post.Substring(start, k + 1 - start).Trim(Ws);
        if (s != ";") stmts.Add(s);
        start = k + 1;
      }
      else if (char.IsLetter(c) || c == '_')
      {
        int e = k;
        while (e < n && (char.IsLetterOrDigit(mpost[e]) || mpost[e] == '_')) e++;
        string w = mpost.Substring(k, e - k).ToLowerInvariant();
        if (w == "begin" || w == "case" || w == "try" || w == "repeat" || w == "record" || w == "asm" ||
          w == "function" || w == "procedure")
        {
          why = "costrutto annidato (" + w + ")";
          return false;
        }
        if (w == "end")
        {
          if (depth != 0) { why = "end dentro parentesi"; return false; }
          string last = post.Substring(start, k - start).Trim(Ws);
          if (last.Length > 0) stmts.Add(last);
          string msuf = mpost.Substring(e);
          bool pure = Regex.IsMatch(msuf, @"^[\s;,)\].]*$");
          bool args = Regex.IsMatch(msuf, @"^\s*[,)\]]") &&
            !Regex.IsMatch(msuf, @"\b(begin|end|case|try|repeat|record|asm|else|function|procedure|until|finally|except)\b", RegexOptions.IgnoreCase);
          if (!pure && !args)
          {
            why = "dopo end c'e' altro codice";
            return false;
          }
          suffix = post.Substring(e);
          return true;
        }
        k = e;
        continue;
      }
      k++;
    }
    why = "end non trovato sulla stessa riga";
    return false;
  }

  static string FixBegin(string text, StileFixResult r, string name, string eolDefault)
  {
    Lexed lx = Lex(text);
    List<string> L = new List<string>();
    List<string> E = new List<string>();
    SplitLines(text, L, E);
    List<string> M = new List<string>();
    List<string> ME = new List<string>();
    SplitLines(new string(lx.M), M, ME);
    StringBuilder sb = new StringBuilder(text.Length + 1024);
    bool any = false;
    for (int i = 0; i < L.Count; i++)
    {
      string raw = L[i];
      string ms = M[i];
      string eol = E[i].Length == 0 ? eolDefault : E[i];
      MatchCollection mc = BeginRx.Matches(ms);
      List<string> result = null;
      int skip = 0;
      if (mc.Count > 0 && BeginRx.Replace(ms, "").Trim(Ws).Length > 0)
      {
        string why;
        result = Transform(raw, ms, i, L, M, mc, out why);
        if (result == null && why != null && why.StartsWith("end non trovato", StringComparison.Ordinal))
        {
          // the body goes on over the next lines: try to join up to 4 lines
          string jr = raw, jm = ms;
          for (int j = i + 1; j < L.Count && j <= i + 4 && result == null; j++)
          {
            if (L[j].IndexOf("{$", StringComparison.Ordinal) >= 0) break;
            jr = jr + E[j - 1] + L[j];
            jm = jm + ME[j - 1] + M[j];
            string why2;
            List<string> res2 = Transform(jr, jm, i, L, M, BeginRx.Matches(jm), out why2);
            if (res2 != null)
            {
              result = res2;
              skip = j - i;
            }
          }
        }
        if (result == null)
          r.Notes.Add(name + "(" + (i + 1) + ") S12 non corretto: " + why);
        else
        {
          r.Add("S12");
          any = true;
        }
      }
      if (result == null)
      {
        sb.Append(raw);
        sb.Append(E[i]);
      }
      else
      {
        for (int k = 0; k < result.Count; k++)
        {
          sb.Append(result[k]);
          sb.Append(k == result.Count - 1 ? E[i + skip] : eol);
        }
        i += skip;
      }
    }
    return any ? sb.ToString() : text;
  }

  static List<string> Transform(string raw, string ms, int i, List<string> L, List<string> M,
    MatchCollection mc, out string why)
  {
    why = null;
    if (mc.Count > 1) { why = "piu' begin sulla stessa riga"; return null; }
    if (raw.IndexOf("{$", StringComparison.Ordinal) >= 0) { why = "direttiva di compilazione sulla riga"; return null; }
    int pos = mc[0].Index;
    string pre = raw.Substring(0, pos);
    string post = raw.Substring(pos + 5);
    string mpre = ms.Substring(0, pos);
    string mpost = ms.Substring(pos + 5);
    bool preBlank = mpre.Trim(Ws).Length == 0;
    bool postBlank = mpost.Trim(Ws).Length == 0;
    string lead = Indent(raw);
    List<string> lines = new List<string>();
    string bi;

    if (preBlank)
    {
      bi = lead;
    }
    else
    {
      string pt = pre.TrimEnd(Ws);
      string mpt = mpre.TrimEnd(Ws);
      Match me = Regex.Match(mpt, @"^\s*end\s+(else\b.*)$", RegexOptions.IgnoreCase | RegexOptions.Singleline);
      if (me.Success)
      {
        int idx = me.Groups[1].Index;
        lines.Add(lead + "end");
        lines.Add(lead + pt.Substring(idx).TrimEnd(Ws));
        mpt = mpt.Substring(idx);
        bi = lead;
      }
      else
      {
        lines.Add(pt);
        string t2 = mpt.Trim(Ws);
        int bal = Balance(t2);
        bool ctl = Regex.IsMatch(t2, @"\b(then|do|else)$", RegexOptions.IgnoreCase);
        bool hasRoutine = Regex.IsMatch(t2, @"\b(function|procedure)\b", RegexOptions.IgnoreCase);
        bool inCall = hasRoutine && bal > 0 && !ctl;
        bool label = !ctl && !inCall && t2.EndsWith(":", StringComparison.Ordinal);
        bool semi = !ctl && !inCall && !label && t2.EndsWith(";", StringComparison.Ordinal);
        bool anon = inCall || (!ctl && !label && !semi && hasRoutine);
        if (anon)
        {
          string fw = FirstWord(t2);
          bi = (postBlank || fw == "function" || fw == "procedure") ? lead : lead + "  ";
          // anonymous method with a var section: the section goes on its own line before begin
          Match vm = Regex.Match(mpt, @"^(.*?\b(?:function|procedure)\b[^;]*?)\s+(var\s.*)$", RegexOptions.IgnoreCase | RegexOptions.Singleline);
          if (vm.Success)
          {
            lines.Clear();
            lines.Add(pt.Substring(0, vm.Groups[1].Length));
            lines.Add(bi + pt.Substring(vm.Groups[2].Index).TrimEnd(Ws));
          }
        }
        else if (ctl)
        {
          if (bal > 0) { why = "parentesi aperta prima di begin"; return null; }
          if (bal == 0 && IsControlWord(FirstWord(t2))) bi = lead;
          else
          {
            int st = FindStatementStart(M, i);
            if (st != i && IsControlWord(FirstWord(M[st]))) bi = Indent(L[st]);
            else { why = "istruzione su piu' righe di cui non si trova l'inizio"; return null; }
          }
        }
        else if (label)
        {
          if (bal != 0 || Regex.IsMatch(t2, @"\b(then|do|else|if|for|while)\b", RegexOptions.IgnoreCase))
          { why = "etichetta con altro codice"; return null; }
          bi = postBlank ? lead : lead + "  ";
        }
        else if (semi)
        {
          if (bal != 0) { why = "parentesi non bilanciate prima di begin"; return null; }
          bi = lead;
        }
        else { why = "prefisso di begin non riconosciuto"; return null; }
      }
    }

    if (postBlank)
    {
      lines.Add(bi + "begin" + post);
      return lines;
    }
    List<string> stmts = new List<string>();
    string suffix;
    if (!ParseBody(post, mpost, stmts, out suffix, out why)) return null;
    lines.Add(bi + "begin");
    foreach (string s in stmts)
    {
      // a statement joined from several lines: its continuation lines go 4 columns in from begin
      string[] parts = s.Split('\n');
      for (int q = 0; q < parts.Length; q++)
      {
        string part = parts[q].TrimEnd('\r');
        lines.Add(q == 0 ? bi + "  " + part : bi + "    " + part.TrimStart(Ws));
      }
    }
    lines.Add(bi + "end" + suffix);
    return lines;
  }
}
'@

Add-Type -TypeDefinition $codice -Language CSharp

function Get-Esclusi {
  $voci = @()
  $f = Join-Path $Radice 'docs\StileEsclusi.txt'
  if (Test-Path -LiteralPath $f) {
    foreach ($riga in Get-Content -LiteralPath $f) {
      $v = $riga.Trim()
      if ($v -and -not $v.StartsWith('#') -and -not $v.StartsWith('**')) { $voci += $v.TrimEnd('\') }
    }
  }
  return $voci
}

if ($Autotest) {
  $base = Join-Path $Radice 'Tests\Data\CorreggiStile'
  $falliti = 0
  $totale = 0
  foreach ($dir in Get-ChildItem -LiteralPath $base -Directory | Sort-Object Name) {
    if ($Caso -and $dir.Name -ne $Caso) { continue }
    $prima = Get-ChildItem -LiteralPath $dir.FullName -Filter 'Prima.*.txt' | Select-Object -First 1
    $atteso = Get-ChildItem -LiteralPath $dir.FullName -Filter 'Atteso.*.txt' | Select-Object -First 1
    if (-not $prima -or -not $atteso) { Write-Host "SALTATO $($dir.Name): mancano Prima/Atteso"; continue }
    $nome = $prima.Name.Substring(6, $prima.Name.Length - 6 - 4)   # Prima.pas.txt -> pas
    $nome = 'Caso.' + $nome
    $reg = $Regole
    $fr = Join-Path $dir.FullName 'Regole.txt'
    if (Test-Path -LiteralPath $fr) { $reg = @((Get-Content -LiteralPath $fr -Raw) -split '[,\s]+' | Where-Object { $_ }) }
    $totale++
    $in = [IO.File]::ReadAllBytes($prima.FullName)
    $exp = [IO.File]::ReadAllBytes($atteso.FullName)
    $res = [StileFixer]::Fix($in, $nome, [string[]]$reg)
    $ok = ([Convert]::ToBase64String($res.Bytes) -eq [Convert]::ToBase64String($exp))
    $res2 = [StileFixer]::Fix($res.Bytes, $nome, [string[]]$reg)
    $idem = (-not $res2.Changed)
    $fn = Join-Path $dir.FullName 'Note.txt'
    $noteOk = $true
    if (Test-Path -LiteralPath $fn) {
      $attese = @(Get-Content -LiteralPath $fn | Where-Object { $_ })
      $viste = @($res.Notes | ForEach-Object { $_ })
      foreach ($a in $attese) { if (-not ($viste | Where-Object { $_ -like "*$a*" })) { $noteOk = $false } }
    }
    if ($ok -and $idem -and $noteOk) { Write-Host "ok      $($dir.Name)" }
    else {
      $falliti++
      Write-Host "FALLITO $($dir.Name) (uguale all'atteso: $ok, idempotente: $idem, note: $noteOk)"
      if (-not $ok) {
        $l = [Text.Encoding]::GetEncoding(28591)
        Write-Host '--- ottenuto'; Write-Host $l.GetString($res.Bytes).Replace("`r", '<CR>')
        Write-Host '--- atteso'; Write-Host $l.GetString($exp).Replace("`r", '<CR>')
      }
      $res.Notes | ForEach-Object { Write-Host "  nota: $_" }
    }
  }
  Write-Host "Autotest: $totale casi, $falliti falliti"
  if ($falliti -gt 0) { exit 1 }
  exit 0
}

$cartellaAssoluta = Join-Path $Radice $Cartella
if (-not (Test-Path -LiteralPath $cartellaAssoluta)) { Write-Error "Cartella inesistente: $cartellaAssoluta"; exit 2 }
$esclusi = Get-Esclusi
$saltate = '\Data\', '\__history\', '\Win32\', '\Win64\', '\bin\', '\dcu\', '\.claude\'
$totali = @{}
$note = New-Object System.Collections.Generic.List[string]
$errori = 0
$file = 0
$toccati = 0
$prefissoRadice = $Radice.TrimEnd('\') + '\'

foreach ($f in Get-ChildItem -LiteralPath $cartellaAssoluta -Recurse -File | Where-Object { $_.Extension -ieq '.pas' -or $_.Extension -ieq '.dpr' }) {
  $rel = $f.FullName.Substring($prefissoRadice.Length)
  $pathCheck = '\' + $rel
  $salta = $false
  foreach ($s in $saltate) { if ($pathCheck.Contains($s)) { $salta = $true; break } }
  if (-not $salta) {
    foreach ($e in $esclusi) { if ($rel -eq $e -or $rel.StartsWith($e + '\')) { $salta = $true; break } }
  }
  if ($Filtro) { $ok = $false; foreach ($p in $Filtro) { if ($f.Name -like $p) { $ok = $true } }; if (-not $ok) { continue } }
  if ($salta) { continue }
  $file++
  try {
    $in = [IO.File]::ReadAllBytes($f.FullName)
    $res = [StileFixer]::Fix($in, $rel, [string[]]$Regole)
  }
  catch {
    $errori++
    $note.Add("$rel : ERRORE $($_.Exception.Message)")
    continue
  }
  foreach ($n in $res.Notes) { $note.Add($n) }
  if ($res.Changed) {
    $toccati++
    foreach ($k in $res.Counts.Keys) { $totali[$k] = [int]$totali[$k] + $res.Counts[$k] }
    if ($Elenco) { Write-Host ("{0}  {1}" -f $rel, (($res.Counts.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' ')) }
    if (-not $Prova) { [IO.File]::WriteAllBytes($f.FullName, $res.Bytes) }
  }
}

$modo = if ($Prova) { 'A SECCO (nessun file scritto)' } else { 'SCRITTO' }
Write-Host "Correggi-Stile [$modo] cartella=$Cartella regole=$($Regole -join ',')"
Write-Host "File esaminati: $file, modificati: $toccati, errori: $errori"
foreach ($k in ($totali.Keys | Sort-Object)) { Write-Host ("  {0}: {1} correzioni" -f $k, $totali[$k]) }
if ($note.Count -gt 0) {
  Write-Host "Casi lasciati / segnalazioni: $($note.Count)"
  $note | ForEach-Object { Write-Host "  $_" }
}
if ($errori -gt 0) { exit 1 }
exit 0
