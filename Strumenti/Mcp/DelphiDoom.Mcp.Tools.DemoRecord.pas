{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool demo_record                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.DemoRecord;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.Tools.GameToolBase;

type
  /// <summary>
  ///   demo_record: as game_run, and writes what the player did as a demo (-record). The engine
  ///   ends a recording with the I_Error "Demo ... recorded" and exit code 1: that is its success
  /// </summary>
  TMcpDemoRecordTool = class(TMcpGameToolBase)
  strict protected
    function DefaultFolder: string; override;
    procedure ReadMode(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings); override;
    procedure Prepare(const ASettings: TMcpGameRunSettings); override;
    procedure Review(const ASettings: TMcpGameRunSettings; const AReport: TJSONObject;
      var ALog: TMcpGameLog; var AExpectedExitCode: Cardinal; var AProblems: TArray<string>); override;
  public
    /// <summary>demo_record</summary>
    function GetName: string; override;
    /// <summary>What demo_record does</summary>
    function GetDescription: string; override;
    /// <summary>The arguments of game_run, plus demo and overwrite</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  System.IOUtils,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments;

const
  DEMO_EXTENSION = '.lmp';
  RECORDED_START = 'G_CheckDemoStatus(): Demo ';
  RECORDED_END = ' recorded';
  SCHEMA = '{"type":"object","properties":{' + MCP_GAME_SCHEMA + ',' + MCP_PILOT_SCHEMA + ',' +
    '"demo":{"type":"string","description":"The demo to write, a .lmp file of the workspace"},' +
    '"overwrite":{"type":"boolean","description":"Replace an existing demo (default false)"}},' +
    '"required":["game","iwad","map","demo"],"additionalProperties":false}';

resourcestring
  SDescription = 'Records a demo: plays a map as game_run does (the automatic pilot, or "script") and ' +
    'writes what the player did in "demo". Same report as game_run; "demo" says the file and its size. ' +
    'Play it with demo_play; compare the "state.file" of the two runs ("compareState") to know that the ' +
    'level still behaves the same.';
  SNotLmp = '"demo" must be a .lmp file: %s';
  SExists = 'The demo "%s" exists: pass overwrite true to replace it';
  SNotRecorded = 'the game did not record the demo';

{ TMcpDemoRecordTool }

function TMcpDemoRecordTool.GetName: string;
begin
  Result := 'demo_record';
end;

function TMcpDemoRecordTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpDemoRecordTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpDemoRecordTool.DefaultFolder: string;
begin
  Result := 'demo_record';
end;

procedure TMcpDemoRecordTool.ReadMode(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings);
var
  LDemo: string;
begin
  ReadPilot(AArguments, ASettings);
  LDemo := TMcpArguments.RequireString(AArguments, 'demo');
  // the engine adds .lmp only to a path without dots: the extension is asked
  if not SameText(ExtractFileExt(LDemo), DEMO_EXTENSION) then
    raise EMcpToolException.CreateFmt(SNotLmp, [LDemo]);
  ASettings.RecordFile := Workspace.ResolveForWrite(LDemo);
  if TFile.Exists(ASettings.RecordFile) and
    not TMcpArguments.OptionalBoolean(AArguments, 'overwrite', False) then
    raise EMcpToolException.CreateFmt(SExists, [LDemo]);
end;

procedure TMcpDemoRecordTool.Prepare(const ASettings: TMcpGameRunSettings);
begin
  TDirectory.CreateDirectory(ExtractFileDir(ASettings.RecordFile));
  // a demo left by a former run would pass for the one of this run
  if TFile.Exists(ASettings.RecordFile) then
    TFile.Delete(ASettings.RecordFile);
end;

procedure TMcpDemoRecordTool.Review(const ASettings: TMcpGameRunSettings; const AReport: TJSONObject;
  var ALog: TMcpGameLog; var AExpectedExitCode: Cardinal; var AProblems: TArray<string>);
var
  LError: string;
  LOthers: TArray<string>;
  LRecorded: Boolean;
  LDemo: TJSONObject;
begin
  LOthers := nil;
  LRecorded := False;
  for LError in ALog.Errors do
    if LError.Contains(RECORDED_START) and LError.EndsWith(RECORDED_END) then
      LRecorded := True
    else
      LOthers := LOthers + [LError];
  ALog.Errors := LOthers;
  if LRecorded then
    AExpectedExitCode := 1;
  if not (LRecorded and TFile.Exists(ASettings.RecordFile)) then
  begin
    AProblems := AProblems + [SNotRecorded];
    AReport.AddPair('demo', TJSONNull.Create);
    Exit;
  end;
  LDemo := TJSONObject.Create;
  AReport.AddPair('demo', LDemo);
  LDemo.AddPair('file', Workspace.DisplayPath(ASettings.RecordFile));
  LDemo.AddPair('bytes', TJSONNumber.Create(Length(TFile.ReadAllBytes(ASettings.RecordFile))));
end;

end.
