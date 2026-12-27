{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the script of the pilot given by a request         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.PilotScript;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Checks the text of a script of -autoscript (docs\PARITA_MOTORE.md, 2 bis) and writes it
  ///   again word by word, so that the engine reads exactly what was checked. The steps "key"
  ///   (it types in the console and in the menus), "save" and "load" are refused
  /// </summary>
  TMcpPilotScript = class
  strict private
    class function IsStep(const AWord: string): Boolean; static;
    class function IsWord(const AWord: string): Boolean; static;
    class function WordsOf(const ALine: string): TArray<string>; static;
  public
    /// <summary>
    ///   The steps of AText, one for line, lowercase, without comments and empty lines.
    ///   EMcpToolException (with the number of the line) for a step or a word that is not allowed,
    ///   for no steps and for more than MCP_MAX_SCRIPT_LINES
    /// </summary>
    class function Normalize(const AText: string): string; static;
  end;

implementation

uses
  DelphiDoom.Mcp.Types;

const
  ALLOWED_STEPS: array[0..6] of string = ('hold', 'goto', 'face', 'climb', 'hunt', 'heal', 'shot');

resourcestring
  SBadStep = 'script, line %d: the step "%s" is not allowed (hold, goto, face, climb, hunt, heal, shot)';
  SBadWord = 'script, line %d: a word must be letters, digits and "-" only';
  SEmptyScript = '"script" has no steps';
  STooLong = '"script" has more than %d steps';

{ TMcpPilotScript }

class function TMcpPilotScript.IsStep(const AWord: string): Boolean;
var
  LStep: string;
begin
  Result := False;
  for LStep in ALLOWED_STEPS do
    if LStep = AWord then
      Exit(True);
end;

class function TMcpPilotScript.IsWord(const AWord: string): Boolean;
var
  LChar: Char;
begin
  Result := True;
  for LChar in AWord do
    if not CharInSet(LChar, ['a'..'z', '0'..'9', '-']) then
      Exit(False);
end;

class function TMcpPilotScript.WordsOf(const ALine: string): TArray<string>;
var
  LText: string;
  LComment: Integer;
begin
  LText := ALine;
  LComment := Pos('#', LText);
  if LComment > 0 then
    LText := Copy(LText, 1, LComment - 1);
  Result := LText.ToLowerInvariant.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
end;

class function TMcpPilotScript.Normalize(const AText: string): string;
var
  LLines: TArray<string>;
  LWords: TArray<string>;
  LWord: string;
  LIndex: Integer;
  LSteps: Integer;
  LBuilder: TStringBuilder;
begin
  LLines := AText.Replace(#13#10, #10).Replace(#13, #10).Split([#10]);
  LSteps := 0;
  LBuilder := TStringBuilder.Create;
  try
    for LIndex := 0 to High(LLines) do
    begin
      LWords := WordsOf(LLines[LIndex]);
      if Length(LWords) = 0 then
        Continue;
      for LWord in LWords do
        if not IsWord(LWord) then
          raise EMcpToolException.CreateFmt(SBadWord, [LIndex + 1]);
      if not IsStep(LWords[0]) then
        raise EMcpToolException.CreateFmt(SBadStep, [LIndex + 1, LWords[0]]);
      Inc(LSteps);
      if LSteps > MCP_MAX_SCRIPT_LINES then
        raise EMcpToolException.CreateFmt(STooLong, [MCP_MAX_SCRIPT_LINES]);
      LBuilder.Append(string.Join(' ', LWords)).Append(#13#10);
    end;
    if LSteps = 0 then
      raise EMcpToolException.Create(SEmptyScript);
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

end.
