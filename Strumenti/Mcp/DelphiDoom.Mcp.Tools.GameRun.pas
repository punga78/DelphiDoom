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

type
  /// <summary>
  ///   game_run: starts the game configured for the server (--game) without a window, with an
  ///   IWAD, the PWADs of the workspace, a map and the automatic pilot for some tics, and gives
  ///   back the outcome, the errors and warnings of its log, the last state of the player and the
  ///   frame of a tic as a picture. Everything the game writes stays in a folder of the workspace
  /// </summary>
  TMcpGameRunTool = class(TInterfacedObject, IMcpTool, IMcpContentTool)
  strict private
    FWorkspace: IMcpWorkspace;
    FLibrary: IMcpWadLibrary;
    FRunner: IMcpProcessRunner;
    FFrames: IMcpFrameConverter;
    FGames: TArray<TMcpGameExecutable>;
    function FindExecutable(const AGame: string): string;
    function ReadSettings(const AArguments: TJSONObject; out AFolder: string): TMcpGameRunSettings;
    function ReadFiles(const AArguments: TJSONObject): TArray<string>;
    function GamesText: string;
    function MapSource(const ASettings: TMcpGameRunSettings): string;
    class procedure PrepareFolder(const AFolder: string); static;
    class procedure WriteConfig(const AFileName: string); static;
    class function ReadText(const AFileName: string): string; static;
    class function LastLines(const AText: string; ACount: Integer): TArray<string>; static;
    class procedure AddLines(const AResult: TJSONObject; const AName: string; const ALines: TArray<string>); static;
    class function Environment(const AGame, AIwad, AExecutable: string): TArray<string>; static;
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
    /// <summary>game_run</summary>
    function GetName: string;
    /// <summary>What game_run does</summary>
    function GetDescription: string;
    /// <summary>{ game, iwad, files, map, skill, tics, seed, frameTic, timeoutSeconds, folder, devparm }</summary>
    function GetInputSchema: string;
    /// <summary>The text of ExecuteContent, without the picture</summary>
    function Execute(const AArguments: TJSONObject): string;
    /// <summary>Runs the game and gives the report and the frame</summary>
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
  DelphiDoom.Mcp.LevelChecker;

const
  DEFAULT_FOLDER = 'game_run';
  CONFIG_NAME = 'run.ini';
  FRAME_NAME = 'frame.bmp';
  FRAME_PNG_NAME = 'frame.png';
  STATE_NAME = 'state.txt';
  OUTPUT_NAME = 'stdout.txt';
  ERROR_NAME = 'stderr.txt';
  LOGS_FOLDER = 'DATA\LOGS';
  CRASH_NAME = 'crash.txt';
  PNG_MIME_TYPE = 'image/png';
  OUTPUT_TAIL_LINES = 20;
  CRASH_LINES = 40;
  MAX_MAP_LIST_TEXT = 400;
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
  SCHEMA = '{"type":"object","properties":{' +
    '"game":{"enum":["doom","heretic","hexen","strife"],"description":"The game; its executable is the one ' +
    'given to the server with --game"},' +
    '"iwad":{"type":"string","description":"The IWAD, in the workspace or a read-only folder (e.g. the full ' +
    'path of FREEDOOM2.WAD)"},' +
    '"files":{"type":"array","items":{"type":"string"},"description":"PWADs loaded after the IWAD, in order"},' +
    '"map":{"type":"string","description":"ExMy or MAPxx"},' +
    '"skill":{"type":"integer","minimum":1,"maximum":5,"description":"Skill, 3 when not given"},' +
    '"tics":{"type":"integer","minimum":2,"maximum":21000,"description":"Tics the automatic pilot plays ' +
    '(35 a second), 350 when not given"},' +
    '"seed":{"type":"integer","minimum":0,"maximum":2147483647,"description":"Seed of the pilot, 1 when not ' +
    'given: the same seed gives the same game"},' +
    '"frameTic":{"type":"integer","minimum":0,"description":"The tic of the frame given back (less than ' +
    'tics); the last tic but one when not given"},' +
    '"timeoutSeconds":{"type":"integer","minimum":1,"maximum":600,"description":"The game is ended after ' +
    'these seconds, 60 when not given"},' +
    '"folder":{"type":"string","description":"Folder of the workspace for the data of the run (logs, ' +
    'configuration, frame, state), game_run when not given; the files of a former run are replaced"},' +
    '"devparm":{"type":"boolean","description":"-devparm: needed for a PWAD with a shareware IWAD"}},' +
    '"required":["game","iwad","map"],"additionalProperties":false}';

