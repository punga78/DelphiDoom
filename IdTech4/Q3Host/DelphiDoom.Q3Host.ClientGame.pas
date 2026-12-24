{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the cgame of a client                  }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  CL_InitCGame, CL_CGameRendering, CL_ShutdownCGame (cl_cgame.c).             }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientGame;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Scanner.Q3.SourceHandles, DelphiDoom.Qvm.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.Services.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientGame.Intf;

type
  /// <summary>
  ///   What the cgame of a client works with. The state and the sources of the parser are not owned and must live
  ///   longer than the client game. The arguments must be the ones the state tokenizes the server commands into
  /// </summary>
  TQ3ClientGameSettings = record
    State: TQ3ClientState;
    CVars: IQ3CVarSystem;
    Arguments: IQ3CommandArguments;
    Buffer: IQ3CommandBuffer;
    Commands: IQ3CommandRegistry;
    /// <summary>May be nil: the file calls are then not served</summary>
    Files: IQ3HostFileSystem;
    ClipMap: IQ3HostClipMap;
    Renderer: IQ3HostRenderer;
    Sound: IQ3HostSound;
    Cinematics: IQ3HostCinematics;
    ClientSystem: IQ3HostClientSystem;
    Keys: IQ3HostKeys;
    /// <summary>May be nil: the calls of the precompiler are then not served</summary>
    Sources: TQ3SourceHandles;
    Print: IQ3HostConsole;
    Time: IQ3HostTime;
    Calendar: IQ3HostCalendar;
    Loader: TQ3CgameLoader;
  end;

  /// <summary>
  ///   cl_cgame.c: the module cgame of a client, over the state that the parser of the messages fills. The time of
  ///   a frame is the time of the snapshot that came last (the interpolation of cl.serverTime is not made)
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3ClientGame = class(TInterfacedObject, IQ3ClientGame, IQ3ClientGameInput)
  strict private
    const
      KEYCATCH_CGAME = 8;
      CS_SERVERINFO = 0;
    var
      FSettings: TQ3ClientGameSettings;
      FMachine: IQvmMachine;
    function MapName: AnsiString;
    function CreateHost: IQ3SyscallHost;
  public
    /// <summary>EArgumentNilException when the state, the clipmap or the loader are not there</summary>
    constructor Create(const ASettings: TQ3ClientGameSettings);
    /// <inheritdoc/>
    procedure Start(AServerMessageNumber: Integer);
    /// <inheritdoc/>
    procedure Draw;
    /// <inheritdoc/>
    procedure Stop;
    /// <inheritdoc/>
    function ConsoleCommand: Boolean;
    /// <inheritdoc/>
    function CrosshairPlayer: Integer;
    /// <inheritdoc/>
    function LastAttacker: Integer;
    /// <inheritdoc/>
    function IsRunning: Boolean;
    /// <inheritdoc/>
    procedure KeyEvent(AKey: Integer; ADown: Boolean);
    /// <inheritdoc/>
    procedure MouseEvent(ADeltaX, ADeltaY: Integer);
    /// <inheritdoc/>
    procedure StopEventHandling;
  end;

implementation

uses
  DelphiDoom.Net.Q3.InfoString, DelphiDoom.Q3Host.Types, DelphiDoom.Q3Host.Opcodes, DelphiDoom.Q3Host.Factory,
  DelphiDoom.Q3Host.Client.Services;

resourcestring
  SNoMapName = 'The server info of the gamestate has no mapname';
  SNoCgame = 'The loader gave no machine for cgame';

{ TQ3ClientGame }

constructor TQ3ClientGame.Create(const ASettings: TQ3ClientGameSettings);
begin
  inherited Create;
  if not Assigned(ASettings.State) then
    raise EArgumentNilException.Create('ASettings.State');
  if not Assigned(ASettings.ClipMap) then
    raise EArgumentNilException.Create('ASettings.ClipMap');
  if not Assigned(ASettings.Loader) then
    raise EArgumentNilException.Create('ASettings.Loader');
  FSettings := ASettings;
end;

function TQ3ClientGame.MapName: AnsiString;
begin
  Result := AnsiString(TQ3InfoString.ValueForKey(FSettings.State.ConfigString(CS_SERVERINFO), 'mapname'));
  if Result = '' then
    raise EQ3HostException.Create(SNoMapName);
end;

function TQ3ClientGame.CreateHost: IQ3SyscallHost;
var
  LServices: TQ3HostServices;
  LClientServices: TQ3HostClientServices;
