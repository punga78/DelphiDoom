{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the menus of the session                  }
{                                                                              }
{  Port of Doom 3 (id Software): framework\Session_menu.cpp (StartMenu,        }
{  SetGUI, ExitMenu, SetSaveGameGuiVars without saves, SetMainMenuGuiVars,     }
{  SetMainMenuSkin, HandleMainMenuCommands, HandleIntroMenuCommands,           }
{  HandleRestartMenuCommands, HandleInGameCommands, DispatchCommand,           }
{  MenuEvent, GuiFrameEvents) and of framework\Session.cpp the menu part of    }
{  ProcessEvent, Draw, RunGameTic (the restart menu on died) and               }
{  ExecuteMapChange (LoadLoadingGui, the progress of the loading gui).         }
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
unit DelphiDoom.D3Host.SessionMenu;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Console.CmdSystem.Intf, DelphiDoom.IdLib.Text.CmdArgs,
  DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.SessionMenu.Intf,
  DelphiDoom.D3Host.SessionMenu.Types;

type
  /// <summary>
  ///   The menus of idSessionLocal: the active gui (main menu, intro, restart menu, or none), the commands that the
  ///   guis give to the session and the drawing of the screen. The guis are read the first time they are needed (the
  ///   original reads them in idSessionLocal::Init). Not ported: the list of the saves (always empty: the commands of
  ///   the saves are taken and do nothing), options (video, sound, bindings, skins, mods), multiplayer, CD key,
  ///   message boxes, take notes, the game over gui, the wipes and guiTest.
  /// </summary>
  TD3SessionMenu = class(TInterfacedObject, ID3SessionMenu)
  strict private
    FState: TD3CommonState;
    FServices: TD3SessionMenuServices;
    FMainMenu: ID3SessionGui;
    FIntro: ID3SessionGui;
    FRestartMenu: ID3SessionGui;
    FActive: ID3SessionGui;
    FLoading: ID3SessionGui;
    FInsideMapChange: Boolean;
    FCommands: TList<AnsiString>;
    procedure LoadMenus;
    procedure SetGui(const AGui: ID3SessionGui);
    procedure ExitMenu;
    procedure SetSaveGameGuiVars;
    procedure SetMainMenuGuiVars;
    procedure SetMainMenuSkin;
    function HandleSaveGameMenuCommand(const AArgs: TIdCmdArgs; var AIndex: Integer): Boolean;
    procedure HandleMainMenuCommands(const ACommand: AnsiString);
    procedure HandleIntroMenuCommands(const ACommand: AnsiString);
    procedure HandleRestartMenuCommands(const ACommand: AnsiString);
    procedure HandleInGameCommands(const ACommand: AnsiString);
    procedure DispatchCommand(const AGui: ID3SessionGui; const ACommand: AnsiString; const ADoIngame: Boolean = True);
    procedure MenuEvent(const AEvent: TD3SysEvent);
    procedure PlayMenuShader(const AShader: AnsiString; const AChannel: Integer);
    procedure DPrintf(const AText: AnsiString);
    function Draw: AnsiString;
    function GetActiveGuiName: AnsiString;
    function GetCommands: TArray<AnsiString>;
  public
    /// <summary>EArgumentNilException when the state, the guis, the screen, the host, the cvars or the buffer are nil</summary>
    constructor Create(const AState: TD3CommonState; const AServices: TD3SessionMenuServices);
    destructor Destroy; override;
    { ID3SessionMenu }
    /// <summary>
    ///   idSessionLocal::StartMenu: the main menu becomes the active gui with its variables and the named event
    ///   <c>playIntro</c> or <c>noIntro</c>; nothing if it is already active
    /// </summary>
    procedure StartMenu(const APlayIntro: Boolean);
    /// <summary>idSessionLocal::GuiFrameEvents: an empty event to the active gui (its time events) and its commands</summary>
    procedure GuiFrameEvents;
    /// <summary>
    ///   The menu part of idSessionLocal::ProcessEvent: escape without a gui opens the main menu (unless the game
    ///   takes it), every event goes to the active gui. False when there is no active gui (the console and the key
    ///   bindings of the game are not of the menus)
    /// </summary>
    function ProcessEvent(const AEvent: TD3SysEvent): Boolean;
    /// <summary>
    ///   The died of idSessionLocal::RunGameTic: the restart menu (<c>guis/restart.gui</c>) becomes the active gui with
    ///   the variables of the saves; nothing if the file is missing
    /// </summary>
    procedure ShowRestartMenu;
    /// <summary>A gui is active: the game does not run</summary>
    function IsActive: Boolean;
    /// <summary>BeginFrame, the Draw of the session (loading gui, active gui, game or console), EndFrame</summary>
    procedure UpdateScreen;
    /// <summary>SetGUI( NULL, NULL )</summary>
    procedure ClearGui;
    /// <summary>LoadLoadingGui of the map (maps/name) and insideExecuteMapChange</summary>
    procedure BeginMapChange(const AMapName: AnsiString);
    /// <summary>The loading gui drawn from its map_loading to 1, by 0.05</summary>
    procedure FinishMapChange(const AScreen: ID3ScreenUpdater);
    /// <summary>insideExecuteMapChange = false</summary>
    procedure EndMapChange;
    /// <summary>The file of the active gui, empty with none</summary>
    property ActiveGuiName: AnsiString read GetActiveGuiName;
    /// <summary>The active gui (guiActive), nil with none</summary>
    property ActiveGui: ID3SessionGui read FActive;
    /// <summary>Every command a gui gave the session: <c>frame gui: command</c></summary>
    property Commands: TArray<AnsiString> read GetCommands;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings, DelphiDoom.Console.CmdSystem.Types, DelphiDoom.D3Host.Input.Types;