resourcestring
  SDescription = 'Plays a map with the game, without a window, sound or input: the automatic pilot of the ' +
    'engine (-autodemo) runs, shoots and uses for "tics" tics, then the game ends. Gives back "outcome" ' +
    '(ok, error, timeout, crash) and "passed", the exit code, the I_Error and I_Warning lines of the log, ' +
    'the PWADs the game did not find (an error here, a warning for the engine), the last tic of the state ' +
    '(position and health of the player), "mapFrom" (the WAD whose map is played: check that it is not ' +
    'the IWAD, "mapFromIwad"), the end of the output and the frame of "frameTic" as a PNG ' +
    'picture (also saved as frame.png in "folder"). Only the executable configured for the game is started; ' +
    'its data folder (-data) is "folder", inside the workspace.';
  SNoGames = 'game_run has no game: start the server with --game <game>=<executable>, e.g. ' +
    '--game doom=C:\DelphiDoom\Doom32.exe';
  SNoGame = 'The server has no executable for %s; it has: %s';
  SNoExecutable = 'The executable of %s does not exist: %s';
  SNoIwad = 'The IWAD does not exist: %s';
  SNoFile = 'The PWAD does not exist: %s';
  SBadFiles = '"files" must be an array of strings';
  SNoMap = 'The map %s is not in the IWAD nor in the PWADs (the game would play another one); they have: %s';
  SFolderIsRoot = '"folder" must be a folder inside the workspace, not the workspace itself';
  SCrashed = 'the game crashed: see "crash"';
  STimedOut = 'the game was still running after %d seconds and was ended';
  SExitCode = 'the game ended with the exit code %d';

{ TMcpGameRunTool }

constructor TMcpGameRunTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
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

function TMcpGameRunTool.GamesText: string;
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

function TMcpGameRunTool.FindExecutable(const AGame: string): string;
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

function TMcpGameRunTool.ReadFiles(const AArguments: TJSONObject): TArray<string>;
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

function TMcpGameRunTool.ReadSettings(const AArguments: TJSONObject; out AFolder: string): TMcpGameRunSettings;
var
  LIwad: string;
begin
  Result := Default(TMcpGameRunSettings);
  LIwad := TMcpArguments.RequireString(AArguments, 'iwad');
  Result.Iwad := FWorkspace.ResolveForRead(LIwad);
  if not TFile.Exists(Result.Iwad) then
    raise EMcpToolException.CreateFmt(SNoIwad, [LIwad]);
  Result.Files := ReadFiles(AArguments);
  Result.Map := UpperCase(TMcpArguments.RequireString(AArguments, 'map'));
  TMcpGameRunArguments.WarpOf(Result.Map);
  Result.Skill := TMcpArguments.OptionalInteger(AArguments, 'skill', 3, 1, 5);
  Result.Tics := TMcpArguments.OptionalInteger(AArguments, 'tics', MCP_DEFAULT_RUN_TICS, 2, MCP_MAX_RUN_TICS);
  Result.Seed := TMcpArguments.OptionalInteger(AArguments, 'seed', 1, 0, MaxInt);
  Result.FrameTic := TMcpArguments.OptionalInteger(AArguments, 'frameTic', Result.Tics - 2, 0, Result.Tics - 1);
  Result.DeveloperMode := TMcpArguments.OptionalBoolean(AArguments, 'devparm', False);
  AFolder := ExcludeTrailingPathDelimiter(FWorkspace.ResolveForWrite(
    TMcpArguments.OptionalString(AArguments, 'folder', DEFAULT_FOLDER)));
  if SameText(IncludeTrailingPathDelimiter(AFolder), FWorkspace.Root) then
    raise EMcpToolException.Create(SFolderIsRoot);
  Result.DataFolder := AFolder;
  Result.ConfigFile := TPath.Combine(AFolder, CONFIG_NAME);
  Result.FrameFile := TPath.Combine(AFolder, FRAME_NAME);
  Result.StateFile := TPath.Combine(AFolder, STATE_NAME);
