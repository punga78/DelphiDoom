{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the steps of idCommon::Init           }
{                                                                              }
{  Port of Doom 3 (id Software): of framework\Common.cpp (LoadGameDLL,         }
{  UnloadGameDLL, InitCommands) and of framework\Session.cpp (Session_Map_f)   }
{  what a program without a window needs; the game command damage             }
{  (Cmd_Damage_f). The game is not a DLL: it is the composition of the game    }
{  library.                                                                    }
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
unit DelphiDoom.Doom3.EngineSteps;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.Console.CmdSystem.Intf,
  DelphiDoom.Console.CVar.Intf, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Lifecycle.Intf,
  DelphiDoom.D3Host.Session, DelphiDoom.D3Game.Composition, DelphiDoom.Doom3.CVars,
  DelphiDoom.Doom3.DeclSubsystem, DelphiDoom.Doom3.EngineLinks, DelphiDoom.Doom3.EngineSound,
  DelphiDoom.D3Game.SysCmds.Script, DelphiDoom.D3Game.Usercmds.Intf, DelphiDoom.D3Game.HudGuis.Intf,
  DelphiDoom.Doom3.HudGuis, DelphiDoom.Doom3.SaveGameCommands, DelphiDoom.D3Game.ViewScreen.Intf,
  DelphiDoom.Doom3.ViewScreen;

type
  /// <summary>
  ///   What <c>idCommonLocal::Init</c> does that the host library leaves to the program: the cvars, the <c>map</c>
  ///   command and the load and unload of the game. The renderer, the language and the machine spec are not there.
  /// </summary>
  TD3EngineSteps = class(TInterfacedObject, ID3StartupSteps)
  strict private
    FEngineCVars: TD3EngineCVars;
    FEngineCVarsRef: ID3CommonCVars;
    FCVars: ICVarSystem;
    FCommands: ICmdCommands;
    FFiles: IIdLibFileSystem;
    FDeclarations: TD3DeclSubsystem;
    FDeclarationsRef: ID3Subsystem;
    FLinks: TD3EngineLinks;
    FLog: IIdLibLog;
    FPrinter: ID3Printer;
    FBasePath: AnsiString;
    FSavePath: AnsiString;
    FSession: TD3Session;
    FGame: TD3GameComposition;
    FSound: TD3EngineSound;
    FScriptCommand: TD3ScriptCommand;
    FUsercmds: ID3UsercmdSource;
    // the class reference is for the summary, the interface keeps the object alive (the game holds it too)
    FHudGuis: TD3HudGuis;
    FHudGuisRef: ID3HudGuis;
    // uiManager of the guis of the entities: a manager of its own, so that the counts of the hud do not change
    FEntityGuis: TD3HudGuis;
    FEntityGuisRef: ID3HudGuis;
    // saveGame and loadGame of the session (not owned)
    FSaveGameCommands: TD3SaveGameCommands;
    // the screen of the view of the player, over the gui model of the hud (the class for the summary, as above)
    FViewScreen: TD3ViewScreen;
    FViewScreenRef: ID3ViewScreen;
    procedure MapCommand(const AArgs: TIdCmdArgs);
    procedure DisconnectCommand(const AArgs: TIdCmdArgs);
    procedure DamageCommand(const AArgs: TIdCmdArgs);
    procedure ScriptCommand(const AArgs: TIdCmdArgs);
    procedure GiveCommand(const AArgs: TIdCmdArgs);
    procedure SpawnCommand(const AArgs: TIdCmdArgs);
    procedure TestUsercmdCommand(const AArgs: TIdCmdArgs);
    procedure TestDamageCommand(const AArgs: TIdCmdArgs);
    procedure NotargetCommand(const AArgs: TIdCmdArgs);
    procedure TriggerCommand(const AArgs: TIdCmdArgs);
  public
    /// <summary>
    ///   The links are not owned. <c>ABasePath</c> and <c>ASavePath</c> are the defaults of <c>fs_basepath</c> and
    ///   <c>fs_savepath</c>. The sound (not owned, may be nil: a game without sound) gives its world to the game.
    /// </summary>
    constructor Create(const AEngineCVars: TD3EngineCVars; const ACVars: ICVarSystem; const ACommands: ICmdCommands;
      const AFiles: IIdLibFileSystem; const ADeclarations: TD3DeclSubsystem; const ALinks: TD3EngineLinks;
      const ALog: IIdLibLog; const ABasePath, ASavePath: AnsiString; const ASound: TD3EngineSound = nil);
    destructor Destroy; override;
    /// <summary>The session of the <c>map</c> command and the printer of its messages</summary>
    procedure Attach(const ASession: TD3Session; const APrinter: ID3Printer);
    /// <summary>
    ///   The usercmds that the game built by <c>LoadGameDLL</c> gives its player (the usercmd generator of the
    ///   session); nil (the default) leaves the synthetic ones of <c>testUsercmd</c>
    /// </summary>
    procedure UseUsercmds(const ASource: ID3UsercmdSource);
    /// <summary>The commands saveGame and loadGame (not owned), registered by InitCommands; nil: none</summary>
    procedure AttachSaveGameCommands(const ACommands: TD3SaveGameCommands);
    /// <summary>The game (nil before <c>LoadGameDLL</c> and after <c>UnloadGameDLL</c>)</summary>
    property Game: TD3GameComposition read FGame;
    /// <summary>The guis of the hud (nil before <c>LoadGameDLL</c> and after <c>UnloadGameDLL</c>)</summary>
    property HudGuis: TD3HudGuis read FHudGuis;
    /// <summary>The guis of the entities (nil before <c>LoadGameDLL</c> and after <c>UnloadGameDLL</c>)</summary>
    property EntityGuis: TD3HudGuis read FEntityGuis;
    /// <summary>
    ///   The screen of the view of the player (nil before <c>LoadGameDLL</c> and after <c>UnloadGameDLL</c>)
    /// </summary>
    property ViewScreen: TD3ViewScreen read FViewScreen;
    { ID3StartupSteps }
    /// <summary>Nothing: the code is Pascal only</summary>
    procedure InitSIMD;
    /// <summary>Registers the cvars of the engine</summary>
    procedure RegisterStaticVars;
    /// <summary>Registers the commands <c>map</c>, <c>disconnect</c>, the saves and those of the game</summary>
    procedure InitCommands;
    /// <summary>Nothing: the dictionary is not ported</summary>
    procedure InitLanguageDict;
    /// <summary>Nothing: there is no renderer</summary>
    procedure InitRenderSystem;
    /// <summary>Builds the game</summary>
    procedure LoadGameDLL;
    /// <summary>Frees the game; harmless without one</summary>
    procedure UnloadGameDLL;
    /// <summary>Nothing: not ported</summary>
    procedure SetMachineSpec;
    /// <summary>Nothing: not ported</summary>
    procedure ExecMachineSpec;
    /// <summary>Nothing: there is no screen</summary>
    procedure PrintLoadingMessage(const AText: AnsiString);
  end;

