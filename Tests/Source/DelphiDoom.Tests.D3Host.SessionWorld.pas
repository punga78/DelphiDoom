{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 session - the fake world of the menus       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.SessionWorld;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.Console.CmdSystem.Types,
  DelphiDoom.Console.CmdSystem.Intf, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.D3Host.SessionMenu.Intf, DelphiDoom.Tests.D3Host.SessionGuiFake;

type
  /// <summary>The guis by name, the screen, the host, the cvars, the buffer and the sounds of the menus</summary>
  TFakeSessionWorld = class(TInterfacedObject, ID3SessionGuis, ID3SessionScreen, ID3SessionMenuHost, ID3CVarServices,
    ID3CVarValues, ICmdBuffer, ID3SessionSounds, ID3MapLoader, ID3MapReloader, ID3GameRunner, ID3SessionCommandSource)
  strict private
    FGuis: TDictionary<AnsiString, ID3SessionGui>;
    FScreens: TStringList;
    FLog: TStringList;
    FInts: TDictionary<AnsiString, Integer>;
    FMapSpawned: Boolean;
    FEscape: TD3EscapeReply;
    FSessionCommand: AnsiString;
  public
    /// <summary>A world with no guis, no map and nothing recorded</summary>
    constructor Create;
    /// <summary>Frees what it recorded</summary>
    destructor Destroy; override;
    /// <summary>A fake gui of that name, found by FindGui and CheckGui</summary>
    function AddGui(const AName: AnsiString): TFakeSessionGui;
    { ID3SessionGuis }
    /// <summary>The fake <c>FindGui</c>: recorded or answered from the state of the fake</summary>
    function FindGui(const AName: AnsiString): ID3SessionGui;
    /// <summary>The fake <c>CheckGui</c>: recorded or answered from the state of the fake</summary>
    function CheckGui(const AName: AnsiString): Boolean;
    { ID3SessionScreen }
    /// <summary>The fake <c>BeginFrame</c>: recorded or answered from the state of the fake</summary>
    procedure BeginFrame;
    /// <summary>The fake <c>EndFrame</c>: recorded or answered from the state of the fake</summary>
    procedure EndFrame(const AWhat: AnsiString);
    { ID3SessionMenuHost }
    /// <summary>The fake <c>IsMapSpawned</c>: recorded or answered from the state of the fake</summary>
    function IsMapSpawned: Boolean;
    /// <summary>The fake <c>StartNewGame</c>: recorded or answered from the state of the fake</summary>
    procedure StartNewGame(const AMapName: AnsiString);
    /// <summary>The fake <c>RestartMap</c>: recorded</summary>
    procedure RestartMap;
    /// <summary>The fake <c>Quit</c>: recorded or answered from the state of the fake</summary>
    procedure Quit;
    /// <summary>The fake <c>HandleEscape</c>: recorded or answered from the state of the fake</summary>
    function HandleEscape: TD3EscapeReply;
    /// <summary>The fake <c>LanguageString</c>: recorded or answered from the state of the fake</summary>
    function LanguageString(const AId: AnsiString): AnsiString;
    /// <summary>The fake <c>SaveGame</c>: recorded, true</summary>
    function SaveGame(const ASaveName: AnsiString): Boolean;
    /// <summary>The fake <c>LoadGame</c>: recorded, true</summary>
    function LoadGame(const ASaveName: AnsiString): Boolean;
    { ID3CVarServices }
    /// <summary>The fake <c>CommandCompletion</c>: recorded or answered from the state of the fake</summary>
    procedure CommandCompletion(const ACallback: TCmdCompletionCallback);
    /// <summary>The fake <c>ArgCompletion</c>: recorded or answered from the state of the fake</summary>
    procedure ArgCompletion(const ACommandString: AnsiString; const ACallback: TCmdCompletionCallback);
    /// <summary>The fake <c>SetModifiedFlags</c>: recorded or answered from the state of the fake</summary>
    procedure SetModifiedFlags(const AFlags: Integer);
    /// <summary>The fake <c>GetModifiedFlags</c>: recorded or answered from the state of the fake</summary>
    function GetModifiedFlags: Integer;
    /// <summary>The fake <c>ClearModifiedFlags</c>: recorded or answered from the state of the fake</summary>
    procedure ClearModifiedFlags(const AFlags: Integer);
    /// <summary>The fake <c>SetCVarInteger</c>: recorded or answered from the state of the fake</summary>
    procedure SetCVarInteger(const AName: AnsiString; const AValue: Integer);
    /// <summary>The fake <c>GetCVarString</c>: recorded or answered from the state of the fake</summary>
    function GetCVarString(const AName: AnsiString): AnsiString;
    { ID3CVarValues }
    /// <summary>The fake <c>GetFloat</c>: recorded or answered from the state of the fake</summary>
    function GetFloat(const AName: AnsiString): Single;
    /// <summary>The fake <c>GetInteger</c>: recorded or answered from the state of the fake</summary>
    function GetInteger(const AName: AnsiString): Integer;
    /// <summary>The fake <c>GetBool</c>: recorded or answered from the state of the fake</summary>
    function GetBool(const AName: AnsiString): Boolean;
    { ICmdBuffer }
    /// <summary>The fake <c>BufferCommandText</c>: recorded or answered from the state of the fake</summary>
    procedure BufferCommandText(const AExecution: TCmdExecution; const AText: AnsiString);
    /// <summary>The fake <c>BufferCommandArgs</c>: recorded or answered from the state of the fake</summary>
    procedure BufferCommandArgs(const AExecution: TCmdExecution; const AArgs: TIdCmdArgs);
    /// <summary>The fake <c>ExecuteCommandBuffer</c>: recorded or answered from the state of the fake</summary>
    procedure ExecuteCommandBuffer;
    /// <summary>The fake <c>SetWait</c>: recorded or answered from the state of the fake</summary>
    procedure SetWait(const AFrames: Integer);
    /// <summary>The fake <c>SetupReloadEngine</c>: recorded or answered from the state of the fake</summary>
    procedure SetupReloadEngine(const AArgs: TIdCmdArgs);
    /// <summary>The fake <c>PostReloadEngine</c>: recorded or answered from the state of the fake</summary>
    function PostReloadEngine: Boolean;
    { ID3SessionSounds }
    /// <summary>The fake <c>PlayMenuShader</c>: recorded or answered from the state of the fake</summary>
    procedure PlayMenuShader(const AShader: AnsiString; const AChannel: Integer);
    /// <summary>The fake <c>ClearMenuEmitters</c>: recorded or answered from the state of the fake</summary>
    procedure ClearMenuEmitters;
    /// <summary>The fake <c>PlayMenuWorld</c>: recorded or answered from the state of the fake</summary>
    procedure PlayMenuWorld;
    /// <summary>The fake <c>PlayGameWorld</c>: recorded or answered from the state of the fake</summary>
    procedure PlayGameWorld;
    /// <summary>The fake <c>PlayGameShader</c>: recorded</summary>
    procedure PlayGameShader(const AShader: AnsiString);
    { ID3MapLoader }
    /// <summary>The fake <c>LoadMap</c>: recorded or answered from the state of the fake</summary>
    procedure LoadMap(const AMapName: AnsiString);
    { ID3MapReloader }
    /// <summary>The fake <c>ReloadMap</c>: recorded</summary>
    procedure ReloadMap(const AMapName: AnsiString);
    { ID3SessionCommandSource }
    /// <summary>The fake <c>GetSessionCommand</c>: the command set by the test, given once</summary>
    function GetSessionCommand: AnsiString;
    /// <summary>The fake <c>UnloadMap</c>: recorded or answered from the state of the fake</summary>
    procedure UnloadMap;
    { ID3GameRunner }
    /// <summary>The fake <c>RunFrame</c>: recorded or answered from the state of the fake</summary>
    procedure RunFrame(const ATicNumber: Integer);
    /// <summary>What the fake keeps: Screens</summary>
    property Screens: TStringList read FScreens;
    /// <summary>What the fake keeps: Log</summary>
    property Log: TStringList read FLog;
    /// <summary>What the fake keeps: MapSpawned</summary>
    property MapSpawned: Boolean read FMapSpawned write FMapSpawned;
    /// <summary>What the fake keeps: Escape</summary>
    property Escape: TD3EscapeReply read FEscape write FEscape;
    /// <summary>The command the game gives the session after the next frame (once)</summary>
    property SessionCommand: AnsiString read FSessionCommand write FSessionCommand;
    /// <summary>What the fake keeps: Ints</summary>
    property Ints: TDictionary<AnsiString, Integer> read FInts;
  end;

implementation

uses
  System.SysUtils;

{ TFakeSessionWorld }

constructor TFakeSessionWorld.Create;
begin
  inherited Create;
  FGuis := TDictionary<AnsiString, ID3SessionGui>.Create;
  FScreens := TStringList.Create;
  FLog := TStringList.Create;
  FInts := TDictionary<AnsiString, Integer>.Create;
end;

destructor TFakeSessionWorld.Destroy;
begin
  FInts.Free;
  FLog.Free;
  FScreens.Free;
  FGuis.Free;
  inherited Destroy;
end;

function TFakeSessionWorld.AddGui(const AName: AnsiString): TFakeSessionGui;
begin
  Result := TFakeSessionGui.Create(AName);
  FGuis.AddOrSetValue(AName, Result);
end;

function TFakeSessionWorld.FindGui(const AName: AnsiString): ID3SessionGui;
begin
  if not FGuis.TryGetValue(AName, Result) then
    Result := nil;
end;

function TFakeSessionWorld.CheckGui(const AName: AnsiString): Boolean;
begin
  Result := FGuis.ContainsKey(AName);
end;

procedure TFakeSessionWorld.BeginFrame;
begin
end;

procedure TFakeSessionWorld.EndFrame(const AWhat: AnsiString);
begin
  FScreens.Add(string(AWhat));
end;

function TFakeSessionWorld.IsMapSpawned: Boolean;
begin
  Result := FMapSpawned;
end;

procedure TFakeSessionWorld.StartNewGame(const AMapName: AnsiString);
begin
  FLog.Add('new game ' + string(AMapName));
  FMapSpawned := True;
end;

procedure TFakeSessionWorld.RestartMap;
begin
  FLog.Add('restart');
end;

procedure TFakeSessionWorld.Quit;
begin
  FLog.Add('quit');
end;

function TFakeSessionWorld.HandleEscape: TD3EscapeReply;
begin
  Result := FEscape;
end;

function TFakeSessionWorld.LanguageString(const AId: AnsiString): AnsiString;
begin
  Result := 'lang ' + AId;
end;

function TFakeSessionWorld.SaveGame(const ASaveName: AnsiString): Boolean;
begin
  FLog.Add('save game ' + string(ASaveName));
  Result := True;
end;

function TFakeSessionWorld.LoadGame(const ASaveName: AnsiString): Boolean;
begin
  FLog.Add('load game ' + string(ASaveName));
  Result := True;
end;

procedure TFakeSessionWorld.CommandCompletion(const ACallback: TCmdCompletionCallback);
begin
end;

procedure TFakeSessionWorld.ArgCompletion(const ACommandString: AnsiString; const ACallback: TCmdCompletionCallback);
begin
end;

procedure TFakeSessionWorld.SetModifiedFlags(const AFlags: Integer);
begin
end;

function TFakeSessionWorld.GetModifiedFlags: Integer;
begin
  Result := 0;
end;

procedure TFakeSessionWorld.ClearModifiedFlags(const AFlags: Integer);
begin
end;

procedure TFakeSessionWorld.SetCVarInteger(const AName: AnsiString; const AValue: Integer);
begin
  FInts.AddOrSetValue(AName, AValue);
end;

function TFakeSessionWorld.GetCVarString(const AName: AnsiString): AnsiString;
begin
  Result := '';
end;

function TFakeSessionWorld.GetFloat(const AName: AnsiString): Single;
begin
  Result := GetInteger(AName);
end;

function TFakeSessionWorld.GetInteger(const AName: AnsiString): Integer;
begin
  if not FInts.TryGetValue(AName, Result) then
    Result := 0;
end;

function TFakeSessionWorld.GetBool(const AName: AnsiString): Boolean;
begin
  Result := GetInteger(AName) <> 0;
end;

procedure TFakeSessionWorld.BufferCommandText(const AExecution: TCmdExecution; const AText: AnsiString);
begin
  FLog.Add(Format('buffer %d %s', [Ord(AExecution), string(AText)]));
end;

procedure TFakeSessionWorld.BufferCommandArgs(const AExecution: TCmdExecution; const AArgs: TIdCmdArgs);
begin
end;

procedure TFakeSessionWorld.ExecuteCommandBuffer;
begin
end;

procedure TFakeSessionWorld.SetWait(const AFrames: Integer);
begin
end;

procedure TFakeSessionWorld.SetupReloadEngine(const AArgs: TIdCmdArgs);
begin
end;

function TFakeSessionWorld.PostReloadEngine: Boolean;
begin
  Result := False;
end;

procedure TFakeSessionWorld.PlayMenuShader(const AShader: AnsiString; const AChannel: Integer);
begin
  FLog.Add(Format('play %s %d', [string(AShader), AChannel]));
end;

procedure TFakeSessionWorld.ClearMenuEmitters;
begin
  FLog.Add('clear menu emitters');
end;

procedure TFakeSessionWorld.PlayMenuWorld;
begin
  FLog.Add('menu world');
end;

procedure TFakeSessionWorld.PlayGameWorld;
begin
  FLog.Add('game world');
end;

procedure TFakeSessionWorld.PlayGameShader(const AShader: AnsiString);
begin
  FLog.Add('game play ' + string(AShader));
end;

procedure TFakeSessionWorld.LoadMap(const AMapName: AnsiString);
begin
  FLog.Add('load ' + string(AMapName));
end;

procedure TFakeSessionWorld.ReloadMap(const AMapName: AnsiString);
begin
  FLog.Add('reload ' + string(AMapName));
end;

function TFakeSessionWorld.GetSessionCommand: AnsiString;
begin
  Result := FSessionCommand;
  FSessionCommand := '';
end;

procedure TFakeSessionWorld.UnloadMap;
begin
  FLog.Add('unload');
end;

procedure TFakeSessionWorld.RunFrame(const ATicNumber: Integer);
begin
  FLog.Add('game frame');
end;

end.
