{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - check of a DEHACKED patch                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.DehackedChecker;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.DefinitionChecker.Intf;

type
  /// <summary>
  ///   IMcpDefinitionChecker of the DEHACKED lump: the parser of the engine (IdTech1\Dehacked, the
  ///   one TEngineDehackedApplier uses) for the game, and its warnings. What the applier says when it
  ///   puts the patch into the tables of the game (a frame number past the end...) is not here:
  ///   game_run shows it
  /// </summary>
  TMcpDehackedChecker = class(TInterfacedObject, IMcpDefinitionChecker)
  public
    /// <summary>dehacked</summary>
    function GetKind: string;
    /// <summary>DEHACKED</summary>
    function GetLumpName: string;
    /// <summary>doom, heretic, hexen, strife</summary>
    function GetGames: TArray<string>;
    /// <summary>The warnings of the parser of the game</summary>
    function Check(const AText, AGame: string; const ALumps: TArray<string>): TArray<string>;
  end;

implementation

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.Dehacked.Intf,
  DelphiDoom.Dehacked.Games,
  DelphiDoom.Dehacked.Factory,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LogMessages;

const
  GAME_NAMES: array[TDehackedGame] of string = ('doom', 'heretic', 'hexen', 'strife');

resourcestring
  SNoBlocks = 'The patch has no block (Thing, Frame, Weapon, Text, [STRINGS]...)';
  SUnknownGame = 'DEHACKED has no game %s';

{ TMcpDehackedChecker }

function TMcpDehackedChecker.GetKind: string;
begin
  Result := 'dehacked';
end;

function TMcpDehackedChecker.GetLumpName: string;
begin
  Result := 'DEHACKED';
end;

function TMcpDehackedChecker.GetGames: TArray<string>;
var
  LGame: TDehackedGame;
begin
  Result := nil;
  for LGame := Low(TDehackedGame) to High(TDehackedGame) do
    Result := Result + [GAME_NAMES[LGame]];
end;

function TMcpDehackedChecker.Check(const AText, AGame: string; const ALumps: TArray<string>): TArray<string>;
var
  LGame: TDehackedGame;
  LSelected: TDehackedGame;
  LFound: Boolean;
  LSections: Integer;
  LText: string;
begin
  LFound := False;
  LSelected := dgDoom;
  for LGame := Low(TDehackedGame) to High(TDehackedGame) do
    if GAME_NAMES[LGame] = AGame then
    begin
      LSelected := LGame;
      LFound := True;
    end;
  if not LFound then
    raise EMcpToolException.CreateFmt(SUnknownGame, [AGame]);
  LSections := 0;
  LText := AText;
  Result := TMcpLogMessages.Collect(
    procedure(ALog: ILog)
    begin
      LSections := TDehackedFactory.CreateParser(LSelected, ALog).Parse(LText).SectionCount;
    end);
  if LSections = 0 then
    Result := Result + [SNoBlocks];
end;

end.
