{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - base of the tools that start the game              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.GameToolBase;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.ContentTool.Intf,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.ProcessRunner.Intf,
  DelphiDoom.Mcp.FrameConverter.Intf,
  DelphiDoom.Mcp.GameRun.Types;

const
  /// <summary>The properties of the schema every tool that starts the game has</summary>
  MCP_GAME_SCHEMA =
    '"game":{"enum":["doom","heretic","hexen","strife"],"description":"The game; its executable is the one ' +
    'given to the server with --game"},' +
    '"iwad":{"type":"string","description":"The IWAD, in the workspace or a read-only folder (e.g. the full ' +
    'path of FREEDOOM2.WAD)"},' +
    '"files":{"type":"array","items":{"type":"string"},"description":"PWADs loaded after the IWAD, in order"},' +
    '"frameTic":{"type":"integer","minimum":0,"description":"The tic of the frame given back"},' +
    '"timeoutSeconds":{"type":"integer","minimum":1,"maximum":600,"description":"The game is ended after ' +
    'these seconds, 60 when not given"},' +
    '"folder":{"type":"string","description":"Folder of the workspace for the data of the run (logs, ' +
    'configuration, frame, state); the files of a former run are replaced"},' +
    '"devparm":{"type":"boolean","description":"-devparm: needed for a PWAD with a shareware IWAD"}';

  /// <summary>The properties of the schema of the tools where the pilot or a script plays</summary>
  MCP_PILOT_SCHEMA =
    '"map":{"type":"string","description":"ExMy or MAPxx"},' +
    '"skill":{"type":"integer","minimum":1,"maximum":5,"description":"Skill, 3 when not given"},' +
    '"tics":{"type":"integer","minimum":2,"maximum":21000,"description":"Tics the automatic pilot plays ' +
    '(35 a second), 350 when not given; not with script"},' +
    '"seed":{"type":"integer","minimum":0,"maximum":2147483647,"description":"Seed of the pilot, 1 when not ' +
    'given: the same seed gives the same game; not with script"},' +
    '"script":{"type":"string","description":"In place of the automatic pilot: one step for line (hold, goto, ' +
    'face, climb, hunt, heal, shot; see docs_search \"pilot script\"). The game ends when the script ends"}';

type
  /// <summary>
  ///   What game_run, demo_record and demo_play share: starts the game configured for the server
  ///   (--game) without a window and reports outcome, log, state and pictures. Everything the game
  ///   writes stays in a folder of the workspace
  /// </summary>
  TMcpGameToolBase = class(TInterfacedObject, IMcpTool, IMcpContentTool)
  strict private
    FWorkspace: IMcpWorkspace;
    FLibrary: IMcpWadLibrary;
    FRunner: IMcpProcessRunner;
    FFrames: IMcpFrameConverter;
    FGames: TArray<TMcpGameExecutable>;
    function FindExecutable(const AGame: string): string;
    function ReadSettings(const AArguments: TJSONObject): TMcpGameRunSettings;
    function ReadFiles(const AArguments: TJSONObject): TArray<string>;
    function GamesText: string;
    function RequestOf(const AArguments: TJSONObject; const AGame, AExecutable: string;
      const ASettings: TMcpGameRunSettings): TMcpProcessRequest;
    function FrameObject(const ABitmapFile, APngFile: string; ATic: Integer;
      var AContent: TMcpToolContent): TJSONObject;
    procedure AddPilot(const AReport: TJSONObject; const ASettings: TMcpGameRunSettings;
      const APilot: TMcpPilotReport; const AState: TMcpGameState; var AContent: TMcpToolContent);
    class procedure PrepareFolder(const AFolder: string); static;
    class procedure WriteConfig(const AFileName: string); static;
    class function LastLines(const AText: string; ACount: Integer): TArray<string>; static;
    class procedure AddLines(const AResult: TJSONObject; const AName: string; const ALines: TArray<string>); static;
    class function Environment(const AGame, AIwad, AExecutable: string): TArray<string>; static;
  strict protected
    /// <summary>The name of the folder of the run when the request does not give one</summary>
    function DefaultFolder: string; virtual; abstract;
    /// <summary>The arguments of the tool: what the game plays and what it writes</summary>
    procedure ReadMode(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings); virtual; abstract;
    /// <summary>map, skill, script or tics and seed, frameTic: a game played by the pilot</summary>
    procedure ReadPilot(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings);
    /// <summary>The WAD whose map is played (EMcpToolException when no WAD has it); empty for none</summary>
    function MapSource(const ASettings: TMcpGameRunSettings): string; virtual;
    /// <summary>Removes what would be read as the output of this run</summary>
    procedure Prepare(const ASettings: TMcpGameRunSettings); virtual;
    /// <summary>
    ///   What the tool expects of the run: it may take lines out of the errors of the log, change the
    ///   exit code a good run ends with and add problems (each one makes the run fail) and fields
    /// </summary>
    procedure Review(const ASettings: TMcpGameRunSettings; const AReport: TJSONObject;
      var ALog: TMcpGameLog; var AExpectedExitCode: Cardinal; var AProblems: TArray<string>); virtual;
    class function ReadText(const AFileName: string): string; static;
    property Workspace: IMcpWorkspace read FWorkspace;
  public
    /// <summary>
    ///   AWorkspace checks the paths, ALibrary opens the WADs to look for the map, ARunner starts
    ///   the game, AFrames turns its frame into a PNG, AGames are the executables given to the
    ///   server (none: every call is an error that says so)
    /// </summary>
    /// <exception cref="EArgumentNilException">A dependency is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const ARunner: IMcpProcessRunner; const AFrames: IMcpFrameConverter;
      const AGames: TArray<TMcpGameExecutable>);
    /// <summary>The name of the tool</summary>
    function GetName: string; virtual; abstract;
    /// <summary>What the tool does</summary>
    function GetDescription: string; virtual; abstract;
    /// <summary>The JSON schema of the arguments</summary>
    function GetInputSchema: string; virtual; abstract;
    /// <summary>The text of ExecuteContent, without the pictures</summary>
    function Execute(const AArguments: TJSONObject): string;
    /// <summary>Runs the game and gives the report and the pictures</summary>
    function ExecuteContent(const AArguments: TJSONObject): TMcpToolContent;
  end;