end;

function TMcpGameRunTool.MapSource(const ASettings: TMcpGameRunSettings): string;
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

class procedure TMcpGameRunTool.PrepareFolder(const AFolder: string);
var
  LName: string;
  LLogs: string;
  LFile: string;
begin
  TDirectory.CreateDirectory(AFolder);
  for LName in OLD_FILES do
    if TFile.Exists(TPath.Combine(AFolder, LName)) then
      TFile.Delete(TPath.Combine(AFolder, LName));
  // the logs of a former run would be read as those of this one
  LLogs := TPath.Combine(AFolder, LOGS_FOLDER);
  if TDirectory.Exists(LLogs) then
    for LFile in TDirectory.GetFiles(LLogs, '*.txt') do
      TFile.Delete(LFile);
end;

class procedure TMcpGameRunTool.WriteConfig(const AFileName: string);
begin
  TFile.WriteAllText(AFileName, CONFIG_TEXT, TEncoding.ASCII);
end;

class function TMcpGameRunTool.ReadText(const AFileName: string): string;
begin
  // the logs of the engine are 8 bit text
  if TFile.Exists(AFileName) then
    Result := TEncoding.ANSI.GetString(TFile.ReadAllBytes(AFileName))
  else
    Result := '';
end;

class function TMcpGameRunTool.LastLines(const AText: string; ACount: Integer): TArray<string>;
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

