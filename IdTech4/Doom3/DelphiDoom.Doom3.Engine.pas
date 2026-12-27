{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - composition root of the engine        }
{                                                                              }
{  Port of Doom 3 (id Software): the objects that framework\Common.cpp uses as }
{  globals, built and connected in the order idCommon needs them.              }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.Engine;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Host.Common, DelphiDoom.D3Host.Session,
  DelphiDoom.D3Host.KeyInput, DelphiDoom.D3Host.Lifecycle, DelphiDoom.D3Host.Input.Intf,
  DelphiDoom.D3Game.Composition, DelphiDoom.Doom3.Types, DelphiDoom.Doom3.CVars, DelphiDoom.Doom3.Files,
  DelphiDoom.Doom3.EngineLog, DelphiDoom.Doom3.EngineLinks, DelphiDoom.Doom3.EngineSteps,
  DelphiDoom.Doom3.ProcessSystem, DelphiDoom.Doom3.HeadlessStubs, DelphiDoom.Doom3.DeclSubsystem,
  DelphiDoom.Doom3.EngineSound, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.InputFeed.Intf, DelphiDoom.D3Host.SystemInput,
  DelphiDoom.D3Host.SessionMenu, DelphiDoom.Doom3.SessionGuis, DelphiDoom.Doom3.SessionSounds,
  DelphiDoom.D3Backend.FloatMask, DelphiDoom.Doom3.SessionSaves, DelphiDoom.Doom3.SaveGameCommands,
  DelphiDoom.D3Host.Console, DelphiDoom.Doom3.EngineConsole;