implementation

uses
  System.IOUtils,
  System.DateUtils,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.CommandLine,
  DelphiDoom.Mcp.GameRunArguments,
  DelphiDoom.Mcp.GameLogReader,
  DelphiDoom.Mcp.StateHashReader,
  DelphiDoom.Mcp.PilotScript,
  DelphiDoom.Mcp.PilotReportReader,
  DelphiDoom.Mcp.LevelChecker;

const
  CONFIG_NAME = 'run.ini';
  FRAME_NAME = 'frame.bmp';
  FRAME_PNG_NAME = 'frame.png';
  STATE_NAME = 'state.txt';
  OUTPUT_NAME = 'stdout.txt';
  ERROR_NAME = 'stderr.txt';
  // every file of the script starts with this: the pilot writes its report and pictures beside it
  SCRIPT_NAME = 'pilot.script';
  SCRIPT_REPORT_EXTENSION = '.log';
  PILOT_FILES = 'pilot.*';
  LOGS_FOLDER = 'DATA\LOGS';
  CRASH_NAME = 'crash.txt';
  PNG_MIME_TYPE = 'image/png';
  OUTPUT_TAIL_LINES = 20;
  PILOT_REPORT_LINES = 40;
  CRASH_LINES = 40;
  MAX_MAP_LIST_TEXT = 400;
  MAX_SHOT_NUMBER = 999;
  // the files of a former run in the folder: removed before the game starts
  OLD_FILES: array[0..6] of string = (FRAME_NAME, FRAME_NAME + '.raw', FRAME_PNG_NAME, STATE_NAME,
    OUTPUT_NAME, ERROR_NAME, CONFIG_NAME);
  // a fixed configuration, as the parity tools: 640x480, 32 bits, one thread, no GL nodes
  CONFIG_TEXT = '[DDMcp ver 1.10]'#13#10#13#10'[Display]'#13#10 +
    'soft_screenwidth=640'#13#10'soft_screenheight=480'#13#10'soft_fullscreen=0'#13#10 +
    'interpolate=0'#13#10'interpolateoncapped=0'#13#10'screenblocks=10'#13#10'detaillevel=3'#13#10 +
    'displaydiskbusyicon=0'#13#10'drawfps=0'#13#10'usemultithread=0'#13#10'r_bltasync=0'#13#10 +
    'useglnodesifavailable=0'#13#10'autoloadgwafiles=0'#13#10;
  OUTCOME_OK = 'ok';
  OUTCOME_ERROR = 'error';
  OUTCOME_TIMEOUT = 'timeout';
  OUTCOME_CRASH = 'crash';