implementation

uses
  DelphiDoom.Console.CmdSystem.Types, DelphiDoom.D3Sound.Intf, DelphiDoom.D3Game.SysCmds.Damage,
  DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.D3Game.SysCmds.Spawn, DelphiDoom.D3Game.TestUsercmds,
  DelphiDoom.D3Game.SysCmds.TestDamage, DelphiDoom.D3Game.SysCmds.Notarget, DelphiDoom.D3Game.SysCmds.Trigger,
  DelphiDoom.D3Render.ModelFactory, DelphiDoom.D3Render.ModelResolution.Intf, DelphiDoom.D3Render.ParticleFactory,
  DelphiDoom.Doom3.Md5RenderModels, DelphiDoom.Doom3.StaticFileModels, DelphiDoom.Console.CVar.Variable;

const
  SSkipParticles = 'r_skipParticles';
  SMapCommand = 'map';
  SMapDescription = 'loads a map';
  SDisconnectCommand = 'disconnect';
  SDisconnectDescription = 'disconnects from a game';
  SMapFolder = 'maps/';
  SMapExtension = '.map';
  SCantFindMap = 'Can''t find map %s';

constructor TD3EngineSteps.Create(const AEngineCVars: TD3EngineCVars; const ACVars: ICVarSystem;
  const ACommands: ICmdCommands; const AFiles: IIdLibFileSystem; const ADeclarations: TD3DeclSubsystem;
  const ALinks: TD3EngineLinks; const ALog: IIdLibLog; const ABasePath, ASavePath: AnsiString;
  const ASound: TD3EngineSound);
begin
  inherited Create;
  FScriptCommand := TD3ScriptCommand.Create;
  FSound := ASound;
  FEngineCVars := AEngineCVars;
  FEngineCVarsRef := AEngineCVars;
  FCVars := ACVars;
  FCommands := ACommands;
  FFiles := AFiles;
  FDeclarations := ADeclarations;
  FDeclarationsRef := ADeclarations;
  FLinks := ALinks;
  FLog := ALog;
  FBasePath := ABasePath;
  FSavePath := ASavePath;
end;

destructor TD3EngineSteps.Destroy;
begin
  UnloadGameDLL;
  FreeAndNil(FScriptCommand);
  inherited Destroy;
end;