class procedure TMcpGameRunTool.AddLines(const AResult: TJSONObject; const AName: string;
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

class function TMcpGameRunTool.Environment(const AGame, AIwad, AExecutable: string): TArray<string>;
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

function TMcpGameRunTool.Execute(const AArguments: TJSONObject): string;
begin
  Result := ExecuteContent(AArguments).Text;
end;

function TMcpGameRunTool.ExecuteContent(const AArguments: TJSONObject): TMcpToolContent;
var
  LGame: string;
  LExecutable: string;
  LFolder: string;
  LSettings: TMcpGameRunSettings;
  LRequest: TMcpProcessRequest;
  LRun: TMcpProcessResult;
  LLog: TMcpGameLog;
  LState: TMcpGameState;
  LStart: TDateTime;
  LCrashFile: string;
  LCrash: string;
  LOutcome: string;
  LLogName: string;
  LErrors: TArray<string>;
  LResult: TJSONObject;
  LObject: TJSONObject;
  LFrame: TMcpFrameImage;
  LImage: TMcpImageContent;
  LArgument: string;
  LCommand: TJSONArray;
  LMapSource: string;
begin
  Result := Default(TMcpToolContent);
  LGame := LowerCase(TMcpArguments.RequireString(AArguments, 'game'));
  if not TMcpCommandLine.IsGame(LGame) then
    raise EMcpToolException.CreateFmt(SNoGame, [LGame, GamesText]);
  LExecutable := FindExecutable(LGame);
  LSettings := ReadSettings(AArguments, LFolder);
  LMapSource := MapSource(LSettings);

  LRequest := Default(TMcpProcessRequest);
  LRequest.Executable := LExecutable;
  LRequest.Arguments := TMcpGameRunArguments.Build(LSettings);
  LRequest.WorkingFolder := LFolder;
  LRequest.Environment := Environment(LGame, LSettings.Iwad, LExecutable);
  LRequest.StandardOutputFile := TPath.Combine(LFolder, OUTPUT_NAME);
  LRequest.StandardErrorFile := TPath.Combine(LFolder, ERROR_NAME);
  LRequest.TimeoutMilliseconds := 1000 * Cardinal(TMcpArguments.OptionalInteger(AArguments, 'timeoutSeconds',
    MCP_DEFAULT_RUN_SECONDS, 1, MCP_MAX_RUN_SECONDS));

  PrepareFolder(LFolder);
  WriteConfig(LSettings.ConfigFile);
  // crash.txt is written beside the executable: only one newer than the start is of this run
  LCrashFile := TPath.Combine(ExtractFilePath(LExecutable), CRASH_NAME);
  LStart := IncSecond(Now, -2);
  LRun := FRunner.Run(LRequest);

  LCrash := '';
  if TFile.Exists(LCrashFile) and (TFile.GetLastWriteTime(LCrashFile) >= LStart) then
    LCrash := ReadText(LCrashFile);
  LLogName := TPath.Combine(TPath.Combine(LFolder, LOGS_FOLDER),
    ChangeFileExt(ExtractFileName(LExecutable), '') + '_stderr.txt');
  if TFile.Exists(LLogName) then
    LLog := TMcpGameLogReader.Read(ReadText(LLogName))
  else
    LLog := TMcpGameLogReader.Read(ReadText(LRequest.StandardErrorFile));
  LState := TMcpStateHashReader.LastState(ReadText(LSettings.StateFile));

  LErrors := LLog.Errors;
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
  else if (LRun.ExitCode <> 0) or (Length(LLog.Errors) > 0) or (Length(LLog.MissingFiles) > 0) then
  begin
    LOutcome := OUTCOME_ERROR;
    if (LRun.ExitCode <> 0) and (Length(LLog.Errors) = 0) then
      LErrors := LErrors + [Format(SExitCode, [LRun.ExitCode])];
  end
  else
    LOutcome := OUTCOME_OK;

  LResult := TJSONObject.Create;
  try
    LResult.AddPair('game', LGame);
    LResult.AddPair('map', LSettings.Map);
    // a PWAD without the map leaves the one of the IWAD: the run would not test the PWAD
    LResult.AddPair('mapFrom', FWorkspace.DisplayPath(LMapSource));
    LResult.AddPair('mapFromIwad', TJSONBool.Create(SameText(LMapSource, LSettings.Iwad)));
    LResult.AddPair('outcome', LOutcome);
    LResult.AddPair('passed', TJSONBool.Create(LOutcome = OUTCOME_OK));
    LResult.AddPair('exitCode', TJSONNumber.Create(Int64(LRun.ExitCode)));
    LResult.AddPair('timedOut', TJSONBool.Create(LRun.TimedOut));
    LResult.AddPair('milliseconds', TJSONNumber.Create(Int64(LRun.ElapsedMilliseconds)));
    LResult.AddPair('tics', TJSONNumber.Create(LSettings.Tics));
    LResult.AddPair('folder', FWorkspace.DisplayPath(LFolder));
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
      LObject.AddPair('file', FWorkspace.DisplayPath(LSettings.StateFile));
    end
    else
      LResult.AddPair('state', TJSONNull.Create);

    if TFile.Exists(LSettings.FrameFile) then
    begin
      LFrame := FFrames.BitmapToPng(TFile.ReadAllBytes(LSettings.FrameFile));
      TFile.WriteAllBytes(TPath.Combine(LFolder, FRAME_PNG_NAME), LFrame.Png);
      LObject := TJSONObject.Create;
      LResult.AddPair('frame', LObject);
      LObject.AddPair('tic', TJSONNumber.Create(LSettings.FrameTic));
      LObject.AddPair('width', TJSONNumber.Create(LFrame.Width));
      LObject.AddPair('height', TJSONNumber.Create(LFrame.Height));
      LObject.AddPair('png', FWorkspace.DisplayPath(TPath.Combine(LFolder, FRAME_PNG_NAME)));
      LImage.MimeType := PNG_MIME_TYPE;
      LImage.Data := LFrame.Png;
      Result.Images := [LImage];
    end
    else
      LResult.AddPair('frame', TJSONNull.Create);

    AddLines(LResult, 'outputTail', LastLines(ReadText(TPath.Combine(TPath.Combine(LFolder, LOGS_FOLDER),
      ChangeFileExt(ExtractFileName(LExecutable), '') + '_stdout.txt')), OUTPUT_TAIL_LINES));
    LCommand := TJSONArray.Create;
    LResult.AddPair('arguments', LCommand);
    for LArgument in LRequest.Arguments do
      LCommand.Add(LArgument);
    Result.Text := LResult.ToJSON;
  finally
    LResult.Free;
  end;
end;

end.