resourcestring
  SNoGames = 'This tool has no game: start the server with --game <game>=<executable>, e.g. ' +
    '--game doom=C:\DelphiDoom\Doom32.exe';
  SNoGame = 'The server has no executable for %s; it has: %s';
  SNoExecutable = 'The executable of %s does not exist: %s';
  SNoIwad = 'The IWAD does not exist: %s';
  SNoFile = 'The PWAD does not exist: %s';
  SBadFiles = '"files" must be an array of strings';
  SNoMap = 'The map %s is not in the IWAD nor in the PWADs (the game would play another one); they have: %s';
  SFolderIsRoot = '"folder" must be a folder inside the workspace, not the workspace itself';
  SScriptAndPilot = '"script" plays in place of the automatic pilot: "tics" and "seed" cannot be given with it';
  SCrashed = 'the game crashed: see "crash"';
  STimedOut = 'the game was still running after %d seconds and was ended';
  SExitCode = 'the game ended with the exit code %d';
  SScriptNotDone = 'the script of the pilot was not completed: %s';
  SNoReport = 'no report of the pilot';

{ TMcpGameToolBase }

constructor TMcpGameToolBase.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const ARunner: IMcpProcessRunner; const AFrames: IMcpFrameConverter;
  const AGames: TArray<TMcpGameExecutable>);
begin
  inherited Create;
  if not Assigned(AWorkspace) then
    raise EArgumentNilException.Create('AWorkspace');
  if not Assigned(ALibrary) then
    raise EArgumentNilException.Create('ALibrary');
  if not Assigned(ARunner) then
    raise EArgumentNilException.Create('ARunner');
  if not Assigned(AFrames) then
    raise EArgumentNilException.Create('AFrames');
  FWorkspace := AWorkspace;
  FLibrary := ALibrary;
  FRunner := ARunner;
  FFrames := AFrames;
  FGames := Copy(AGames);
end;

function TMcpGameToolBase.GamesText: string;
var
  LGame: TMcpGameExecutable;
begin
  Result := '';
  for LGame in FGames do
    if Result = '' then
      Result := LGame.Game
    else
      Result := Result + ', ' + LGame.Game;
end;

function TMcpGameToolBase.FindExecutable(const AGame: string): string;
var
  LGame: TMcpGameExecutable;
begin
  if Length(FGames) = 0 then
    raise EMcpToolException.Create(SNoGames);
  for LGame in FGames do
    if LGame.Game = AGame then
    begin
      Result := TPath.GetFullPath(LGame.Path);
      if not TFile.Exists(Result) then
        raise EMcpToolException.CreateFmt(SNoExecutable, [AGame, Result]);
      Exit;
    end;
  raise EMcpToolException.CreateFmt(SNoGame, [AGame, GamesText]);
end;

function TMcpGameToolBase.ReadFiles(const AArguments: TJSONObject): TArray<string>;
var
  LFiles: TJSONArray;
  LValue: TJSONValue;
  LPath: string;