type
  /// <summary>
  ///   The engine of a program without a window: console (cmd and cvars), file system, declarations,
  ///   <c>idCommon</c>, keys, usercmd, session, life cycle and the game. One <c>Init</c> and one <c>Shutdown</c> per
  ///   object; <c>RunFrame</c> runs one tic and one frame.
  /// </summary>
  TD3Engine = class
  strict private
    // made first and freed last: everything of the engine runs with the exceptions masked
    FFloatMask: TD3FloatMask;
    FConsole: TIdTech4Console;
    FLog: TD3EngineLog;
    FLinks: TD3EngineLinks;
    FCommon: TD3CommonHost;
    FSteps: TD3EngineSteps;
    FSession: TD3Session;
    FKeys: TD3KeyInput;
    FLifecycle: TD3Lifecycle;
    FSound: TD3EngineSound;
    // the interfaces keep the counted objects alive
    FLogRef: IInterface;
    FLinksRef: IInterface;
    FStepsRef: IInterface;
    FSessionRef: IInterface;
    FKeysRef: IInterface;
    FUsercmdRef: ID3UsercmdGenerator;
    FLifecycleRef: IInterface;
    FSoundRef: IInterface;
    FFiles: IIdLibFileSystem;
    // not counted: the steps, the sound and the life cycle keep it alive
    FDeclarations: TD3DeclSubsystem;
    // the menus of the session: the session keeps them alive
    FSessionMenu: TD3SessionMenu;
    FSessionGuis: TD3SessionGuis;
    FSessionSounds: TD3SessionSounds;
    FSessionSoundsRef: IInterface;
    // the session keeps it alive
    FSessionSaves: TD3SessionSaves;
    // saveGame and loadGame (registered on the console; freed after the shutdown, before the session)
    FSaveGameCommands: TD3SaveGameCommands;
    FInitialized: Boolean;
    // the input of the system on the injected source (nil: no devices, no events)
    FInput: TD3SystemInput;
    FInputDevices: ID3InputDevices;
    FEventSource: ID3EventSource;
    // the console that idCommon prints to (made before the console) and the console (idConsoleLocal)
    FEngineConsole: TD3EngineConsole;
    FEngineConsoleRef: IInterface;
    FGameConsole: TD3Console;
    FGameConsoleRef: IInterface;
    procedure BuildConsole(const ACVars: TD3EngineCVars; const AFiles: TD3EngineFiles);
    procedure BuildSessionMenu(const ACVars: TD3EngineCVars; const AFiles: TD3EngineFiles);
    procedure BuildCommon(const AEnvironment: TD3EngineEnvironment; const AFiles: TD3EngineFiles;
      const ACVars: TD3EngineCVars; const ASystem: TD3ProcessSystem; const AStubs: TD3HeadlessStubs);
    procedure BuildInput(const ACVars: TD3EngineCVars; const AStubs: TD3HeadlessStubs);
    procedure BuildLifecycle(const AFiles: TD3EngineFiles; const ACVars: TD3EngineCVars;
      const ASystem: TD3ProcessSystem; const AStubs: TD3HeadlessStubs; const ADeclarations: TD3DeclSubsystem);
    function GetGame: TD3GameComposition;
    function GetDeclManager: IDeclManager;
  public
    /// <summary>
    ///   Builds every object of the engine; nothing is started. With a source of input events (<c>AInput</c>: a file
    ///   of recorded events, a window) the keyboard and the mouse reach the event loop (the bindings) and the usercmd
    ///   generator, whose commands the player reads; without one (nil) there are no events and the player reads the
    ///   synthetic usercmds of <c>testUsercmd</c>.
    /// </summary>
    constructor Create(const AEnvironment: TD3EngineEnvironment; const AInput: ID3InputFeed = nil);
    destructor Destroy; override;
    /// <summary>
    ///   <c>idCommonLocal::Init</c> with the arguments without the program name (<c>+set</c>, <c>+map</c>...). The
    ///   <c>+</c> commands run in the first frame.
    /// </summary>
    procedure Init(const AArguments: TArray<AnsiString>);
    /// <summary>One 60 Hz tic and one <c>idCommonLocal::Frame</c></summary>
    procedure RunFrame;
    /// <summary><c>idCommonLocal::Shutdown</c>; harmless the second time and before <c>Init</c></summary>
    procedure Shutdown;
    /// <summary>
    ///   What runs after every map is loaded and its player spawned, before its first frame (nil: nothing); an
    ///   exception unloads the map and goes on to the command that loaded it
    /// </summary>
    procedure SetMapLoaded(const AMapLoaded: TProc<TD3GameComposition>);
    /// <summary>The session</summary>
    property Session: TD3Session read FSession;
    /// <summary>The parts of <c>idCommon</c></summary>
    property Common: TD3CommonHost read FCommon;
    /// <summary>The game (nil before <c>Init</c> and after <c>Shutdown</c>)</summary>
    property Game: TD3GameComposition read GetGame;
    /// <summary>The sound system, its cache and its devices</summary>
    property Sound: TD3EngineSound read FSound;
    /// <summary>The file system of the game (pk4 and folders), for the guis of the summary</summary>
    property Files: IIdLibFileSystem read FFiles;
    /// <summary>The manager of the declarations (raises before Init), for the guis of the summary</summary>
    property DeclManager: IDeclManager read GetDeclManager;
    /// <summary>The input of the system (nil without a source of events)</summary>
    property Input: TD3SystemInput read FInput;
    /// <summary>The keys and their bindings</summary>
    property Keys: TD3KeyInput read FKeys;
    /// <summary>The pull-down console (idConsoleLocal, not drawn)</summary>
    property Console: TD3Console read FGameConsole;
    /// <summary>The menus of the session (main menu, intro, loading guis)</summary>
    property SessionMenu: TD3SessionMenu read FSessionMenu;
    /// <summary>The guis of the session and what they drew on the screen</summary>
    property SessionGuis: TD3SessionGuis read FSessionGuis;
    /// <summary>The sounds the menus asked</summary>
    property SessionSounds: TD3SessionSounds read FSessionSounds;
    /// <summary>The saves of the session (the autosaves, the restarts, the saves and loads of the menus)</summary>
    property SessionSaves: TD3SessionSaves read FSessionSaves;
  end;

implementation

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.D3Host.Factory, DelphiDoom.D3Host.UsercmdGen,
  DelphiDoom.D3Host.Lifecycle.Intf, DelphiDoom.Doom3.ConsoleSubsystem, DelphiDoom.Doom3.HostControls,
  DelphiDoom.Doom3.SessionUsercmds, DelphiDoom.D3Game.Local, DelphiDoom.D3Host.SessionMenu.Types,
  DelphiDoom.Doom3.SessionMenuHost, DelphiDoom.Doom3.SessionSaveFiles, DelphiDoom.Doom3.ConsoleServices,
  DelphiDoom.D3Host.EditField;

const
  SGameName = 'DOOM 3';
  SVersion = 'DOOM 3 headless (DelphiDoom)';

