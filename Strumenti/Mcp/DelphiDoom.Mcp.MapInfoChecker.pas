{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - check of an UMAPINFO lump                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.MapInfoChecker;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.DefinitionChecker.Intf;

type
  /// <summary>
  ///   IMcpDefinitionChecker of the UMAPINFO lump (the MAPINFO of Doom, Heretic and Strife; Hexen has
  ///   none): the parser of the engine (IdTech1\MapInfo) with the rules of the game for the map names
  ///   and the boss actions, and its warnings; a music or a picture that is not among the lumps is a
  ///   warning here (the parser drops a music without a word)
  /// </summary>
  TMcpMapInfoChecker = class(TInterfacedObject, IMcpDefinitionChecker)
  strict private
    class function MusicNames(const AText: string): TArray<string>; static;
  public
    /// <summary>umapinfo</summary>
    function GetKind: string;
    /// <summary>UMAPINFO</summary>
    function GetLumpName: string;
    /// <summary>doom, heretic, strife</summary>
    function GetGames: TArray<string>;
    /// <summary>The warnings of the parser and the lumps that are not there</summary>
    function Check(const AText, AGame: string; const ALumps: TArray<string>): TArray<string>;
  end;

implementation

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.MapInfo.Types,
  DelphiDoom.MapInfo.Intf,
  DelphiDoom.MapInfo.MapName,
  DelphiDoom.MapInfo.Factory,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LogMessages,
  DelphiDoom.Mcp.MapInfoGameServices;

const
  // the specials that end a level and so need no tag in a boss action
  DOOM_EXIT_SPECIALS: TArray<Integer> = [11, 51, 52, 124];
  HERETIC_EXIT_SPECIALS: TArray<Integer> = [11, 51, 52, 105];
  MUSIC_KEY = 'music';

resourcestring
  SUnknownGame = 'UMAPINFO is for doom, heretic and strife, not %s';
  SNoEntries = 'The text has no map entry (MAP MAP01 { ... })';
  SMissingMusic = 'The music %s is not a lump of the WADs (the engine would drop it without a word)';

{ TMcpMapInfoChecker }

function TMcpMapInfoChecker.GetKind: string;
begin
  Result := 'umapinfo';
end;

function TMcpMapInfoChecker.GetLumpName: string;
begin
  Result := 'UMAPINFO';
end;

function TMcpMapInfoChecker.GetGames: TArray<string>;
begin
  Result := ['doom', 'heretic', 'strife'];
end;

function TMcpMapInfoChecker.Check(const AText, AGame: string; const ALumps: TArray<string>): TArray<string>;
var
  LServices: TMapInfoServices;
  LGameServices: TMcpMapInfoGameServices;
  LEntries: TArray<TMapInfoEntry>;
  LText: string;
  LMusic: string;
begin
  LServices := Default(TMapInfoServices);
  if AGame = 'doom' then
  begin
    LGameServices := TMcpMapInfoGameServices.Create(TMapName.DoomRules, ALumps);
    LServices.BossRule := TMapInfoFactory.CreateTaggedBossActionRule(DOOM_EXIT_SPECIALS);
  end
  else if AGame = 'heretic' then
  begin
    LGameServices := TMcpMapInfoGameServices.Create(TMapName.HereticRules, ALumps);
    LServices.BossRule := TMapInfoFactory.CreateTaggedBossActionRule(HERETIC_EXIT_SPECIALS);
  end
  else if AGame = 'strife' then
  begin
    LGameServices := TMcpMapInfoGameServices.Create(TMapName.StrifeRules, ALumps);
    LServices.BossRule := TMapInfoFactory.CreateOpenBossActionRule;
  end
  else
    raise EMcpToolException.CreateFmt(SUnknownGame, [AGame]);
  LServices.Validator := LGameServices;
  LServices.Lumps := LGameServices;
  LServices.Music := LGameServices;
  LServices.Actors := LGameServices;
  LText := AText;
  Result := TMcpLogMessages.Collect(
    procedure(ALog: ILog)
    begin
      LEntries := TMapInfoFactory.CreateParser(LServices, ALog).Parse(LText);
    end);
  if Length(LEntries) = 0 then
    Result := Result + [SNoEntries];
  // the parser clears a music it does not find without a word: the text is read again for the names
  for LMusic in MusicNames(LText) do
    if not LServices.Lumps.LumpExists(LMusic) then
      Result := Result + [Format(SMissingMusic, [LMusic])];
end;

class function TMcpMapInfoChecker.MusicNames(const AText: string): TArray<string>;
var
  LLine: string;
  LValue: string;
  LEquals: Integer;
begin
  Result := nil;
  for LLine in AText.Split([#13#10, #10, #13]) do
  begin
    LEquals := Pos('=', LLine);
    if (LEquals = 0) or not SameText(Trim(Copy(LLine, 1, LEquals - 1)), MUSIC_KEY) then
      Continue;
    LValue := Trim(Copy(LLine, LEquals + 1, MaxInt));
    if (Length(LValue) >= 2) and (LValue[1] = '"') and (Pos('"', LValue, 2) > 2) then
      Result := Result + [Copy(LValue, 2, Pos('"', LValue, 2) - 2)];
  end;
end;

end.