const
  SMainMenuGui = 'guis/mainmenu.gui';
  SIntroGui = 'guis/intro.gui';
  SRestartMenuGui = 'guis/restart.gui';
  SLoadingGui = 'guis/map/loading.gui';
  SMapGuiFolder = 'guis/map/';
  SGuiExtension = '.gui';
  SDefaultMap = 'game/mars_city1';
  SGameListString = '#str_07212';
  SNoDispatch = 'idSessionLocal::DispatchCommand: no dispatch found for command ''%s''';
  SCommandLine = '%d %s: %s';
  SNoGui = '(none)';
  // the multiplayer commands of HandleMainMenuCommands that end with continue (not ported: no network)
  SNetworkCommands: array[0..11] of string = ('UpdateServers', 'RefreshServers', 'FilterServers', 'sortServerName',
    'sortGame', 'sortPlayers', 'sortPing', 'sortGameType', 'sortMap', 'serverList', 'MAPScan', 'click_mapList');
  // the multiplayer commands that end the handling of the whole text with return (not ported: no network)
  SReturningNetworkCommands: array[0..1] of string = ('LANConnect', 'startMultiplayer');
  // the commands of options and services that take one argument (not ported)
  SOneArgumentCommands: array[0..4] of string = ('mpSkin', 'sound', 'video', 'clearBind', 'punkbuster');
  // the commands of services that do nothing here
  SIgnoredCommands: array[0..4] of string = ('loadMod', 'SetCDKey', 'CheckUpdate', 'CheckUpdate2', 'checkKeys');
  LOADING_STEP: Single = 0.05;

function IsOneOf(const AText: AnsiString; const AList: array of string): Boolean;
var
  LItem: string;
begin
  for LItem in AList do
    if SameText(string(AText), LItem) then
      Exit(True);
  Result := False;
end;

{ TD3SessionMenu }

constructor TD3SessionMenu.Create(const AState: TD3CommonState; const AServices: TD3SessionMenuServices);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  if not Assigned(AServices.Guis) then
    raise EArgumentNilException.Create('AServices.Guis');
  if not Assigned(AServices.Screen) then
    raise EArgumentNilException.Create('AServices.Screen');
  if not Assigned(AServices.Host) then
    raise EArgumentNilException.Create('AServices.Host');
  if not Assigned(AServices.CVars) or not Assigned(AServices.Values) then
    raise EArgumentNilException.Create('AServices.CVars');
  if not Assigned(AServices.Buffer) then
    raise EArgumentNilException.Create('AServices.Buffer');
  FState := AState;
  FServices := AServices;
  FCommands := TList<AnsiString>.Create;
