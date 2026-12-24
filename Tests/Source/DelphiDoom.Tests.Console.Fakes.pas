{******************************************************************************}
{                                                                              }
{  DelphiDoom: fakes for the tests of the console library                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Console.Fakes;

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Logging.Intf,
  DelphiDoom.GameState.Intf, DelphiDoom.Console.Types, DelphiDoom.Console.Intf;

type
  /// <summary>Keeps everything that is written, as the screen would show it</summary>
  TFakeOutput = class(TInterfacedObject, IConsoleOutput)
  private
    FText: string;
  public
    /// <summary>Appends the text to what has been written.</summary>
    procedure Write(const AText: string);
    /// <summary>Forgets everything written so far.</summary>
    procedure Clear;
    /// <summary>All the text written since creation or the last Clear.</summary>
    property Text: string read FText;
  end;

  /// <summary>A log that writes the warnings in the output, with a mark, to see the order</summary>
  TFakeLog = class(TInterfacedObject, ILog)
  private
    FOutput: TFakeOutput;
  public
    /// <summary>Writes its messages in AOutput.</summary>
    constructor Create(AOutput: TFakeOutput);
    /// <summary>Writes the text as it is.</summary>
    procedure Info(const AText: string);
    /// <summary>Writes the text after the mark [warn].</summary>
    procedure Warning(const AText: string);
    /// <summary>Writes the text after the mark [devwarn].</summary>
    procedure DevWarning(const AText: string);
    /// <summary>Writes the text after the mark [error].</summary>
    procedure Error(const AText: string);
  end;

  TFakeGameContext = class(TInterfacedObject, IGameContext)
  private
    FNetGame: Boolean;
  public
    /// <summary>Always False.</summary>
    function IsDeveloperMode: Boolean;
    /// <summary>The value of NetGame.</summary>
    function IsNetGame: Boolean;
    /// <summary>Always False.</summary>
    function IsDemoRecording: Boolean;
    /// <summary>Always False.</summary>
    function IsDemoPlayback: Boolean;
    /// <summary>Always False.</summary>
    function IsPaused: Boolean;
    /// <summary>Always tic 0.</summary>
    function GameTic: Integer;
    /// <summary>Always skill 0.</summary>
    function Skill: Integer;
    /// <summary>Always episode 1.</summary>
    function Episode: Integer;
    /// <summary>Always map 1.</summary>
    function Map: Integer;
    /// <summary>Always 0 (no deathmatch).</summary>
    function Deathmatch: Integer;
    /// <summary>Always player 0.</summary>
    function ConsolePlayer: Integer;
    /// <summary>Always 4.</summary>
    function MaxPlayers: Integer;
    /// <summary>What IsNetGame answers; set by the test.</summary>
    property NetGame: Boolean read FNetGame write FNetGame;
  end;

  /// <summary>A variable that keeps its value in the object (the engine keeps it in a global)</summary>
  TFakeVariable = class(TInterfacedObject, IConsoleVariable)
  private
    FName: string;
    FKind: TConsoleVariableKind;
    FAccess: TConsoleAccess;
  public
    IntegerValue: Integer;
    BooleanValue: Boolean;
    StringValue: string;
    /// <summary>Stores name, kind and access; the three values start empty.</summary>
    constructor Create(const AName: string; AKind: TConsoleVariableKind; AAccess: TConsoleAccess);
    /// <summary>The name given to the constructor.</summary>
    function Name: string;
    /// <summary>The kind given to the constructor.</summary>
    function Kind: TConsoleVariableKind;
    /// <summary>The access given to the constructor.</summary>
    function Access: TConsoleAccess;
    /// <summary>IntegerValue.</summary>
    function GetInteger: Integer;
    /// <summary>Sets IntegerValue.</summary>
    procedure SetInteger(AValue: Integer);
    /// <summary>BooleanValue.</summary>
    function GetBoolean: Boolean;
    /// <summary>Sets BooleanValue.</summary>
    procedure SetBoolean(AValue: Boolean);
    /// <summary>StringValue.</summary>
    function GetString: string;
    /// <summary>Sets StringValue.</summary>
    procedure SetString(const AValue: string);
  end;

  TFakeVariableSource = class(TInterfacedObject, IConsoleVariableSource)
  private
    FVariables: TList<IConsoleVariable>;
  public
    /// <summary>Creates an empty source.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds an integer variable with that value and returns it.</summary>
    function AddInteger(const AName: string; AAccess: TConsoleAccess; AValue: Integer): TFakeVariable;
    /// <summary>Adds a boolean variable with that value and returns it.</summary>
    function AddBoolean(const AName: string; AAccess: TConsoleAccess; AValue: Boolean): TFakeVariable;
    /// <summary>Adds a string variable with that value and returns it.</summary>
    function AddString(const AName: string; AAccess: TConsoleAccess; const AValue: string): TFakeVariable;
    /// <summary>Number of variables added.</summary>
    function Count: Integer;
    /// <summary>The variable at AIndex, in the order of insertion.</summary>
    function Item(AIndex: Integer): IConsoleVariable;
    /// <summary>The variable with exactly this name, nil when there is none.</summary>
    function Find(const AName: string): IConsoleVariable;
  end;

  /// <summary>Files from a dictionary of names and lines, or from a folder when a name is not there</summary>
  TFakeFileSystem = class(TInterfacedObject, IConsoleFileSystem)
  private
    FBaseFolder: string;
    FFiles: TDictionary<string, TArray<string>>;
  public
    /// <summary>ABaseFolder may be empty: then only the files added are known</summary>
    constructor Create(const ABaseFolder: string);
    destructor Destroy; override;
    /// <summary>Adds an in-memory file; the name is not case sensitive.</summary>
    procedure AddFile(const AFileName: string; const ALines: TArray<string>);
    /// <summary>Puts the base folder in front of the name; without a base folder returns it unchanged.</summary>
    function ExpandFileName(const AFileName: string): string;
    /// <summary>True for an added file, or for a file on disk when there is a base folder.</summary>
    function FileExists(const AFileName: string): Boolean;
    /// <summary>The lines of the added file, else those of the file on disk, else none.</summary>
    function ReadLines(const AFileName: string): TArray<string>;
  end;

  /// <summary>A runner that only remembers what it was asked to run, in the order</summary>
  TRecordingRunner = class(TInterfacedObject, IConsoleScriptRunner)
  public
    Calls: string;
    Files: string;
    /// <summary>Records "file(name)" in Calls and the name in Files.</summary>
    procedure RunFile(const AFileName: string);
    /// <summary>Records "text(...)" in Calls.</summary>
    procedure RunText(const AText: string);
  end;

  TFakeStartupSource = class(TInterfacedObject, IConsoleStartupSource)
  public
    AutoExec: string;
    DefaultExists: Boolean;
    LumpTexts: TArray<string>;
    CommandLineFile: string;
    CreatedLines: TArray<string>;
    /// <summary>AutoExec.</summary>
    function AutoExecFileName: string;
    /// <summary>DefaultExists.</summary>
    function DefaultAutoExecExists: Boolean;
    /// <summary>Stores the lines in CreatedLines.</summary>
    procedure CreateDefaultAutoExec(const ALines: TArray<string>);
    /// <summary>LumpTexts.</summary>
    function AutoExecLumpTexts: TArray<string>;
    /// <summary>CommandLineFile.</summary>
    function CommandLineFileName: string;
  end;

implementation

uses
  System.IOUtils;

{ TFakeOutput }

procedure TFakeOutput.Write(const AText: string);
begin
  FText := FText + AText;
end;

procedure TFakeOutput.Clear;
begin
  FText := '';
end;

{ TFakeLog }

constructor TFakeLog.Create(AOutput: TFakeOutput);
begin
  inherited Create;
  FOutput := AOutput;
end;

procedure TFakeLog.Info(const AText: string);
begin
  FOutput.Write(AText);
end;

procedure TFakeLog.Warning(const AText: string);
begin
  FOutput.Write('[warn] ' + AText);
end;

procedure TFakeLog.DevWarning(const AText: string);
begin
  FOutput.Write('[devwarn] ' + AText);
end;

procedure TFakeLog.Error(const AText: string);
begin
  FOutput.Write('[error] ' + AText);
end;

{ TFakeGameContext }

function TFakeGameContext.IsDeveloperMode: Boolean;
begin
  Result := False;
end;

function TFakeGameContext.IsNetGame: Boolean;
begin
  Result := FNetGame;
end;

function TFakeGameContext.IsDemoRecording: Boolean;
begin
  Result := False;
end;

function TFakeGameContext.IsDemoPlayback: Boolean;
begin
  Result := False;
end;

function TFakeGameContext.IsPaused: Boolean;
begin
  Result := False;
end;

function TFakeGameContext.GameTic: Integer;
begin
  Result := 0;
end;

function TFakeGameContext.Skill: Integer;
begin
  Result := 0;
end;

function TFakeGameContext.Episode: Integer;
begin
  Result := 1;
end;

function TFakeGameContext.Map: Integer;
begin
  Result := 1;
end;

function TFakeGameContext.Deathmatch: Integer;
begin
  Result := 0;
end;

function TFakeGameContext.ConsolePlayer: Integer;
begin
  Result := 0;
end;

function TFakeGameContext.MaxPlayers: Integer;
begin
  Result := 4;
end;

{ TFakeVariable }

constructor TFakeVariable.Create(const AName: string; AKind: TConsoleVariableKind;
  AAccess: TConsoleAccess);
begin
  inherited Create;
  FName := AName;
  FKind := AKind;
  FAccess := AAccess;
end;

function TFakeVariable.Name: string;
begin
  Result := FName;
end;

function TFakeVariable.Kind: TConsoleVariableKind;
begin
  Result := FKind;
end;

function TFakeVariable.Access: TConsoleAccess;
begin
  Result := FAccess;
end;

function TFakeVariable.GetInteger: Integer;
begin
  Result := IntegerValue;
end;

procedure TFakeVariable.SetInteger(AValue: Integer);
begin
  IntegerValue := AValue;
end;

function TFakeVariable.GetBoolean: Boolean;
begin
  Result := BooleanValue;
end;

procedure TFakeVariable.SetBoolean(AValue: Boolean);
begin
  BooleanValue := AValue;
end;

function TFakeVariable.GetString: string;
begin
  Result := StringValue;
end;

procedure TFakeVariable.SetString(const AValue: string);
begin
  StringValue := AValue;
end;

{ TFakeVariableSource }

constructor TFakeVariableSource.Create;
begin
  inherited Create;
  FVariables := TList<IConsoleVariable>.Create;
end;

destructor TFakeVariableSource.Destroy;
begin
  FVariables.Free;
  inherited Destroy;
end;

function TFakeVariableSource.AddInteger(const AName: string; AAccess: TConsoleAccess;
  AValue: Integer): TFakeVariable;
begin
  Result := TFakeVariable.Create(AName, cvkInteger, AAccess);
  Result.IntegerValue := AValue;
  FVariables.Add(Result);
end;

function TFakeVariableSource.AddBoolean(const AName: string; AAccess: TConsoleAccess;
  AValue: Boolean): TFakeVariable;
begin
  Result := TFakeVariable.Create(AName, cvkBoolean, AAccess);
  Result.BooleanValue := AValue;
  FVariables.Add(Result);
end;

function TFakeVariableSource.AddString(const AName: string; AAccess: TConsoleAccess;
  const AValue: string): TFakeVariable;
begin
  Result := TFakeVariable.Create(AName, cvkString, AAccess);
  Result.StringValue := AValue;
  FVariables.Add(Result);
end;

function TFakeVariableSource.Count: Integer;
begin
  Result := FVariables.Count;
end;

function TFakeVariableSource.Item(AIndex: Integer): IConsoleVariable;
begin
  Result := FVariables[AIndex];
end;

function TFakeVariableSource.Find(const AName: string): IConsoleVariable;
var
  LVariable: IConsoleVariable;
begin
  for LVariable in FVariables do
    if LVariable.Name = AName then
      Exit(LVariable);
  Result := nil;
end;

{ TFakeFileSystem }

constructor TFakeFileSystem.Create(const ABaseFolder: string);
begin
  inherited Create;
  FBaseFolder := ABaseFolder;
  FFiles := TDictionary<string, TArray<string>>.Create;
end;

destructor TFakeFileSystem.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

procedure TFakeFileSystem.AddFile(const AFileName: string; const ALines: TArray<string>);
begin
  FFiles.AddOrSetValue(UpperCase(AFileName), ALines);
end;

function TFakeFileSystem.ExpandFileName(const AFileName: string): string;
begin
  if FBaseFolder = '' then
    Result := AFileName
  else
    Result := System.SysUtils.ExpandFileName(IncludeTrailingPathDelimiter(FBaseFolder) + AFileName);
end;

function TFakeFileSystem.FileExists(const AFileName: string): Boolean;
begin
  Result := FFiles.ContainsKey(UpperCase(AFileName)) or
    ((FBaseFolder <> '') and System.SysUtils.FileExists(AFileName));
end;

function TFakeFileSystem.ReadLines(const AFileName: string): TArray<string>;
var
  LLines: TStringList;
begin
  if FFiles.TryGetValue(UpperCase(AFileName), Result) then
    Exit;
  LLines := TStringList.Create;
  try
    if System.SysUtils.FileExists(AFileName) then
      LLines.LoadFromFile(AFileName);
    Result := LLines.ToStringArray;
  finally
    LLines.Free;
  end;
end;

{ TRecordingRunner }

procedure TRecordingRunner.RunFile(const AFileName: string);
begin
  Files := Files + '[' + AFileName + ']';
  Calls := Calls + 'file(' + AFileName + ') ';
end;

procedure TRecordingRunner.RunText(const AText: string);
begin
  Calls := Calls + 'text(' + AText + ') ';
end;

{ TFakeStartupSource }

function TFakeStartupSource.AutoExecFileName: string;
begin
  Result := AutoExec;
end;

function TFakeStartupSource.DefaultAutoExecExists: Boolean;
begin
  Result := DefaultExists;
end;

procedure TFakeStartupSource.CreateDefaultAutoExec(const ALines: TArray<string>);
begin
  CreatedLines := ALines;
end;

function TFakeStartupSource.AutoExecLumpTexts: TArray<string>;
begin
  Result := LumpTexts;
end;

function TFakeStartupSource.CommandLineFileName: string;
begin
  Result := CommandLineFile;
end;

end.