procedure TD3EngineSteps.Attach(const ASession: TD3Session; const APrinter: ID3Printer);
begin
  FSession := ASession;
  FPrinter := APrinter;
end;

procedure TD3EngineSteps.UseUsercmds(const ASource: ID3UsercmdSource);
begin
  FUsercmds := ASource;
end;

procedure TD3EngineSteps.AttachSaveGameCommands(const ACommands: TD3SaveGameCommands);
begin
  FSaveGameCommands := ACommands;
end;

procedure TD3EngineSteps.MapCommand(const AArgs: TIdCmdArgs);
var
  LName: string;
  LData: TIdLibFileData;
begin
  LName := string(AArgs.Argv(1));
  if (LName = '') or not Assigned(FSession) then
    Exit;
  // idStr::StripFileExtension
  LName := ChangeFileExt(LName, '');
  if not FFiles.TryReadFile(AnsiString(SMapFolder + LName + SMapExtension), False, LData) then
  begin
    FPrinter.Printf(AnsiString(Format(SCantFindMap, [SMapFolder + LName + SMapExtension])) + #10);
    Exit;
  end;
  FSession.Map(AnsiString(SMapFolder + LName));
end;

procedure TD3EngineSteps.DisconnectCommand(const AArgs: TIdCmdArgs);
begin
  // Session_Disconnect_f: stop, then the main menu
  if Assigned(FSession) then
    FSession.Disconnect;
end;

procedure TD3EngineSteps.DamageCommand(const AArgs: TIdCmdArgs);
begin
  // a command of the game: nothing while there is no game
  if Assigned(FGame) then
    TD3DamageCommand.Execute(FGame.Game, AArgs);
end;

procedure TD3EngineSteps.ScriptCommand(const AArgs: TIdCmdArgs);
begin
  // a command of the game: nothing while there is no game
  if Assigned(FGame) then
    FScriptCommand.Execute(FGame.Game, FGame.Game, FGame.Machine, AArgs);
end;

procedure TD3EngineSteps.GiveCommand(const AArgs: TIdCmdArgs);
begin
  // a command of the game: nothing while there is no game
  if Assigned(FGame) then
    TD3GiveCommand.Execute(FGame.Game, FGame.Game, FGame.Machine.Events, AArgs);
end;

procedure TD3EngineSteps.SpawnCommand(const AArgs: TIdCmdArgs);
begin
  // a command of the game: nothing while there is no game
  if Assigned(FGame) then
    TD3SpawnCommand.Execute(FGame.Game, AArgs);
end;

procedure TD3EngineSteps.TestUsercmdCommand(const AArgs: TIdCmdArgs);
begin
  if Assigned(FGame) and not FGame.TestUsercmds.Execute(AArgs) and Assigned(FPrinter) then
    FPrinter.Printf(AnsiString(TD3TestUsercmds.CommandDescription) + #10);
end;

procedure TD3EngineSteps.TestDamageCommand(const AArgs: TIdCmdArgs);
begin
  // a test aid of the game (not in the original): nothing while there is no game
  if Assigned(FGame) then
    TD3TestDamageCommand.Execute(FGame.Game, AArgs);
end;

procedure TD3EngineSteps.NotargetCommand(const AArgs: TIdCmdArgs);
begin
  // a command of the game: nothing while there is no game
  if Assigned(FGame) then
    TD3NotargetCommand.Execute(FGame.Game, AArgs);
end;

procedure TD3EngineSteps.TriggerCommand(const AArgs: TIdCmdArgs);
begin
  // a command of the game: nothing while there is no game
  if Assigned(FGame) then
    TD3TriggerCommand.Execute(FGame.Game, AArgs);
end;

procedure TD3EngineSteps.InitSIMD;
begin
end;

procedure TD3EngineSteps.RegisterStaticVars;
begin
  FEngineCVars.RegisterEngineCVars(FBasePath, FSavePath);
end;

procedure TD3EngineSteps.InitCommands;
begin
  FCommands.AddCommand(SMapCommand, MapCommand, CMD_FL_SYSTEM, SMapDescription);
  FCommands.AddCommand(SDisconnectCommand, DisconnectCommand, CMD_FL_SYSTEM, SDisconnectDescription);
  if Assigned(FSaveGameCommands) then
    FSaveGameCommands.Register(FCommands);
  FCommands.AddCommand(TD3DamageCommand.CommandName, DamageCommand, CMD_FL_GAME or CMD_FL_CHEAT,
    TD3DamageCommand.CommandDescription);
  FCommands.AddCommand(TD3ScriptCommand.CommandName, ScriptCommand, CMD_FL_GAME or CMD_FL_CHEAT,
    TD3ScriptCommand.CommandDescription);
  FCommands.AddCommand(TD3GiveCommand.CommandName, GiveCommand, CMD_FL_GAME or CMD_FL_CHEAT,
    TD3GiveCommand.CommandDescription);
  FCommands.AddCommand(TD3SpawnCommand.CommandName, SpawnCommand, CMD_FL_GAME or CMD_FL_CHEAT,
    TD3SpawnCommand.CommandDescription);
  FCommands.AddCommand(TD3TestUsercmds.CommandName, TestUsercmdCommand, CMD_FL_GAME or CMD_FL_CHEAT,
    TD3TestUsercmds.CommandDescription);
  FCommands.AddCommand(TD3TestDamageCommand.CommandName, TestDamageCommand, CMD_FL_GAME or CMD_FL_CHEAT,
    TD3TestDamageCommand.CommandDescription);
  FCommands.AddCommand(TD3NotargetCommand.CommandName, NotargetCommand, CMD_FL_GAME or CMD_FL_CHEAT,
    TD3NotargetCommand.CommandDescription);
  FCommands.AddCommand(TD3TriggerCommand.CommandName, TriggerCommand, CMD_FL_GAME or CMD_FL_CHEAT,
    TD3TriggerCommand.CommandDescription);
end;

procedure TD3EngineSteps.InitLanguageDict;
begin
end;

procedure TD3EngineSteps.InitRenderSystem;
begin
end;

procedure TD3EngineSteps.LoadGameDLL;
var
  LSoundWorld: ID3SoundWorld;
  LResolution: ID3RenderModelResolution;
  LSkip: TCVar;
begin
  LSoundWorld := nil;
  if Assigned(FSound) then
    LSoundWorld := FSound.World;
  // the triangles of the surfaces of the .proc: the frontend of the render world makes light triangles and shadow
  // volumes (the warnings of the silhouette edges are DWarning, printed only in developer mode: not here); the game
  // presents its entities to the render world after every frame, with the render models of its MD5 meshes
  FGame := TD3GameComposition.Create(FFiles, FLog, FDeclarations.Manager, FCVars, nil, LSoundWorld,
    TD3RenderModelFactory.CreateSurfaceCleanup(nil), TD3Md5RenderModels.Create(nil), FUsercmds);
  // renderModelManager->FindModel of a .prt name: the particle systems the game presents (func_emitter...); the
  // message of a table that cannot be integrated is not printed (the original prints it for every particle)
  if Supports(FGame.Game.RenderWorld, ID3RenderModelResolution, LResolution) then
  begin
    // r_skipParticles, read once here: the models keep it (the original reads it at every instance)
    LSkip := FCVars.Find(SSkipParticles);
    LResolution.AddModelResolver(TD3ParticleFactory.CreateModelResolver(FDeclarations.Manager, nil,
      Assigned(LSkip) and LSkip.GetBool));
    // renderModelManager->FindModel of an .ase, .lwo or .ma name: the static models the game presents (func_static...)
    LResolution.AddModelResolver(TD3StaticFileModels.CreateModelResolver(FFiles, FDeclarations.Manager, FLog));
  end;
  // uiManager for the hud and the cursor of the player, given before any map spawns the player; it goes after the
  // game
  FHudGuis := TD3HudGuis.Create(FFiles, FDeclarations.Manager);
  FHudGuisRef := FHudGuis;
  FGame.Game.HudGuis := FHudGuisRef;
  // renderSystem of idPlayerView (the BFG vision): the same gui model as the hud, tr.guiModel
  FViewScreen := TD3ViewScreen.Create(FHudGuis.Model, FHudGuis.Materials);
  FViewScreenRef := FViewScreen;
  FGame.Game.ViewScreen := FViewScreenRef;
  FEntityGuis := TD3HudGuis.Create(FFiles, FDeclarations.Manager);
  FEntityGuisRef := FEntityGuis;
  FGame.Game.EntityGuis := FEntityGuisRef;
  FLinks.SetGame(FGame);
end;

procedure TD3EngineSteps.UnloadGameDLL;
begin
  if Assigned(FLinks) then
    FLinks.SetGame(nil);
  FreeAndNil(FGame);
  // the screen draws into the model of the hud: it goes first
  FViewScreen := nil;
  FViewScreenRef := nil;
  FHudGuis := nil;
  FHudGuisRef := nil;
  FEntityGuis := nil;
  FEntityGuisRef := nil;
end;

procedure TD3EngineSteps.SetMachineSpec;
begin
end;

procedure TD3EngineSteps.ExecMachineSpec;
begin
end;

procedure TD3EngineSteps.PrintLoadingMessage(const AText: AnsiString);
begin
end;

end.