end;

destructor TD3SessionMenu.Destroy;
begin
  FCommands.Free;
  inherited Destroy;
end;

procedure TD3SessionMenu.LoadMenus;
begin
  // idSessionLocal::Init reads them at the start; here at the first need, so a run with +map does not read them
  if not Assigned(FMainMenu) then
    FMainMenu := FServices.Guis.FindGui(SMainMenuGui);
  if not Assigned(FIntro) then
    FIntro := FServices.Guis.FindGui(SIntroGui);
end;

procedure TD3SessionMenu.DPrintf(const AText: AnsiString);
begin
  if Assigned(FServices.Printer) then
    FServices.Printer.DPrintf(AText + #10);
end;

procedure TD3SessionMenu.PlayMenuShader(const AShader: AnsiString; const AChannel: Integer);
begin
  if Assigned(FServices.Sounds) then
    FServices.Sounds.PlayMenuShader(AShader, AChannel);
end;

procedure TD3SessionMenu.StartMenu(const APlayIntro: Boolean);
begin
  LoadMenus;
  if not Assigned(FMainMenu) or (FActive = FMainMenu) then
    Exit;
  // (render demos are not ported) pause the game sound world, start playing the menu sounds
  if Assigned(FServices.Sounds) then
    FServices.Sounds.PlayMenuWorld;
  SetGui(FMainMenu);
  if APlayIntro then
    FMainMenu.HandleNamedEvent('playIntro')
  else
    FMainMenu.HandleNamedEvent('noIntro');
  // there is no D3XP
  FMainMenu.SetStateString('game_list', FServices.Host.LanguageString(SGameListString));
end;

procedure TD3SessionMenu.SetGui(const AGui: ID3SessionGui);
var
  LEvent: TD3SysEvent;
begin
  FActive := AGui;
  if not Assigned(FActive) then
    Exit;
  if FActive = FMainMenu then
  begin
    SetSaveGameGuiVars;
    SetMainMenuGuiVars;
  end
  else if FActive = FRestartMenu then
    SetSaveGameGuiVars;
  LEvent := TD3SysEvent.Make(SE_NONE, 0, 0);
  FActive.HandleEvent(LEvent, FState.FrameTime);
  FActive.Activate(True, FState.FrameTime);
end;

procedure TD3SessionMenu.ExitMenu;
begin
  FActive := nil;
  // go back to the game sounds, unpause the game sound world
  if Assigned(FServices.Sounds) then
    FServices.Sounds.PlayGameWorld;
end;

procedure TD3SessionMenu.ClearGui;
begin
  // there are no message boxes (guiMsgRestore)
  FActive := nil;
end;

procedure TD3SessionMenu.SetSaveGameGuiVars;
begin
  // the saves are not ported: the list is empty
  FActive.DeleteStateVar('loadgame_item_0');
  FActive.SetStateString('loadgame_sel_0', '-1');
  FActive.SetStateString('loadgame_shot', 'guis/assets/blankLevelShot');
end;

procedure TD3SessionMenu.SetMainMenuGuiVars;
begin
  FMainMenu.SetStateString('serverlist_sel_0', '-1');
  FMainMenu.SetStateString('serverlist_selid_0', '-1');
  FMainMenu.SetStateInt('com_machineSpec', FServices.Values.GetInteger('com_machineSpec'));
  // "inetGame" will hold a hand-typed inet address, which is not archived to a cvar
  FMainMenu.SetStateString('inetGame', '');
  FMainMenu.SetKeyBindingNames;
  // flag for in-game menu (no multiplayer)
  if FServices.Host.IsMapSpawned then
    FMainMenu.SetStateString('inGame', '1')
  else
    FMainMenu.SetStateString('inGame', '0');
  // (SetCDKeyGuiVars is not ported)
  if FServices.Values.GetBool('g_nightmare') then
    FMainMenu.SetStateString('nightmare', '1')
  else
    FMainMenu.SetStateString('nightmare', '0');
  FMainMenu.SetStateString('browser_levelshot', 'guis/assets/splash/pdtempa');
  SetMainMenuSkin;
  // mods menu: no mods
  FMainMenu.DeleteStateVar('modsList_item_0');
  FMainMenu.SetStateString('modsList_sel_0', '-1');
  // (guiMsg visible_hasxp: the message boxes are not ported)
  FMainMenu.SetStateString('driver_prompt', '0');
end;

procedure TD3SessionMenu.SetMainMenuSkin;
var
  LSkins: AnsiString;
  LUiSkin: AnsiString;
  LSkin: AnsiString;
  LSkinId: Integer;
  LCount: Integer;
  LPosition: Integer;
  LIndex: Integer;
begin
  LSkins := FServices.CVars.GetCVarString('mod_validSkins');
  LUiSkin := FServices.CVars.GetCVarString('ui_skin');
  LSkinId := 1;
  LCount := 1;
  while LSkins <> '' do
  begin
    LPosition := System.AnsiStrings.AnsiPos(';', LSkins);
    if LPosition > 0 then
    begin
      LSkin := Copy(LSkins, 1, LPosition - 1);
      LSkins := Copy(LSkins, LPosition + 1, MaxInt);
    end
    else
    begin
      LSkin := LSkins;
      LSkins := '';
    end;
    if SameText(string(LSkin), string(LUiSkin)) then
      LSkinId := LCount;
    Inc(LCount);
  end;
  for LIndex := 0 to LCount - 1 do
    FMainMenu.SetStateInt(AnsiString(Format('skin%d', [LIndex + 1])), 0);
  FMainMenu.SetStateInt(AnsiString(Format('skin%d', [LSkinId])), 1);
end;

function TD3SessionMenu.HandleSaveGameMenuCommand(const AArgs: TIdCmdArgs; var AIndex: Integer): Boolean;
var
  LCommand: AnsiString;
begin
  // the saves are not ported: the commands are taken (with the argument of saveGame) and do nothing
  LCommand := AArgs.Argv(AIndex - 1);
  if SameText(string(LCommand), 'loadGame') or SameText(string(LCommand), 'deleteGame') or
    SameText(string(LCommand), 'updateSaveGameInfo') then
    Exit(True);
  if SameText(string(LCommand), 'saveGame') then
  begin
    if (FActive.GetStateString('saveGameName') <> '') and (AIndex < AArgs.Argc) then
      Inc(AIndex);
    Exit(True);
  end;
  Result := False;
end;

procedure TD3SessionMenu.HandleMainMenuCommands(const ACommand: AnsiString);
var
  LArgs: TIdCmdArgs;
  LIndex: Integer;
  LCommand: AnsiString;
  LMap: AnsiString;
  LSound: AnsiString;
  LChannel: Integer;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ACommand, False);
    LIndex := 0;
    while LIndex < LArgs.Argc do
    begin
      LCommand := LArgs.Argv(LIndex);
      Inc(LIndex);
      if HandleSaveGameMenuCommand(LArgs, LIndex) then
        Continue;
      // (game->HandleMainMenuCommands of the game is not ported)
      if SameText(string(LCommand), 'startGame') then
      begin
        FServices.CVars.SetCVarInteger('g_skill', FMainMenu.GetStateInt('skill'));
        if LIndex < LArgs.Argc then
        begin
          LMap := LArgs.Argv(LIndex);
          Inc(LIndex);
        end
        else
          LMap := SDefaultMap;
        FServices.Host.StartNewGame(LMap);
        // common->GUIFrame( false, false ): no game tic runs in it (lastGameTic is com_ticNumber after the load),
        // what is left is the screen
        UpdateScreen;
        SetGui(FIntro);
        if Assigned(FIntro) then
          FIntro.StateChanged(FState.FrameTime, True);
        // stop playing the game sounds
        if Assigned(FServices.Sounds) then
          FServices.Sounds.PlayMenuWorld;
        Continue;
      end;
      if SameText(string(LCommand), 'quit') then
      begin
        ExitMenu;
        FServices.Host.Quit;
        Exit;
      end;
      if IsOneOf(LCommand, SReturningNetworkCommands) then
        Exit;
      if SameText(string(LCommand), 'inetConnect') then
      begin
        // don't put the menu away if there isn't a valid selection; with one the original connects and returns
        if FMainMenu.GetStateString('inetGame') = '' then
          Continue;
        Exit;
      end;
      if IsOneOf(LCommand, SNetworkCommands) or IsOneOf(LCommand, SIgnoredCommands) then
        Continue;
      if IsOneOf(LCommand, SOneArgumentCommands) then
      begin
        if LIndex < LArgs.Argc then
          Inc(LIndex);
        Continue;
      end;
      if SameText(string(LCommand), 'close') then
      begin
        // if we aren't in a game, the menu can't be closed
        if FServices.Host.IsMapSpawned then
          ExitMenu;
        Continue;
      end;
      if SameText(string(LCommand), 'resetdefaults') then
      begin
        FServices.Buffer.BufferCommandText(ceNow, 'exec default.cfg');
        FMainMenu.SetKeyBindingNames;
        Continue;
      end;
      if SameText(string(LCommand), 'bind') then
      begin
        // the bindings are not of the menus here: the two arguments are taken
        if LArgs.Argc - LIndex >= 2 then
          Inc(LIndex, 2);
        Continue;
      end;
      if SameText(string(LCommand), 'play') then
      begin
        if LArgs.Argc - LIndex >= 1 then
        begin
          LSound := LArgs.Argv(LIndex);
          Inc(LIndex);
          LChannel := 1;
          if Length(LSound) = 1 then
          begin
            LChannel := TD3CNumbers.Atoi(LSound);
            LSound := LArgs.Argv(LIndex);
            Inc(LIndex);
          end;
          PlayMenuShader(LSound, LChannel);
        end;
        Continue;
      end;
      if SameText(string(LCommand), 'music') then
      begin
        if LArgs.Argc - LIndex >= 1 then
        begin
          PlayMenuShader(LArgs.Argv(LIndex), 2);
          Inc(LIndex);
        end;
        Continue;
      end;
      if SameText(string(LCommand), 'chatdone') then
      begin
        FActive.SetStateString('chattext', '');
        Continue;
      end;
      if SameText(string(LCommand), 'exec') then
      begin
        // (the defaults of cvar_restart are options: not ported)
        FServices.Buffer.BufferCommandText(ceNow, LArgs.Argv(LIndex));
        Inc(LIndex);
        Continue;
      end;
      if SameText(string(LCommand), 'loadBinds') then
      begin
        FMainMenu.SetKeyBindingNames;
        Continue;
      end;
      if SameText(string(LCommand), 'systemCvars') then
      begin
        FActive.HandleNamedEvent('cvar read render');
        FActive.HandleNamedEvent('cvar read sound');
        Continue;
      end;
    end;
  finally
    LArgs.Free;
  end;