constructor TD3Engine.Create(const AEnvironment: TD3EngineEnvironment; const AInput: ID3InputFeed);
var
  LFiles: TD3EngineFiles;
  LFilesRef: IIdLibFileSystem;
  LCVars: TD3EngineCVars;
  LCVarsRef: ID3CommonCVars;
  LSystem: TD3ProcessSystem;
  LSystemRef: ID3CommonSystem;
  LStubs: TD3HeadlessStubs;
  LStubsRef: ID3Subsystem;
  LDeclarations: TD3DeclSubsystem;
  LDeclarationsRef: ID3Subsystem;
begin
  inherited Create;
  // as the original: every floating point exception is masked and a degenerate case goes on with its NaN
  FFloatMask := TD3FloatMask.Create;
  FLog := TD3EngineLog.Create;
  FLogRef := FLog;
  // "exec" reads from the file system, which finds nothing before it is started
  LFiles := TD3EngineFiles.Create(AEnvironment.Disk, AEnvironment.DiskWriter);
  LFilesRef := LFiles;
  FFiles := LFilesRef;
  FConsole := TIdTech4Console.Create(FLog, nil, LFilesRef);
  LFiles.Attach(FConsole.CVars);
  LCVars := TD3EngineCVars.Create(FConsole.CVars);
  LCVarsRef := LCVars;
  LStubs := TD3HeadlessStubs.Create;
  LStubsRef := LStubs;
  FInputDevices := LStubs;
  // the events of a script (-guievents) or none: there are no devices; a source of input (-events) comes first
  if Assigned(AEnvironment.Events) then
    FEventSource := AEnvironment.Events
  else
    FEventSource := LStubs;
  if Assigned(AInput) then
  begin
    FInput := TD3SystemInput.Create(AInput);
    FInputDevices := FInput;
    FEventSource := FInput;
  end;
  LSystem := TD3ProcessSystem.Create(AEnvironment.Clock, AEnvironment.Output, FInput);
  LSystemRef := LSystem;
  FLinks := TD3EngineLinks.Create;
  FLinksRef := FLinks;
  FEngineConsole := TD3EngineConsole.Create;
  FEngineConsoleRef := FEngineConsole;

  BuildCommon(AEnvironment, LFiles, LCVars, LSystem, LStubs);
  BuildInput(LCVars, LStubs);

  LDeclarations := TD3DeclSubsystem.Create(LFiles, FLog);
  LDeclarationsRef := LDeclarations;
  FDeclarations := LDeclarations;
  FSound := TD3EngineSound.Create(LFiles, LDeclarations, FLog, AEnvironment.Sound, AEnvironment.SoundDevice);
  FSoundRef := FSound as IInterface;
  // the sound shaders load their samples into the cache of the sound when they are read
  LDeclarations.UseSampleCatalog(FSound.SampleCatalog, FSound.FileProbe);
  FSteps := TD3EngineSteps.Create(LCVars, FConsole.CVars, FConsole.Commands, LFilesRef, LDeclarations, FLinks,
    FLog, AnsiString(AEnvironment.BasePath), AnsiString(AEnvironment.SavePath), FSound);
  FStepsRef := FSteps;
  FSession := TD3Session.Create(FCommon.State, FLinks, FLinks, FLinks);
  FSessionRef := FSession as IInterface;
  FSteps.Attach(FSession, FCommon.Printer);
  BuildConsole(LCVars, LFiles);

  BuildLifecycle(LFiles, LCVars, LSystem, LStubs, LDeclarations);
  FLinks.Attach(FLifecycle, FKeys, FSession);
  FLinks.SetUsercmd(FUsercmdRef);
  if Assigned(FInput) then
  begin
    FInput.Attach(FCommon.State, FCommon.Printer);
    FSteps.UseUsercmds(TD3SessionUsercmds.Create(FUsercmdRef, LCVars));
  end;
  BuildSessionMenu(LCVars, LFiles);
end;

procedure TD3Engine.BuildConsole(const ACVars: TD3EngineCVars; const AFiles: TD3EngineFiles);
var
  LServices: TD3ConsoleServices;
  LServicesRef: IInterface;
  LField: TD3EditFieldEnvironment;
begin
  LServices := TD3ConsoleServices.Create(FCommon);
  LServicesRef := LServices;
  LField.Keys := FKeys;
  LField.Clipboard := LServices;
  LField.Printer := FCommon.Printer;
  LField.Commands := FConsole.Commands;
  LField.CVars := ACVars;
  FGameConsole := TD3Console.Create(FCommon.State, FConsole.Commands, FConsole.Buffer, FCommon.Printer, LServices,
    FKeys, FKeys, ACVars, ACVars, LServices, LServices, FSession, AFiles, LField);
  FGameConsoleRef := FGameConsole as IInterface;
  // ID_CONSOLE_LOCK of a release build of Windows: com_allowConsole or Ctrl+Alt
  FGameConsole.Locked := True;
  FEngineConsole.Attach(FGameConsole, FGameConsole);
  FLinks.SetConsole(FGameConsole);