begin
  Result := nil;
  LFiles := TMcpArguments.OptionalArray(AArguments, 'files');
  if not Assigned(LFiles) then
    Exit;
  for LValue in LFiles do
  begin
    if not (LValue is TJSONString) or (LValue is TJSONNumber) then
      raise EMcpToolException.Create(SBadFiles);
    LPath := FWorkspace.ResolveForRead(TJSONString(LValue).Value);
    // the engine would only warn and play the maps of the IWAD
    if not TFile.Exists(LPath) then
      raise EMcpToolException.CreateFmt(SNoFile, [TJSONString(LValue).Value]);
    Result := Result + [LPath];
  end;
end;

function TMcpGameToolBase.ReadSettings(const AArguments: TJSONObject): TMcpGameRunSettings;
var
  LIwad: string;
  LFolder: string;
begin
  Result := Default(TMcpGameRunSettings);
  Result.FrameTic := -1;
  LIwad := TMcpArguments.RequireString(AArguments, 'iwad');
  Result.Iwad := FWorkspace.ResolveForRead(LIwad);
  if not TFile.Exists(Result.Iwad) then
    raise EMcpToolException.CreateFmt(SNoIwad, [LIwad]);
  Result.Files := ReadFiles(AArguments);
  Result.DeveloperMode := TMcpArguments.OptionalBoolean(AArguments, 'devparm', False);
  LFolder := ExcludeTrailingPathDelimiter(FWorkspace.ResolveForWrite(
    TMcpArguments.OptionalString(AArguments, 'folder', DefaultFolder)));
  if SameText(IncludeTrailingPathDelimiter(LFolder), FWorkspace.Root) then
    raise EMcpToolException.Create(SFolderIsRoot);
  Result.DataFolder := LFolder;
  Result.ConfigFile := TPath.Combine(LFolder, CONFIG_NAME);
  Result.FrameFile := TPath.Combine(LFolder, FRAME_NAME);
  Result.StateFile := TPath.Combine(LFolder, STATE_NAME);
  ReadMode(AArguments, Result);
end;

procedure TMcpGameToolBase.ReadPilot(const AArguments: TJSONObject; var ASettings: TMcpGameRunSettings);
var
  LScript: string;
begin
  ASettings.Map := UpperCase(TMcpArguments.RequireString(AArguments, 'map'));
  TMcpGameRunArguments.WarpOf(ASettings.Map);
  ASettings.Skill := TMcpArguments.OptionalInteger(AArguments, 'skill', 3, 1, 5);
  LScript := TMcpArguments.OptionalString(AArguments, 'script', '');
  if LScript <> '' then
  begin
    if Assigned(AArguments.GetValue('tics')) or Assigned(AArguments.GetValue('seed')) then
      raise EMcpToolException.Create(SScriptAndPilot);
    ASettings.ScriptText := TMcpPilotScript.Normalize(LScript);
    ASettings.ScriptFile := TPath.Combine(ASettings.DataFolder, SCRIPT_NAME);
    ASettings.FrameTic := TMcpArguments.OptionalInteger(AArguments, 'frameTic', -1, 0, MaxInt);
  end
  else
  begin
    ASettings.Tics := TMcpArguments.OptionalInteger(AArguments, 'tics', MCP_DEFAULT_RUN_TICS, 2,
      MCP_MAX_RUN_TICS);
    ASettings.Seed := TMcpArguments.OptionalInteger(AArguments, 'seed', 1, 0, MaxInt);
    ASettings.FrameTic := TMcpArguments.OptionalInteger(AArguments, 'frameTic', ASettings.Tics - 2, 0,
      ASettings.Tics - 1);
  end;
end;

function TMcpGameToolBase.MapSource(const ASettings: TMcpGameRunSettings): string;
var
  LPath: string;
  LMap: string;
  LMaps: string;