end;

procedure TD3SessionMenu.HandleIntroMenuCommands(const ACommand: AnsiString);
var
  LArgs: TIdCmdArgs;
  LIndex: Integer;
  LCommand: AnsiString;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ACommand, False);
    LIndex := 0;
    while LIndex < LArgs.Argc do
    begin
      LCommand := LArgs.Argv(LIndex);
      Inc(LIndex);
      if SameText(string(LCommand), 'startGame') then
      begin
        if Assigned(FServices.Sounds) then
          FServices.Sounds.ClearMenuEmitters;
        ExitMenu;
        Continue;
      end;
      if SameText(string(LCommand), 'play') and (LArgs.Argc - LIndex >= 1) then
      begin
        PlayMenuShader(LArgs.Argv(LIndex), -1);
        Inc(LIndex);
      end;
    end;
  finally
    LArgs.Free;
  end;
end;

procedure TD3SessionMenu.HandleRestartMenuCommands(const ACommand: AnsiString);
var
  LArgs: TIdCmdArgs;
  LIndex: Integer;
  LCommand: AnsiString;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ACommand, False);
    LIndex := 0;
    while LIndex < LArgs.Argc do
    begin
      LCommand := LArgs.Argv(LIndex);
      Inc(LIndex);
      if HandleSaveGameMenuCommand(LArgs, LIndex) then
        Continue;
      if SameText(string(LCommand), 'restart') then
      begin
        // the autosave of the level, or the level again (the session)
        FServices.Host.RestartMap;
        Continue;
      end;
      if SameText(string(LCommand), 'quit') then
      begin
        ExitMenu;
        FServices.Host.Quit;
        Exit;
      end;
      if SameText(string(LCommand), 'exec') then
      begin
        FServices.Buffer.BufferCommandText(ceAppend, LArgs.Argv(LIndex));
        Inc(LIndex);
        Continue;
      end;
      if SameText(string(LCommand), 'play') then
      begin
        if (LArgs.Argc - LIndex >= 1) and Assigned(FServices.Sounds) then
          FServices.Sounds.PlayGameShader(LArgs.Argv(LIndex));
        if LArgs.Argc - LIndex >= 1 then
          Inc(LIndex);
        Continue;
      end;
    end;
  finally
    LArgs.Free;
  end;
