{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the idLib text - the scenarios of str.golden.txt       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.IdLib.Text.StrCases;

{$Q-}
{$R-}

interface

uses
  System.Classes;

type
  /// <summary>
  ///   The same scenarios as the C++ harness that wrote str.golden.txt, run with TIdStr and
  ///   TIdStrings: every line has the same text as the line of the C++ run
  /// </summary>
  TIdLibStrCases = class
  public
    class procedure Run(const ALines: TStrings); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Strings, DelphiDoom.IdLib.Text.Str;

function Esc(const AText: AnsiString): string;
var
  LIndex: Integer;
  LByte: Byte;
begin
  Result := '"';
  for LIndex := 1 to Length(AText) do
  begin
    LByte := Byte(AText[LIndex]);
    if (LByte >= 32) and (LByte < 127) and (LByte <> Ord('\')) and (LByte <> Ord('"')) then
      Result := Result + Char(LByte)
    else
      Result := Result + '\x' + LowerCase(IntToHex(LByte, 2));
  end;
  Result := Result + '"';
end;

function B(const AValue: Boolean): Integer;
begin
  if AValue then
    Result := 1
  else
    Result := 0;
end;

function Samples: TArray<AnsiString>;
begin
  SetLength(Result, 20);
  Result[0] := '';
  Result[1] := 'hello';
  Result[2] := 'Hello World';
  Result[3] := 'c:\Games\doom3\base\maps\game\mp\file.map';
  Result[4] := 'textures/common/caulk.tga';
  Result[5] := '^1red^2green ^ ^3';
  Result[6] := '  trim me ' + #9#13#10;
  Result[7] := '"quoted"';
  Result[8] := 'a.b.c';
  Result[9] := '/base/models/./x.ase.bak';
  Result[10] := '123.45';
  Result[11] := '-12';
  Result[12] := '12.3.4';
  Result[13] := 'UPPER lower MiXeD';
  Result[14] := AnsiChar($E9) + 't' + AnsiChar($E9) + ' ' + AnsiChar($C9) + 'T' + AnsiChar($C9);
  Result[15] := 'x';
  Result[16] := 'abcabcabc';
  Result[17] := '.hidden';
  Result[18] := 'dir/';
  Result[19] := 'name.';
end;

const
  PATTERNS: array[0..10] of AnsiString = ('*', 'h*o', '*.tga', '?ello', '[a-z]*', '[H]ello*', '*/*/*',
    '[[]*', '*c*c*', 'H?llo*', '*[0-9]*');

class procedure TIdLibStrCases.Run(const ALines: TStrings);
var
  LSamples: TArray<AnsiString>;
  LI, LJ, LP, LC: Integer;
  LText: AnsiString;
  LA, LT: TIdStr;
  LFloats: array[0..13] of Single;
  LInts: array[0..11] of Integer;
  LRemoved: Boolean;

  procedure Int(const AName: string; const AValue: Integer);
  begin
    ALines.Add(Format('%s %d %d', [AName, LI, AValue]));
  end;

  procedure Mut(const AName: string; const AValue: TIdStr);
  begin
    ALines.Add(Format('%s %d %s', [AName, LI, Esc(AValue.Text)]));
  end;

  procedure Fresh;
  begin
    LT := TIdStr.Create(LText);
  end;

begin
  LSamples := Samples;
  for LI := 0 to 19 do
  begin
    LText := LSamples[LI];
    LA := TIdStr.Create(LText);
    Int('len', LA.Length);
    Int('IsNumeric', B(LA.IsNumeric));
    Int('IsColor', B(LA.IsColor));
    Int('HasLower', B(LA.HasLower));
    Int('HasUpper', B(LA.HasUpper));
    Int('LengthWithoutColors', LA.LengthWithoutColors);
    Int('Hash', TIdStrings.Hash(LText));
    Int('IHash', TIdStrings.IHash(LText));
    if LA.Length > 3 then
      Int('Hash3', TIdStrings.Hash(LText, 3))
    else
      Int('Hash3', TIdStrings.Hash(LText, LA.Length));
    Int('FileNameHash', LA.FileNameHash);
    Int('Last.', LA.Last('.'));
    Int('Last/', LA.Last('/'));
    Int('FindChar', LA.Find('l'));
    Int('FindCharRange', LA.Find('l', 3, 6));
    Int('FindText', LA.Find('o'));
    Int('FindTextI', LA.Find('O', False));
    Int('FindTextRange', LA.Find('a', True, 1, 5));
    Int('CheckExt1', B(TIdStrings.CheckExtension(LText, 'map')));
    Int('CheckExt2', B(TIdStrings.CheckExtension(LText, 'MAP')));
    Int('CheckExt3', B(TIdStrings.CheckExtension(LText, 'e')));
    Int('CheckExt4', B(TIdStrings.CheckExtension(LText, 'tga')));
    Int('IsEmpty', B(LA.IsEmpty));
    Fresh; LT.RemoveColors; Mut('RemoveColors', LT);
    Fresh; LT.ToLower; Mut('ToLower', LT);
    Fresh; LT.ToUpper; Mut('ToUpper', LT);
    ALines.Add(Format('StripMediaName %d %s', [LI, Esc(TIdStrings.StripMediaName(LText))]));
    Mut('Left3', LA.Left(3));
    Mut('Right3', LA.Right(3));
    Mut('Right100', LA.Right(100));
    Mut('Mid2_4', LA.Mid(2, 4));
    Mut('Mid0_100', LA.Mid(0, 100));
    Mut('Mid50_2', LA.Mid(50, 2));
    Fresh; LT.StripLeading('a'); Mut('StripLeadingC', LT);
    Fresh; LT.StripLeading('ab'); Mut('StripLeadingS', LT);
    Fresh; LT.StripLeading(' '); Mut('StripLeadingSpace', LT);
    Fresh; LRemoved := LT.StripLeadingOnce('ab');
    ALines.Add(Format('StripLeadingOnce %d %d %s', [LI, B(LRemoved), Esc(LT.Text)]));
    Fresh; LT.StripTrailing('c'); Mut('StripTrailingC', LT);
    Fresh; LT.StripTrailing('bc'); Mut('StripTrailingS', LT);
    Fresh; LRemoved := LT.StripTrailingOnce('bc');
    ALines.Add(Format('StripTrailingOnce %d %d %s', [LI, B(LRemoved), Esc(LT.Text)]));
    Fresh; LT.Strip(' '); Mut('StripSpace', LT);
    Fresh; LT.Strip('abc'); Mut('StripAbc', LT);
    Fresh; LT.StripTrailingWhitespace; Mut('StripTrailingWhitespace', LT);
    Fresh; LT.StripQuotes; Mut('StripQuotes', LT);
    Fresh; LT.BackSlashesToSlashes; Mut('BackSlashesToSlashes', LT);
    Fresh; LT.SetFileExtension('txt'); Mut('SetFileExtension1', LT);
    Fresh; LT.SetFileExtension('.xyz'); Mut('SetFileExtension2', LT);
    Fresh; LT.StripFileExtension; Mut('StripFileExtension', LT);
    Fresh; LT.StripAbsoluteFileExtension; Mut('StripAbsoluteFileExtension', LT);
    Fresh; LT.DefaultFileExtension('def'); Mut('DefaultFileExtension', LT);
    Fresh; LT.DefaultPath('base/'); Mut('DefaultPath', LT);
    Fresh; LT.AppendPath('sub\x.tga'); Mut('AppendPath1', LT);
    Fresh; LT.AppendPath('/y'); Mut('AppendPath2', LT);
    Fresh; LT.AppendPath(''); Mut('AppendPath3', LT);
    Fresh; LT.StripFilename; Mut('StripFilename', LT);
    Fresh; LT.StripPath; Mut('StripPath', LT);
    Mut('ExtractFilePath', LA.ExtractFilePath);
    Mut('ExtractFileName', LA.ExtractFileName);
    Mut('ExtractFileBase', LA.ExtractFileBase);
    Mut('ExtractFileExtension', LA.ExtractFileExtension);
    Fresh; LT.Insert('XY', 2); Mut('InsertS', LT);
    Fresh; LT.Insert('Z', -5); Mut('InsertC', LT);
    Fresh; LT.Insert('!!', 100); Mut('InsertEnd', LT);
    Fresh; LT.CapLength(4); Mut('CapLength4', LT);
    Fresh; LT.CapLength(100); Mut('CapLength100', LT);
    Fresh; LT.Replace('a', 'XX'); Mut('ReplaceA', LT);
    Fresh; LT.Replace('abc', '-'); Mut('ReplaceAbc', LT);
    Fresh; LT.Replace('l', ''); Mut('ReplaceL', LT);
    Fresh; LT.Replace('o', '0000000000'); Mut('ReplaceLong', LT);
    Fresh; LT.Append('123456', 3); Mut('AppendN', LT);
    Fresh; LT.Append('#'); Mut('AppendC', LT);
    Fresh; LT.Fill('*', 5); Mut('Fill', LT);
    Fresh; LT := LA + '+' + LA; Mut('Plus', LT);
    Int('Cmp0', B(LA = TIdStr.Create('hello')));
  end;

  for LI := 0 to 19 do
    for LJ := 0 to 19 do
      ALines.Add(Format('pair %d %d %d %d %d %d %d %d %d %d', [LI, LJ, TIdStrings.Cmp(LSamples[LI], LSamples[LJ]),
        TIdStrings.Icmp(LSamples[LI], LSamples[LJ]), TIdStrings.Cmpn(LSamples[LI], LSamples[LJ], 5),
        TIdStrings.Icmpn(LSamples[LI], LSamples[LJ], 5), TIdStrings.IcmpNoColor(LSamples[LI], LSamples[LJ]),
        TIdStrings.IcmpPath(LSamples[LI], LSamples[LJ]), TIdStrings.IcmpnPath(LSamples[LI], LSamples[LJ], 6),
        TIdStr.Create(LSamples[LI]).CmpPrefix(LSamples[LJ])]));

  for LP := 0 to 10 do
    for LI := 0 to 19 do
      ALines.Add(Format('filter %d %d %d %d', [LP, LI, B(TIdStrings.Filter(PATTERNS[LP], LSamples[LI], True)),
        B(TIdStrings.Filter(PATTERNS[LP], LSamples[LI], False))]));

  LFloats[0] := 0.0; LFloats[1] := 1.0; LFloats[2] := -1.5; LFloats[3] := 0.1; LFloats[4] := 3.14159274;
  LFloats[5] := 100.0; LFloats[6] := 1e-7; LFloats[7] := 1234.5678; LFloats[8] := 16777216.0;
  LFloats[9] := 0.5; LFloats[10] := 40000.25; LFloats[11] := 1e9; LFloats[12] := -0.000001; LFloats[13] := 2.5;
  for LI := 0 to 13 do
  begin
    LA := TIdStr.FromFloat(LFloats[LI]);
    ALines.Add(Format('ctorfloat %d %s', [LI, Esc(LA.Text)]));
    LT := 'v=';
    LT.AppendFloat(LFloats[LI]);
    ALines.Add(Format('pluseqfloat %d %s', [LI, Esc(LT.Text)]));
    for LP := 0 to 3 do
      ALines.Add(Format('floatarray %d %d %s', [LI, LP, Esc(TIdStrings.FloatArrayToString([LFloats[LI]], LP))]));
  end;
  ALines.Add('floatarray3 ' + Esc(TIdStrings.FloatArrayToString([LFloats[0], LFloats[1], LFloats[2]], 2)));
  ALines.Add('floatarray5 ' + Esc(TIdStrings.FloatArrayToString([LFloats[2], LFloats[3], LFloats[4], LFloats[5],
    LFloats[6]], 3)));
  LInts[0] := 0; LInts[1] := 5; LInts[2] := 999; LInts[3] := 1000; LInts[4] := 1234; LInts[5] := 99999;
  LInts[6] := 1000000; LInts[7] := 12345678; LInts[8] := 1000000000; LInts[9] := 2147483647; LInts[10] := -5;
  LInts[11] := -1000;
  for LI := 0 to 11 do
  begin
    ALines.Add(Format('formatnumber %d %s', [LI, Esc(TIdStrings.FormatNumber(LInts[LI]))]));
    ALines.Add(Format('ctorint %d %s', [LI, Esc(TIdStr.FromInteger(LInts[LI]).Text)]));
    ALines.Add(Format('ctoruint %d %s', [LI, Esc(TIdStr.FromCardinal(Cardinal(LInts[LI])).Text)]));
    LT := 'n';
    LT.AppendInteger(LInts[LI]);
    LT.AppendCardinal(Cardinal(LInts[LI]));
    LT.AppendBoolean(True);
    LT.Append('c');
    ALines.Add(Format('pluseq %d %s', [LI, Esc(LT.Text)]));
  end;
  ALines.Add('ctorbool ' + Esc(TIdStr.FromBoolean(True).Text));
  ALines.Add('ctorchar ' + Esc(TIdStr.FromChar('q').Text));
  ALines.Add('ctorrange1 ' + Esc(TIdStr.Create('hello world', 2, 7).Text));
  ALines.Add('ctorrange2 ' + Esc(TIdStr.Create('hello world', -4, 100).Text));
  ALines.Add('ctorrange3 ' + Esc(TIdStr.Create('hello world', 9, 3).Text));
  LC := 0;
  while LC < 256 do
  begin
    ALines.Add(Format('chars %d %d%d%d%d%d%d%d%d %d %d', [LC, B(TIdStrings.CharIsPrintable(LC)),
      B(TIdStrings.CharIsLower(LC)), B(TIdStrings.CharIsUpper(LC)), B(TIdStrings.CharIsAlpha(LC)),
      B(TIdStrings.CharIsNumeric(LC)), B(TIdStrings.CharIsNewLine(AnsiChar(LC))), B(TIdStrings.CharIsTab(AnsiChar(LC))),
      TIdStrings.ColorIndex(LC), Ord(TIdStrings.ToLower(AnsiChar(LC))), Ord(TIdStrings.ToUpper(AnsiChar(LC)))]));
    Inc(LC, 5);
  end;
end;

end.
