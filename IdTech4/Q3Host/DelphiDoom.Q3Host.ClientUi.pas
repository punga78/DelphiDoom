{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the ui of a client                     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_InitUI,      }
{  CL_ShutdownUI, UI_GameCommand (cl_ui.c). Copyright (C) 1999-2005 Id         }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientUi;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Scanner.Q3.SourceHandles, DelphiDoom.Qvm.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.Services.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.ClientCdKey, DelphiDoom.Q3Host.ClientUi.Intf;

type
  /// <summary>
  ///   What the ui of a client works with: what is not given is not served, and a call of ui.qvm for it raises. The
  ///   CD key and the sources of the parser are not owned and must live longer than the ui
  /// </summary>
  TQ3ClientUiSettings = record
    State: IQ3HostClientState;
    Connection: IQ3HostUiConnection;
    CVars: IQ3CVarSystem;
    Arguments: IQ3CommandArguments;
    Buffer: IQ3CommandBuffer;
    Commands: IQ3CommandRegistry;
    /// <summary>May be nil: the file calls are then not served</summary>
    Files: IQ3HostFileSystem;
    Renderer: IQ3HostRenderer;
    Sound: IQ3HostSound;
    Cinematics: IQ3HostCinematics;
    ClientSystem: IQ3HostClientSystem;
    Keys: IQ3HostKeys;
    Lan: IQ3HostLan;
    /// <summary>May be nil: the CD key calls are then not served</summary>
    CdKey: TQ3ClientCdKey;
    /// <summary>May be nil: the calls of the precompiler are then not served</summary>
    Sources: TQ3SourceHandles;
    Print: IQ3HostConsole;
    Time: IQ3HostTime;
    Calendar: IQ3HostCalendar;
    Loader: TQ3UiLoader;
  end;

  /// <summary>cl_ui.c: the module ui of a client, the menus over the game</summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3ClientUi = class(TInterfacedObject, IQ3ClientUi)
  strict private
    const
      // UI_OLD_API_VERSION and UI_API_VERSION
      OLD_API_VERSION = 4;
      API_VERSION = 6;
    var
      FSettings: TQ3ClientUiSettings;
      FMachine: IQvmMachine;
    function CreateHost: IQ3SyscallHost;
  public
    /// <summary>EArgumentNilException when the keys, the clock or the loader are not there</summary>
    constructor Create(const ASettings: TQ3ClientUiSettings);
    /// <summary>EQ3ModuleErrorException (ERR_DROP) when ui.qvm speaks another version</summary>
    procedure Start(AInGameLoad: Boolean);
    /// <inheritdoc/>
    procedure Stop;
    /// <inheritdoc/>
    function IsRunning: Boolean;
    /// <inheritdoc/>
    function IsActive: Boolean;
    /// <inheritdoc/>
    function IsFullscreen: Boolean;
    /// <inheritdoc/>
    procedure Refresh;
    /// <inheritdoc/>
    procedure OpenMenu(AMenu: Integer);
    /// <inheritdoc/>
    procedure DrawConnectScreen(AOverlay: Boolean);
    /// <inheritdoc/>
    procedure KeyEvent(AKey: Integer; ADown: Boolean);
    /// <inheritdoc/>
    procedure MouseEvent(ADeltaX, ADeltaY: Integer);
    /// <inheritdoc/>
    function ConsoleCommand: Boolean;
  end;

implementation

uses
  DelphiDoom.Q3Host.Types, DelphiDoom.Q3Host.Opcodes, DelphiDoom.Q3Host.Factory,
  DelphiDoom.Q3Host.Client.Services, DelphiDoom.Q3Host.Client.Types;

resourcestring
  SNoUiMachine = 'The loader gave no machine for ui';
  SWrongUiVersion = 'User Interface is version %d, expected %d';

{ TQ3ClientUi }

constructor TQ3ClientUi.Create(const ASettings: TQ3ClientUiSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Keys) then
    raise EArgumentNilException.Create('ASettings.Keys');
  if not Assigned(ASettings.Time) then
    raise EArgumentNilException.Create('ASettings.Time');
  if not Assigned(ASettings.Loader) then
    raise EArgumentNilException.Create('ASettings.Loader');
  FSettings := ASettings;
end;

function TQ3ClientUi.CreateHost: IQ3SyscallHost;
var
  LServices: TQ3HostServices;
  LClientServices: TQ3HostClientServices;