end;

procedure TD3SessionMenu.ShowRestartMenu;
begin
  if not Assigned(FRestartMenu) then
    FRestartMenu := FServices.Guis.FindGui(SRestartMenuGui);
  if Assigned(FRestartMenu) then
    SetGui(FRestartMenu);
end;

procedure TD3SessionMenu.HandleInGameCommands(const ACommand: AnsiString);
var
  LArgs: TIdCmdArgs;
  LEvent: TD3SysEvent;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ACommand, False);
    if SameText(string(LArgs.Argv(0)), 'close') and Assigned(FActive) then
    begin
      LEvent := TD3SysEvent.Make(SE_NONE, 0, 0);
      FActive.HandleEvent(LEvent, FState.FrameTime);
      FActive.Activate(False, FState.FrameTime);
      FActive := nil;
    end;
  finally
    LArgs.Free;
  end;
end;

procedure TD3SessionMenu.DispatchCommand(const AGui: ID3SessionGui; const ACommand: AnsiString;
  const ADoIngame: Boolean);
var
  LGui: ID3SessionGui;
  LName: AnsiString;
begin
  LGui := AGui;
  if not Assigned(LGui) then
    LGui := FActive;
  LName := SNoGui;
  if Assigned(LGui) then
    LName := LGui.GetName;
  FCommands.Add(AnsiString(Format(SCommandLine, [FState.FrameNumber, string(LName), string(ACommand)])));
  if Assigned(LGui) and (LGui = FMainMenu) then
  begin
    HandleMainMenuCommands(ACommand);
    Exit;
  end
  else if Assigned(LGui) and (LGui = FIntro) then
    HandleIntroMenuCommands(ACommand)
  else if Assigned(LGui) and (LGui = FRestartMenu) then
    HandleRestartMenuCommands(ACommand)
  else if Assigned(FActive) and FActive.GetStateBool('gameDraw') then
    // game->HandleGuiCommands is not ported
  else if not ADoIngame then
    DPrintf(AnsiString(Format(SNoDispatch, [string(ACommand)])));
  if ADoIngame then
    HandleInGameCommands(ACommand);
