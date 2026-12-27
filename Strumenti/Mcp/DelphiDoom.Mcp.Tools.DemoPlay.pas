{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool demo_play                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.DemoPlay;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.Tools.GameToolBase;

type
  /// <summary>
  ///   demo_play: plays a demo (-playdemo) and, given the state of another run of it, says whether
  ///   every tic is the same
  /// </summary>
  TMcpDemoPlayTool = class(TMcpGameToolBase)
  strict protected
    function DefaultFolder: string; override;
    procedure ReadMode(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings); override;
    function MapSource(const ASettings: TMcpGameRunSettings): string; override;
    procedure Review(const ASettings: TMcpGameRunSettings; const AReport: TJSONObject;
      var ALog: TMcpGameLog; var AExpectedExitCode: Cardinal; var AProblems: TArray<string>); override;
  public
    /// <summary>demo_play</summary>
    function GetName: string; override;
    /// <summary>What demo_play does</summary>
    function GetDescription: string; override;
    /// <summary>{ game, iwad, files, demo, compareState, frameTic, timeoutSeconds, folder, devparm }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  System.IOUtils,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.StateHashReader;

const
  SCHEMA = '{"type":"object","properties":{' + MCP_GAME_SCHEMA + ',' +
    '"demo":{"type":"string","description":"The demo to play, in the workspace or a read-only folder"},' +
    '"compareState":{"type":"string","description":"The state.txt of another run (e.g. of demo_record): ' +
    'the run fails at the first tic that differs"}},' +
    '"required":["game","iwad","demo"],"additionalProperties":false}';

resourcestring
  SDescription = 'Plays a demo without a window and ends at its end. Give the same iwad and files it was ' +
    'recorded with: the map and the skill are in the demo. Same report as game_run; with "compareState" ' +
    '"sameState" says whether every tic is the same ("firstDifferentTic" otherwise).';
  SNoDemo = 'The demo does not exist: %s';
  SNoState = '"compareState" has no line of a tic: %s';
  SDiffers = 'the state differs from "compareState" at tic %d';

{ TMcpDemoPlayTool }

function TMcpDemoPlayTool.GetName: string;
begin
  Result := 'demo_play';
end;

function TMcpDemoPlayTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpDemoPlayTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpDemoPlayTool.DefaultFolder: string;
begin
  Result := 'demo_play';
end;

procedure TMcpDemoPlayTool.ReadMode(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings);
var
  LDemo: string;
  LState: string;
begin
  LDemo := TMcpArguments.RequireString(AArguments, 'demo');
  ASettings.PlayFile := Workspace.ResolveForRead(LDemo);
  // without the file the engine would look for a lump of that name, or play nothing for ever
  if not TFile.Exists(ASettings.PlayFile) then
    raise EMcpToolException.CreateFmt(SNoDemo, [LDemo]);
  ASettings.FrameTic := TMcpArguments.OptionalInteger(AArguments, 'frameTic', -1, 0, MaxInt);
  LState := TMcpArguments.OptionalString(AArguments, 'compareState', '');
  if LState = '' then
    Exit;
  // read now: the folder of this run may be the one of the other, and is emptied before the game starts
  ASettings.ExpectedState := ReadText(Workspace.ResolveForRead(LState));
  if TMcpStateHashReader.TicCount(ASettings.ExpectedState) = 0 then
    raise EMcpToolException.CreateFmt(SNoState, [LState]);
end;

function TMcpDemoPlayTool.MapSource(const ASettings: TMcpGameRunSettings): string;
begin
  // the map is in the demo: nothing to look for
  Result := '';
end;

procedure TMcpDemoPlayTool.Review(const ASettings: TMcpGameRunSettings; const AReport: TJSONObject;
  var ALog: TMcpGameLog; var AExpectedExitCode: Cardinal; var AProblems: TArray<string>);
var
  LTic: Integer;
begin
  if ASettings.ExpectedState = '' then
    Exit;
  LTic := TMcpStateHashReader.FirstDifference(ASettings.ExpectedState, ReadText(ASettings.StateFile));
  AReport.AddPair('sameState', TJSONBool.Create(LTic < 0));
  if LTic < 0 then
    Exit;
  AReport.AddPair('firstDifferentTic', TJSONNumber.Create(LTic));
  AProblems := AProblems + [Format(SDiffers, [LTic])];
end;

end.