begin
  LClientServices := Default(TQ3HostClientServices);
  LClientServices.State := FSettings.State;
  LClientServices.Connection := FSettings.Connection;
  LClientServices.Renderer := FSettings.Renderer;
  LClientServices.Sound := FSettings.Sound;
  LClientServices.Cinematics := FSettings.Cinematics;
  LClientServices.ClientSystem := FSettings.ClientSystem;
  LClientServices.Keys := FSettings.Keys;
  LClientServices.Lan := FSettings.Lan;
  LClientServices.CdKey := FSettings.CdKey;
  LClientServices.Sources := FSettings.Sources;
  LServices := Default(TQ3HostServices);
  LServices.CVars := FSettings.CVars;
  LServices.Arguments := FSettings.Arguments;
  LServices.Buffer := FSettings.Buffer;
  LServices.Commands := FSettings.Commands;
  LServices.Files := FSettings.Files;
  LServices.Calendar := FSettings.Calendar;
  LServices.Client := LClientServices;
  Result := TQ3HostFactory.CreateHostWithServices(TQ3Module.Ui, FSettings.Print, FSettings.Time, LServices);
end;

procedure TQ3ClientUi.Start(AInGameLoad: Boolean);
var
  LMachine: IQvmMachine;
  LVersion: Integer;
begin
  Stop;
  LMachine := FSettings.Loader(CreateHost);
  if not Assigned(LMachine) then
    raise EQ3HostException.Create(SNoUiMachine);
  LVersion := LMachine.Call(UI_GETAPIVERSION, []);
  if (LVersion <> OLD_API_VERSION) and (LVersion <> API_VERSION) then
    raise EQ3ModuleErrorException.CreateFmt(SWrongUiVersion, [LVersion, API_VERSION]);
  LMachine.Call(UI_INIT, [Ord(AInGameLoad)]);
  // only a ui that started is shut down later
  FMachine := LMachine;
end;

procedure TQ3ClientUi.Stop;
begin
  FSettings.Keys.SetCatcher(FSettings.Keys.GetCatcher and not Q3_KEYCATCH_UI);
  if not Assigned(FMachine) then
    Exit;
  // CL_Disconnect: a game that goes is not left paused by its menu
  if Assigned(FSettings.CVars) then
    FSettings.CVars.SetNumber('cl_paused', 0);
  try
    FMachine.Call(UI_SHUTDOWN, []);
  finally
    FMachine := nil;
  end;
end;

function TQ3ClientUi.IsRunning: Boolean;
begin
  Result := Assigned(FMachine);
end;

function TQ3ClientUi.IsActive: Boolean;
begin
  Result := Assigned(FMachine) and (FSettings.Keys.GetCatcher and Q3_KEYCATCH_UI <> 0);
end;

function TQ3ClientUi.IsFullscreen: Boolean;
begin
  Result := Assigned(FMachine) and (FMachine.Call(UI_IS_FULLSCREEN, []) <> 0);
end;

procedure TQ3ClientUi.Refresh;
begin
  if IsActive then
    FMachine.Call(UI_REFRESH, [FSettings.Time.Milliseconds]);
end;

procedure TQ3ClientUi.OpenMenu(AMenu: Integer);
begin
  if Assigned(FMachine) then
    FMachine.Call(UI_SET_ACTIVE_MENU, [AMenu]);
end;

procedure TQ3ClientUi.DrawConnectScreen(AOverlay: Boolean);
begin
  if Assigned(FMachine) then
    FMachine.Call(UI_DRAW_CONNECT_SCREEN, [Ord(AOverlay)]);
end;

procedure TQ3ClientUi.KeyEvent(AKey: Integer; ADown: Boolean);
begin
  if Assigned(FMachine) then
    FMachine.Call(UI_KEY_EVENT, [AKey, Ord(ADown)]);
end;

procedure TQ3ClientUi.MouseEvent(ADeltaX, ADeltaY: Integer);
begin
  if Assigned(FMachine) then
    FMachine.Call(UI_MOUSE_EVENT, [ADeltaX, ADeltaY]);
end;

function TQ3ClientUi.ConsoleCommand: Boolean;
begin
  Result := Assigned(FMachine) and (FMachine.Call(UI_CONSOLE_COMMAND, [FSettings.Time.Milliseconds]) <> 0);
end;

end.