end;

procedure TD3SessionMenu.MenuEvent(const AEvent: TD3SysEvent);
var
  LCommand: AnsiString;
begin
  if not Assigned(FActive) then
    Exit;
  LCommand := FActive.HandleEvent(AEvent, FState.FrameTime);
  if LCommand = '' then
  begin
    // if the menu didn't handle the event, and it's a key down event for an F key, run the bind
    if (AEvent.EvType = SE_KEY) and (AEvent.EvValue2 = 1) and (AEvent.EvValue >= K_F1) and
      (AEvent.EvValue <= K_F12) and Assigned(FServices.Bindings) then
      FServices.Bindings.ExecKeyBinding(AEvent.EvValue);
    Exit;
  end;
  DispatchCommand(FActive, LCommand);
end;

procedure TD3SessionMenu.GuiFrameEvents;
var
  LEvent: TD3SysEvent;
  LCommand: AnsiString;
begin
  // stop generating move and button commands when a menu is active (the console is not of the session here)
  if Assigned(FServices.Usercmd) then
    FServices.Usercmd.InhibitUsercmd(INHIBIT_SESSION, Assigned(FActive));
  if not Assigned(FActive) then
    Exit;
  LEvent := TD3SysEvent.Make(SE_NONE, 0, 0);
  LCommand := FActive.HandleEvent(LEvent, FState.FrameTime);
  if LCommand <> '' then
    DispatchCommand(FActive, LCommand);