end;

procedure TD3Engine.BuildSessionMenu(const ACVars: TD3EngineCVars; const AFiles: TD3EngineFiles);
var
  LServices: TD3SessionMenuServices;
  LGuisRef: IInterface;
begin
  FSessionGuis := TD3SessionGuis.Create(FFiles,
    function: IDeclFinder
    begin
      Result := FDeclarations.Manager;
    end);
  LGuisRef := FSessionGuis;
  FSessionSounds := TD3SessionSounds.Create;
  FSessionSoundsRef := FSessionSounds;
  LServices := Default(TD3SessionMenuServices);
  LServices.Guis := FSessionGuis;
  LServices.Screen := FSessionGuis;
  LServices.Host := TD3SessionMenuHost.Create(FSession, FLifecycle, FSessionGuis,
    function: TD3GameLocal
    begin
      Result := nil;
      if Assigned(FStepsRef) and Assigned(FSteps.Game) then
        Result := FSteps.Game.Game;
    end);
  LServices.Sounds := FSessionSounds;
  LServices.CVars := ACVars;
  LServices.Values := ACVars;
  LServices.Buffer := FConsole.Buffer;
  LServices.Printer := FCommon.Printer;
  LServices.Usercmd := FUsercmdRef;
  LServices.Bindings := FKeys;
  LServices.SaveFiles := TD3SessionSaveFiles.Create(AFiles, ACVars);
  LServices.ConsoleActive :=
    function: Boolean
    begin
      Result := Assigned(FGameConsoleRef) and FGameConsole.Active;
    end;
  FSessionMenu := TD3SessionMenu.Create(FCommon.State, LServices);
  FSession.AttachMenu(FSessionMenu);
  // the autosave of the start of the maps, the restart of the restart menu and the saves of the menus
  FSessionSaves := TD3SessionSaves.Create(AFiles,
    function: TD3GameComposition
    begin
      Result := nil;
      if Assigned(FStepsRef) then
        Result := FSteps.Game;
    end,
    function: IDeclFinder
    begin
      Result := FDeclarations.Manager;
    end,
    function(const AId: AnsiString): AnsiString
    begin
      Result := FSessionGuis.LanguageString(AId);
    end, FCommon.Printer);
  FSession.AttachSaves(FSessionSaves);
  FSaveGameCommands := TD3SaveGameCommands.Create(FSession,
    function(const AId: AnsiString): AnsiString
    begin
      Result := FSessionGuis.LanguageString(AId);
    end, FCommon.Printer);
  FSteps.AttachSaveGameCommands(FSaveGameCommands);
end;

procedure TD3Engine.BuildCommon(const AEnvironment: TD3EngineEnvironment; const AFiles: TD3EngineFiles;
  const ACVars: TD3EngineCVars; const ASystem: TD3ProcessSystem; const AStubs: TD3HeadlessStubs);
var
  LServices: TD3HostServices;
begin
  LServices := Default(TD3HostServices);
  LServices.CVars := ACVars;
  LServices.Settings := ACVars;
  LServices.System := ASystem;
  LServices.Console := FEngineConsole;
  LServices.Session := FLinks;
  LServices.Render := AStubs;
  LServices.Files := AFiles;
  LServices.Calendar := ASystem;
  LServices.Lifecycle := FLinks;
  LServices.Buffer := FConsole.Buffer;
  LServices.Keys := FLinks;
  LServices.Events := FEventSource;
  LServices.Journal := ACVars;
  FCommon := TD3HostFactory.CreateCommon(LServices);
  FLog.Attach(FCommon.Printer, FCommon.Diagnostics);
end;

procedure TD3Engine.BuildInput(const ACVars: TD3EngineCVars; const AStubs: TD3HeadlessStubs);
var
  LUsercmd: TD3UsercmdGen;
begin
  FKeys := TD3KeyInput.Create(FConsole.Commands, FConsole.Buffer, FCommon.Printer, AStubs, ACVars);
  FKeysRef := FKeys as IInterface;
  LUsercmd := TD3UsercmdGen.Create(FCommon.State, ACVars, FKeys, FInputDevices, AStubs, FCommon.Errors, AStubs);
  FUsercmdRef := LUsercmd;
  FKeys.SetUsercmd(LUsercmd);