begin
  LClientServices := Default(TQ3HostClientServices);
  LClientServices.State := FSettings.State;
  LClientServices.Renderer := FSettings.Renderer;
  LClientServices.Sound := FSettings.Sound;
  LClientServices.Cinematics := FSettings.Cinematics;
  LClientServices.ClientSystem := FSettings.ClientSystem;
  LClientServices.Keys := FSettings.Keys;
  LClientServices.Sources := FSettings.Sources;
  LClientServices.Math := True;
  LServices := Default(TQ3HostServices);
  LServices.CVars := FSettings.CVars;
  LServices.Arguments := FSettings.Arguments;
  LServices.Buffer := FSettings.Buffer;
  LServices.Commands := FSettings.Commands;
  LServices.Files := FSettings.Files;
  LServices.ClipMap := FSettings.ClipMap;
  LServices.Calendar := FSettings.Calendar;
  LServices.Client := LClientServices;
  Result := TQ3HostFactory.CreateHostWithServices(TQ3Module.CGame, FSettings.Print, FSettings.Time, LServices);
end;

procedure TQ3ClientGame.Start(AServerMessageNumber: Integer);
var
  LMachine: IQvmMachine;
begin
  Stop;
  FSettings.ClipMap.Load(AnsiString('maps/' + string(MapName) + '.bsp'));
  LMachine := FSettings.Loader(CreateHost);
  if not Assigned(LMachine) then
    raise EQ3HostException.Create(SNoCgame);
  LMachine.Call(CG_INIT, [AServerMessageNumber, FSettings.State.LastExecutedServerCommand,
    FSettings.State.ConnectedClientNumber]);
  // only a cgame that started is shut down later
  FMachine := LMachine;
end;

procedure TQ3ClientGame.Draw;
var
  LNumber, LServerTime: Integer;
begin
  if not Assigned(FMachine) then
    Exit;
  FSettings.State.CurrentSnapshotNumber(LNumber, LServerTime);
  // cl.serverTime (a server across the network, or a client with a window) runs between the snapshots
  if FSettings.State.HasServerTime then
    LServerTime := FSettings.State.ServerTime;
  // stereo frame 0; cg.demoPlayback turns the prediction off
  FMachine.Call(CG_DRAW_ACTIVE_FRAME, [LServerTime, 0, Ord(FSettings.State.DemoPlaying)]);
  // CL_Frame: what cgame put in the command buffer runs
  if Assigned(FSettings.Buffer) then
    FSettings.Buffer.Execute;
end;

procedure TQ3ClientGame.Stop;
begin
  if not Assigned(FMachine) then
    Exit;
  if Assigned(FSettings.Keys) then
    FSettings.Keys.SetCatcher(FSettings.Keys.GetCatcher and not KEYCATCH_CGAME);
  try
    FMachine.Call(CG_SHUTDOWN, []);
  finally
    FMachine := nil;
  end;
end;

function TQ3ClientGame.ConsoleCommand: Boolean;
begin
  Result := Assigned(FMachine) and (FMachine.Call(CG_CONSOLE_COMMAND, []) <> 0);
end;

function TQ3ClientGame.CrosshairPlayer: Integer;
begin
  Result := -1;
  if Assigned(FMachine) then
    Result := FMachine.Call(CG_CROSSHAIR_PLAYER, []);
end;

function TQ3ClientGame.LastAttacker: Integer;
begin
  Result := -1;
  if Assigned(FMachine) then
    Result := FMachine.Call(CG_LAST_ATTACKER, []);
end;

function TQ3ClientGame.IsRunning: Boolean;
begin
  Result := Assigned(FMachine);
end;

procedure TQ3ClientGame.KeyEvent(AKey: Integer; ADown: Boolean);
begin
  if Assigned(FMachine) then
    FMachine.Call(CG_KEY_EVENT, [AKey, Ord(ADown)]);
end;

procedure TQ3ClientGame.MouseEvent(ADeltaX, ADeltaY: Integer);
begin
  if Assigned(FMachine) then
    FMachine.Call(CG_MOUSE_EVENT, [ADeltaX, ADeltaY]);
end;

procedure TQ3ClientGame.StopEventHandling;
const
  // cgEvent_t of cg_public.h
  CGAME_EVENT_NONE = 0;
begin
  if Assigned(FMachine) then
    FMachine.Call(CG_EVENT_HANDLING, [CGAME_EVENT_NONE]);
end;

end.
