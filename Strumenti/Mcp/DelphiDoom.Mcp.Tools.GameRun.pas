{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool game_run                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.GameRun;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.JSON,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.Tools.GameToolBase;

type
  /// <summary>
  ///   game_run: plays a map with the automatic pilot, or with a script of steps, and gives back
  ///   the outcome, the errors and warnings of the log, the last state of the player and pictures
  /// </summary>
  TMcpGameRunTool = class(TMcpGameToolBase)
  strict protected
    function DefaultFolder: string; override;
    procedure ReadMode(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings); override;
  public
    /// <summary>game_run</summary>
    function GetName: string; override;
    /// <summary>What game_run does</summary>
    function GetDescription: string; override;
    /// <summary>
    ///   { game, iwad, files, map, skill, tics, seed, script, frameTic, timeoutSeconds, folder, devparm }
    /// </summary>
    function GetInputSchema: string; override;
  end;

implementation

const
  SCHEMA = '{"type":"object","properties":{' + MCP_GAME_SCHEMA + ',' + MCP_PILOT_SCHEMA + '},' +
    '"required":["game","iwad","map"],"additionalProperties":false}';

resourcestring
  SDescription = 'Plays a map with the game, without a window, sound or input: the automatic pilot of the ' +
    'engine (-autodemo) runs, shoots and uses for "tics" tics, or "script" says what the player does ' +
    '(-autoscript); then the game ends. Gives back "outcome" (ok, error, timeout, crash) and "passed", the ' +
    'exit code, the I_Error and I_Warning lines of the log, the PWADs the game did not find (an error ' +
    'here, a warning for the engine), the last tic of the state (position and health of the player), ' +
    '"mapFrom" (the WAD whose map is played: check that it is not the IWAD, "mapFromIwad"), the end of ' +
    'the output and the frame of "frameTic" (by default the last tic but one of the pilot; none with a ' +
    'script) as a PNG picture. With a script, "pilot" says whether every step was done (if not the run ' +
    'fails), "levelLeft" whether the exit was taken, and the steps "shot n" give pictures. Only the ' +
    'executable configured for the game is started; its data folder (-data) is "folder", inside the ' +
    'workspace.';

{ TMcpGameRunTool }

function TMcpGameRunTool.GetName: string;
begin
  Result := 'game_run';
end;

function TMcpGameRunTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpGameRunTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpGameRunTool.DefaultFolder: string;
begin
  Result := 'game_run';
end;

procedure TMcpGameRunTool.ReadMode(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings);
begin
  ReadPilot(AArguments, ASettings);
end;

end.