end;

procedure TD3Engine.BuildLifecycle(const AFiles: TD3EngineFiles; const ACVars: TD3EngineCVars;
  const ASystem: TD3ProcessSystem; const AStubs: TD3HeadlessStubs; const ADeclarations: TD3DeclSubsystem);
var
  LControls: TD3HostControls;
  LServices: TD3LifecycleServices;
begin
  LControls := TD3HostControls.Create(FCommon);
  LServices := Default(TD3LifecycleServices);
  LServices.IdLib := AStubs;
  LServices.CmdSystem := TD3ConsoleSubsystem.Create(FConsole);
  LServices.CVarSystem := AStubs;
  LServices.Decl := ADeclarations;
  LServices.UI := AStubs;
  LServices.Render := AStubs;
  LServices.Keys := FKeys;
  LServices.Console := FEngineConsole;
  LServices.Usercmd := FUsercmdRef;
  LServices.Session := FSession;
  LServices.Screen := FSession;
  LServices.Sound := FSound;
  LServices.Net := AStubs;
  LServices.FileSetup := AFiles;
  LServices.Files := AFiles;
  LServices.Events := LControls;
  LServices.Sys := ASystem;
  LServices.System := ASystem;
  LServices.CVarServices := ACVars;
  LServices.CVarValues := ACVars;
  LServices.CommonCVars := ACVars;
  LServices.Buffer := FConsole.Buffer;
  LServices.CommandLine := FCommon.CommandLine;
  LServices.Warnings := LControls;
  LServices.LogFile := FCommon.Printer;
  LServices.Printer := FCommon.Printer;
  LServices.Errors := FCommon.Errors;
  LServices.Language := AStubs;
  LServices.Startup := FSteps;
  LServices.FrameSteps := AStubs;
  FLifecycle := TD3Lifecycle.Create(FCommon.State, LServices, SGameName, SVersion);
  FLifecycleRef := FLifecycle as IInterface;
end;

destructor TD3Engine.Destroy;
begin
  Shutdown;
  if Assigned(FLinks) then
  begin
    FLinks.Attach(nil, nil, nil);
    FLinks.SetUsercmd(nil);
    FLinks.SetGame(nil);
  end;
  if Assigned(FInput) then
    FInput.Attach(nil, nil);
  // the commands hold the session; after the shutdown no command runs (the console keeps only their methods)
  FreeAndNil(FSaveGameCommands);
  // the life cycle holds the services; the game goes with the steps
  FLifecycleRef := nil;
  // the console holds the keys, the session and the printer of idCommon
  if Assigned(FLinks) then
    FLinks.SetConsole(nil);
  if Assigned(FEngineConsole) then
    FEngineConsole.Detach;
  FGameConsoleRef := nil;
  FStepsRef := nil;
  FSessionRef := nil;
  FUsercmdRef := nil;
  FKeysRef := nil;
  FSessionSoundsRef := nil;
  // after the game: the samples of the cache are those of its emitters
  FSoundRef := nil;
  if Assigned(FLog) then
    FLog.Detach;
  FCommon.Free;
  FLinksRef := nil;
  FEngineConsoleRef := nil;
  FConsole.Free;
  FLogRef := nil;
  FFloatMask.Free;
  inherited Destroy;
end;

function TD3Engine.GetDeclManager: IDeclManager;
begin
  Result := FDeclarations.Manager;
end;

function TD3Engine.GetGame: TD3GameComposition;
begin
  Result := nil;
  if Assigned(FStepsRef) then
    Result := FSteps.Game;
end;

procedure TD3Engine.Init(const AArguments: TArray<AnsiString>);
begin
  FInitialized := True;
  FLifecycle.Init(AArguments);
end;

procedure TD3Engine.RunFrame;
begin
  FLifecycle.SingleAsyncTic;
  FLifecycle.Frame;
end;

procedure TD3Engine.Shutdown;
begin
  // a fatal error of idCommon has already done it
  if FInitialized and not FLifecycle.ShuttingDown then
    FLifecycle.Shutdown;
end;

procedure TD3Engine.SetMapLoaded(const AMapLoaded: TProc<TD3GameComposition>);
begin
  FLinks.SetMapLoaded(AMapLoaded);
end;

end.