begin
  // with -warp to a map nobody has the engine plays another one without a word; the last WAD
  // that has the map is the one the engine plays
  Result := '';
  LMaps := '';
  for LPath in [ASettings.Iwad] + ASettings.Files do
    for LMap in TMcpLevelChecker.ListMaps(FLibrary.Open(LPath)) do
    begin
      if SameText(LMap, ASettings.Map) then
        Result := LPath
      else if Length(LMaps) < MAX_MAP_LIST_TEXT then
        LMaps := LMaps + ' ' + LMap;
    end;
  if Result = '' then
    raise EMcpToolException.CreateFmt(SNoMap, [ASettings.Map, Trim(LMaps)]);
end;

procedure TMcpGameToolBase.Prepare(const ASettings: TMcpGameRunSettings);
begin
  // nothing more than the files of the folder
end;

procedure TMcpGameToolBase.Review(const ASettings: TMcpGameRunSettings; const AReport: TJSONObject;
  var ALog: TMcpGameLog; var AExpectedExitCode: Cardinal; var AProblems: TArray<string>);
begin
  // a plain run expects nothing but the exit code 0
end;

class procedure TMcpGameToolBase.PrepareFolder(const AFolder: string);
var
  LName: string;
  LLogs: string;
  LFile: string;
begin
  TDirectory.CreateDirectory(AFolder);
  for LName in OLD_FILES do
    if TFile.Exists(TPath.Combine(AFolder, LName)) then
      TFile.Delete(TPath.Combine(AFolder, LName));
  for LFile in TDirectory.GetFiles(AFolder, PILOT_FILES) do
    TFile.Delete(LFile);
  // the logs of a former run would be read as those of this one
  LLogs := TPath.Combine(AFolder, LOGS_FOLDER);
  if TDirectory.Exists(LLogs) then
    for LFile in TDirectory.GetFiles(LLogs, '*.txt') do
      TFile.Delete(LFile);
end;

class procedure TMcpGameToolBase.WriteConfig(const AFileName: string);
begin
  TFile.WriteAllText(AFileName, CONFIG_TEXT, TEncoding.ASCII);
end;

class function TMcpGameToolBase.ReadText(const AFileName: string): string;
begin
  // the logs of the engine are 8 bit text
  if TFile.Exists(AFileName) then
    Result := TEncoding.ANSI.GetString(TFile.ReadAllBytes(AFileName))
  else
    Result := '';
end;

class function TMcpGameToolBase.LastLines(const AText: string; ACount: Integer): TArray<string>;
var
  LLines: TArray<string>;
  LFirst: Integer;