end;

function TD3SessionMenu.ProcessEvent(const AEvent: TD3SysEvent): Boolean;
begin
  // hitting escape anywhere brings up the menu
  if not Assigned(FActive) and (AEvent.EvType = SE_KEY) and (AEvent.EvValue2 = 1) and
    (AEvent.EvValue = K_ESCAPE) then
  begin
    // (escReply ESC_GUI: no game gives a gui here)
    if FServices.Host.HandleEscape = erIgnore then
      Exit(True);
    StartMenu(False);
    Exit(True);
  end;
  if Assigned(FActive) then
  begin
    MenuEvent(AEvent);
    Exit(True);
  end;
  Result := False;
end;

function TD3SessionMenu.IsActive: Boolean;
begin
  Result := Assigned(FActive);
end;

function TD3SessionMenu.Draw: AnsiString;
begin
  if FInsideMapChange then
  begin
    Result := 'loading';
    if Assigned(FLoading) then
    begin
      FLoading.Redraw(FState.FrameTime);
      Result := 'loading ' + FLoading.GetName;
    end;
  end
  else if Assigned(FActive) and not FActive.GetStateBool('gameDraw') then
  begin
    FActive.Redraw(FState.FrameTime);
    Result := 'gui ' + FActive.GetName;
  end
  else if FServices.Host.IsMapSpawned then
    // game->Draw is the renderer of the views: not of the session here
    Result := 'game'
  else
    // the full console is not drawn
    Result := 'console';
end;

procedure TD3SessionMenu.UpdateScreen;
begin
  FServices.Screen.BeginFrame;
  FServices.Screen.EndFrame(Draw);
end;

procedure TD3SessionMenu.BeginMapChange(const AMapName: AnsiString);
var
  LStripped: string;
  LGuiMap: AnsiString;
begin
  // LoadLoadingGui: guis/map/<name>.gui, or the default (game->GetMapLoadingGUI of the game does nothing)
  LStripped := ExtractFileName(StringReplace(ChangeFileExt(string(AMapName), ''), '/', '\', [rfReplaceAll]));
  LGuiMap := AnsiString(SMapGuiFolder + LStripped + SGuiExtension);
  if FServices.Guis.CheckGui(LGuiMap) then
    FLoading := FServices.Guis.FindGui(LGuiMap)
  else
    FLoading := FServices.Guis.FindGui(SLoadingGui);
  if Assigned(FLoading) then
    FLoading.SetStateFloat('map_loading', 0.0);
  // draw the loading gui instead of game draws
  FInsideMapChange := True;
end;

procedure TD3SessionMenu.FinishMapChange(const AScreen: ID3ScreenUpdater);
var
  LPercent: Single;
begin
  if not Assigned(FLoading) then
    Exit;
  LPercent := FLoading.GetStateFloat('map_loading');
  if LPercent < 0.0 then
    LPercent := 0.0;
  while LPercent < 1.0 do
  begin
    FLoading.SetStateFloat('map_loading', LPercent);
    FLoading.StateChanged(FState.FrameTime, False);
    AScreen.UpdateScreen(False);
    LPercent := LPercent + LOADING_STEP;
  end;
end;

procedure TD3SessionMenu.EndMapChange;
begin
  // stop drawing the loading screen (the wipes are not ported)
  FInsideMapChange := False;
end;

function TD3SessionMenu.GetActiveGuiName: AnsiString;
begin
  Result := '';
  if Assigned(FActive) then
    Result := FActive.GetName;
end;

function TD3SessionMenu.GetCommands: TArray<AnsiString>;
begin
  Result := FCommands.ToArray;
end;

end.