begin
  LLines := AText.Replace(#13, '').TrimRight.Split([#10]);
  LFirst := Length(LLines) - ACount;
  if LFirst < 0 then
    LFirst := 0;
  Result := Copy(LLines, LFirst, ACount);
end;

class procedure TMcpGameToolBase.AddLines(const AResult: TJSONObject; const AName: string;
  const ALines: TArray<string>);
var
  LArray: TJSONArray;
  LIndex: Integer;
begin
  LArray := TJSONArray.Create;
  AResult.AddPair(AName, LArray);
  for LIndex := 0 to High(ALines) do
  begin
    if LIndex >= MCP_MAX_RUN_MESSAGES then
      Break;
    LArray.Add(ALines[LIndex]);
  end;
end;

class function TMcpGameToolBase.Environment(const AGame, AIwad, AExecutable: string): TArray<string>;
var
  LIwadFolder: string;
  LExecutableFolder: string;
  LPrefix: string;
begin
  // the system WAD (<Game>32.swd) is looked for in these folders; the variables of the user, if
  // any, would send the game elsewhere
  LIwadFolder := ExcludeTrailingPathDelimiter(ExtractFilePath(AIwad));
  LExecutableFolder := ExcludeTrailingPathDelimiter(ExtractFilePath(AExecutable));
  Result := ['DOOMWADDIR=' + LIwadFolder, 'DOOMWADPATH=' + LIwadFolder + ';' + LExecutableFolder];
  LPrefix := UpperCase(AGame);
  if LPrefix <> 'DOOM' then
    Result := Result + [LPrefix + 'WADDIR=' + LIwadFolder,
      LPrefix + 'WADPATH=' + LIwadFolder + ';' + LExecutableFolder];
end;

function TMcpGameToolBase.RequestOf(const AArguments: TJSONObject; const AGame, AExecutable: string;
  const ASettings: TMcpGameRunSettings): TMcpProcessRequest;
begin
  Result := Default(TMcpProcessRequest);
  Result.Executable := AExecutable;
  Result.Arguments := TMcpGameRunArguments.Build(ASettings);
  Result.WorkingFolder := ASettings.DataFolder;
  Result.Environment := Environment(AGame, ASettings.Iwad, AExecutable);
  Result.StandardOutputFile := TPath.Combine(ASettings.DataFolder, OUTPUT_NAME);
  Result.StandardErrorFile := TPath.Combine(ASettings.DataFolder, ERROR_NAME);
  Result.TimeoutMilliseconds := 1000 * Cardinal(TMcpArguments.OptionalInteger(AArguments, 'timeoutSeconds',
    MCP_DEFAULT_RUN_SECONDS, 1, MCP_MAX_RUN_SECONDS));
end;

function TMcpGameToolBase.FrameObject(const ABitmapFile, APngFile: string; ATic: Integer;
  var AContent: TMcpToolContent): TJSONObject;
var
  LFrame: TMcpFrameImage;
  LImage: TMcpImageContent;
begin
  LFrame := FFrames.BitmapToPng(TFile.ReadAllBytes(ABitmapFile));
  TFile.WriteAllBytes(APngFile, LFrame.Png);
  Result := TJSONObject.Create;
  if ATic >= 0 then
    Result.AddPair('tic', TJSONNumber.Create(ATic));
  Result.AddPair('width', TJSONNumber.Create(LFrame.Width));
  Result.AddPair('height', TJSONNumber.Create(LFrame.Height));
  Result.AddPair('png', FWorkspace.DisplayPath(APngFile));
  LImage.MimeType := PNG_MIME_TYPE;
  LImage.Data := LFrame.Png;
  AContent.Images := AContent.Images + [LImage];
end;

procedure TMcpGameToolBase.AddPilot(const AReport: TJSONObject; const ASettings: TMcpGameRunSettings;
  const APilot: TMcpPilotReport; const AState: TMcpGameState; var AContent: TMcpToolContent);
var
  LObject: TJSONObject;
  LShots: TJSONArray;
  LNumber: Integer;
  LBitmap: string;
begin
  LObject := TJSONObject.Create;
  AReport.AddPair('pilot', LObject);
  LObject.AddPair('completed', TJSONBool.Create(APilot.Completed));
  LObject.AddPair('endTic', TJSONNumber.Create(APilot.EndTic));
  // the state is written only while a level runs: a script that goes on long after the last tic
  // of the state is past the exit of the level (intermission)
  LObject.AddPair('levelLeft', TJSONBool.Create(AState.Found and (APilot.EndTic > AState.Tic + 2)));
  AddLines(LObject, 'report', LastLines(string.Join(#10, APilot.Lines), PILOT_REPORT_LINES));
  LShots := TJSONArray.Create;
  LObject.AddPair('shots', LShots);
  for LNumber := 1 to MAX_SHOT_NUMBER do
  begin
    LBitmap := Format('%s.%d.bmp', [ASettings.ScriptFile, LNumber]);
    if (LShots.Count < MCP_MAX_SHOT_IMAGES) and TFile.Exists(LBitmap) then
      LShots.AddElement(FrameObject(LBitmap,
        TPath.Combine(ASettings.DataFolder, Format('pilot.shot%d.png', [LNumber])), -1, AContent));
  end;
end;

function TMcpGameToolBase.Execute(const AArguments: TJSONObject): string;
begin
  Result := ExecuteContent(AArguments).Text;
end;

function TMcpGameToolBase.ExecuteContent(const AArguments: TJSONObject): TMcpToolContent;
var
  LGame: string;
  LExecutable: string;
  LExecutableName: string;
  LSettings: TMcpGameRunSettings;
  LRequest: TMcpProcessRequest;
  LRun: TMcpProcessResult;
  LLog: TMcpGameLog;
  LState: TMcpGameState;
  LPilot: TMcpPilotReport;
  LStart: TDateTime;
  LCrashFile: string;
  LCrash: string;
  LOutcome: string;
  LLogName: string;
  LProblems: TArray<string>;
  LErrors: TArray<string>;
  LExpectedExitCode: Cardinal;
  LResult: TJSONObject;
  LReview: TJSONObject;
  LObject: TJSONObject;
  LPair: TJSONPair;
  LArgument: string;
  LCommand: TJSONArray;
  LMapSource: string;
begin
  Result := Default(TMcpToolContent);
  LGame := LowerCase(TMcpArguments.RequireString(AArguments, 'game'));
  if not TMcpCommandLine.IsGame(LGame) then
    raise EMcpToolException.CreateFmt(SNoGame, [LGame, GamesText]);
  LExecutable := FindExecutable(LGame);
  LExecutableName := ChangeFileExt(ExtractFileName(LExecutable), '');
  LSettings := ReadSettings(AArguments);
  LMapSource := MapSource(LSettings);
  LRequest := RequestOf(AArguments, LGame, LExecutable, LSettings);

  PrepareFolder(LSettings.DataFolder);
  WriteConfig(LSettings.ConfigFile);
  if LSettings.ScriptFile <> '' then
    TFile.WriteAllText(LSettings.ScriptFile, LSettings.ScriptText, TEncoding.ASCII);
  Prepare(LSettings);
  // crash.txt is written beside the executable: only one newer than the start is of this run
  LCrashFile := TPath.Combine(ExtractFilePath(LExecutable), CRASH_NAME);
  LStart := IncSecond(Now, -2);
  LRun := FRunner.Run(LRequest);

  LCrash := '';
  if TFile.Exists(LCrashFile) and (TFile.GetLastWriteTime(LCrashFile) >= LStart) then
    LCrash := ReadText(LCrashFile);
  LLogName := TPath.Combine(TPath.Combine(LSettings.DataFolder, LOGS_FOLDER), LExecutableName + '_stderr.txt');
  if TFile.Exists(LLogName) then
    LLog := TMcpGameLogReader.Read(ReadText(LLogName))
  else
    LLog := TMcpGameLogReader.Read(ReadText(LRequest.StandardErrorFile));
  LState := TMcpStateHashReader.LastState(ReadText(LSettings.StateFile));
  LPilot := Default(TMcpPilotReport);
  if LSettings.ScriptFile <> '' then
    LPilot := TMcpPilotReportReader.Read(ReadText(LSettings.ScriptFile + SCRIPT_REPORT_EXTENSION));

  LResult := TJSONObject.Create;
  LReview := TJSONObject.Create;
  try
    LProblems := nil;
    LExpectedExitCode := 0;
    Review(LSettings, LReview, LLog, LExpectedExitCode, LProblems);
    if (LSettings.ScriptFile <> '') and not LPilot.Completed then
      if Length(LPilot.Lines) > 1 then
        LProblems := LProblems + [Format(SScriptNotDone, [LPilot.Lines[High(LPilot.Lines) - 1]])]
      else
        LProblems := LProblems + [Format(SScriptNotDone, [SNoReport])];

    LErrors := LLog.Errors + LProblems;
    if LRun.TimedOut then
    begin
      LOutcome := OUTCOME_TIMEOUT;
      LErrors := LErrors + [Format(STimedOut, [LRequest.TimeoutMilliseconds div 1000])];
    end
    else if LCrash <> '' then
    begin
      LOutcome := OUTCOME_CRASH;
      LErrors := LErrors + [SCrashed];
    end
    else if (LRun.ExitCode <> LExpectedExitCode) or (Length(LErrors) > 0) or (Length(LLog.MissingFiles) > 0) then
    begin
      LOutcome := OUTCOME_ERROR;
      if (LRun.ExitCode <> LExpectedExitCode) and (Length(LErrors) = 0) then
        LErrors := LErrors + [Format(SExitCode, [LRun.ExitCode])];
    end
    else
      LOutcome := OUTCOME_OK;

    LResult.AddPair('game', LGame);
    if LSettings.Map <> '' then
      LResult.AddPair('map', LSettings.Map);
    // a PWAD without the map leaves the one of the IWAD: the run would not test the PWAD
    if LMapSource <> '' then
    begin
      LResult.AddPair('mapFrom', FWorkspace.DisplayPath(LMapSource));
      LResult.AddPair('mapFromIwad', TJSONBool.Create(SameText(LMapSource, LSettings.Iwad)));
    end;
    LResult.AddPair('outcome', LOutcome);
    LResult.AddPair('passed', TJSONBool.Create(LOutcome = OUTCOME_OK));
    LResult.AddPair('exitCode', TJSONNumber.Create(Int64(LRun.ExitCode)));
    LResult.AddPair('timedOut', TJSONBool.Create(LRun.TimedOut));
    LResult.AddPair('milliseconds', TJSONNumber.Create(Int64(LRun.ElapsedMilliseconds)));
    if LSettings.Tics > 0 then
      LResult.AddPair('tics', TJSONNumber.Create(LSettings.Tics));
    LResult.AddPair('folder', FWorkspace.DisplayPath(LSettings.DataFolder));
    for LPair in LReview do
      LResult.AddPair(LPair.JsonString.Value, TJSONValue(LPair.JsonValue.Clone));
    LResult.AddPair('errorCount', TJSONNumber.Create(Length(LErrors)));
    AddLines(LResult, 'errors', LErrors);
    LResult.AddPair('missingFileCount', TJSONNumber.Create(Length(LLog.MissingFiles)));
    AddLines(LResult, 'missingFiles', LLog.MissingFiles);
    LResult.AddPair('warningCount', TJSONNumber.Create(Length(LLog.Warnings)));
    AddLines(LResult, 'warnings', LLog.Warnings);
    if LCrash <> '' then
      AddLines(LResult, 'crash', LastLines(LCrash, CRASH_LINES));

    if LState.Found then
    begin
      LObject := TJSONObject.Create;
      LResult.AddPair('state', LObject);
      LObject.AddPair('ticCount', TJSONNumber.Create(LState.TicCount));
      LObject.AddPair('tic', TJSONNumber.Create(LState.Tic));
      LObject.AddPair('levelTime', TJSONNumber.Create(LState.LevelTime));
      LObject.AddPair('x', TJSONNumber.Create(LState.X));
      LObject.AddPair('y', TJSONNumber.Create(LState.Y));
      LObject.AddPair('health', TJSONNumber.Create(LState.Health));
      LObject.AddPair('hash', LState.Hash);
      LObject.AddPair('file', FWorkspace.DisplayPath(LSettings.StateFile));
    end
    else
      LResult.AddPair('state', TJSONNull.Create);

    if (LSettings.FrameTic >= 0) and TFile.Exists(LSettings.FrameFile) then
      LResult.AddPair('frame', FrameObject(LSettings.FrameFile,
        TPath.Combine(LSettings.DataFolder, FRAME_PNG_NAME), LSettings.FrameTic, Result))
    else
      LResult.AddPair('frame', TJSONNull.Create);
    if LSettings.ScriptFile <> '' then
      AddPilot(LResult, LSettings, LPilot, LState, Result);

    AddLines(LResult, 'outputTail', LastLines(ReadText(TPath.Combine(
      TPath.Combine(LSettings.DataFolder, LOGS_FOLDER), LExecutableName + '_stdout.txt')), OUTPUT_TAIL_LINES));
    LCommand := TJSONArray.Create;
    LResult.AddPair('arguments', LCommand);
    for LArgument in LRequest.Arguments do
      LCommand.Add(LArgument);
    Result.Text := LResult.ToJSON;
  finally
    LReview.Free;
    LResult.Free;
  end;
end;

end.
