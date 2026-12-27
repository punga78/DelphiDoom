{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - contracts of the menus of the session     }
{                                                                              }
{  Written for this repository: what the menus of idSessionLocal               }
{  (framework\Session_menu.cpp) ask of the guis, of the screen, of the sound   }
{  and of the rest of the engine, as small interfaces.                         }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.SessionMenu.Intf;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Input.Intf;

type
  /// <summary>escReply_t: what the game does with the escape key</summary>
  TD3EscapeReply = (erMain, erGui, erIgnore);

  /// <summary>An idUserInterface as the session uses it (the gui is not owned)</summary>
  ID3SessionGui = interface
    ['{5B0E8C31-7A4D-4F26-9E15-C3D8A2706B41}']
    /// <summary>The name of the file of the gui</summary>
    function GetName: AnsiString;
    /// <summary>HandleEvent at the time: the commands the windows left for the session</summary>
    function HandleEvent(const AEvent: TD3SysEvent; const ATime: Integer): AnsiString;
    /// <summary>Activate at the time: the commands the windows left</summary>
    function Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
    /// <summary>Runs the named event in every window</summary>
    procedure HandleNamedEvent(const AName: AnsiString);
    /// <summary>The state dictionary changed</summary>
    procedure StateChanged(const ATime: Integer; const ARedraw: Boolean);
    /// <summary>Sets a key of the state dictionary</summary>
    procedure SetStateString(const AName, AValue: AnsiString);
    /// <summary>Sets a key of the state dictionary to an integer</summary>
    procedure SetStateInt(const AName: AnsiString; const AValue: Integer);
    /// <summary>Sets a key of the state dictionary to a float</summary>
    procedure SetStateFloat(const AName: AnsiString; const AValue: Single);
    /// <summary>A key of the state dictionary, empty if missing</summary>
    function GetStateString(const AName: AnsiString): AnsiString;
    /// <summary>A key of the state dictionary as an integer, 0 if missing</summary>
    function GetStateInt(const AName: AnsiString): Integer;
    /// <summary>A key of the state dictionary as a float, 0 if missing</summary>
    function GetStateFloat(const AName: AnsiString): Single;
    /// <summary>A key of the state dictionary as a boolean, false if missing</summary>
    function GetStateBool(const AName: AnsiString): Boolean;
    /// <summary>Removes a key of the state dictionary</summary>
    procedure DeleteStateVar(const AName: AnsiString);
    /// <summary>The names of the keys bound to the commands of the bind windows</summary>
    procedure SetKeyBindingNames;
    /// <summary>Draws the gui at the time on the screen</summary>
    procedure Redraw(const ATime: Integer);
  end;

  /// <summary>The manager of the guis (uiManager) as the session uses it</summary>
  // stile-ok: S05 le interfacce piccole dei menu della sessione stanno insieme nella unit Intf
  ID3SessionGuis = interface
    ['{D27A4F90-1C6B-4E83-B5A2-08E9C3F17D56}']
    /// <summary>FindGui( name, true, false, true ): the gui of the file, read the first time; nil if none</summary>
    function FindGui(const AName: AnsiString): ID3SessionGui;
    /// <summary>CheckGui: true if the file of the gui can be read</summary>
    function CheckGui(const AName: AnsiString): Boolean;
  end;

  /// <summary>The 2D part of renderSystem that UpdateScreen and Draw of the session use</summary>
  // stile-ok: S05 le interfacce piccole dei menu della sessione stanno insieme nella unit Intf
  ID3SessionScreen = interface
    ['{93C1E6A8-4B2F-4D07-8E5C-6A1F0B37D2E9}']
    /// <summary>renderSystem->BeginFrame: the screen is cleared</summary>
    procedure BeginFrame;
    /// <summary>renderSystem->EndFrame; <c>AWhat</c> says what Draw drew (for the counts of the program)</summary>
    procedure EndFrame(const AWhat: AnsiString);
  end;

  /// <summary>The sound worlds as the menus use them (menuSoundWorld, sw, soundSystem)</summary>
  // stile-ok: S05 le interfacce piccole dei menu della sessione stanno insieme nella unit Intf
  ID3SessionSounds = interface
    ['{4E8D2B17-F06A-4C95-A3D1-7B5E92C04F68}']
    /// <summary>menuSoundWorld->PlayShaderDirectly( shader, channel )</summary>
    procedure PlayMenuShader(const AShader: AnsiString; const AChannel: Integer);
    /// <summary>menuSoundWorld->ClearAllSoundEmitters</summary>
    procedure ClearMenuEmitters;
    /// <summary>The menu sound world plays and the game sound world is paused</summary>
    procedure PlayMenuWorld;
    /// <summary>The game sound world plays again</summary>
    procedure PlayGameWorld;
    /// <summary>sw->PlayShaderDirectly( shader ): the game sound world (the play of the restart menu)</summary>
    procedure PlayGameShader(const AShader: AnsiString);
  end;

  /// <summary>What the menus ask of the rest of the engine</summary>
  // stile-ok: S05 le interfacce piccole dei menu della sessione stanno insieme nella unit Intf
  ID3SessionMenuHost = interface
    ['{A6F31C84-2D9B-4E50-B7C8-15E4D0A93B72}']
    /// <summary>mapSpawned: a map is running</summary>
    function IsMapSpawned: Boolean;
    /// <summary>idSessionLocal::StartNewGame( map ): the map without <c>maps/</c> and without extension</summary>
    procedure StartNewGame(const AMapName: AnsiString);
    /// <summary>
    ///   The restart of HandleRestartMenuCommands: LoadGame( GetAutoSaveName( si_map ) ), else MoveToNewMap( si_map )
    /// </summary>
    procedure RestartMap;
    /// <summary>common->Quit: does not return</summary>
    procedure Quit;
    /// <summary>game->HandleESC</summary>
    function HandleEscape: TD3EscapeReply;
    /// <summary>common->GetLanguageDict()->GetString</summary>
    function LanguageString(const AId: AnsiString): AnsiString;
    /// <summary>idSessionLocal::SaveGame( name ) of the menus: false when nothing was saved</summary>
    function SaveGame(const ASaveName: AnsiString): Boolean;
    /// <summary>idSessionLocal::LoadGame( name ): the map of the save loaded again and the save restored into it</summary>
    function LoadGame(const ASaveName: AnsiString): Boolean;
  end;

  /// <summary>
  ///   The files of the saves as the menus use them (fileSystem and Sys_TimeStampToStr): the paths are relative to the
  ///   search path (<c>savegames/name.save</c>)
  /// </summary>
  // stile-ok: S05 le interfacce piccole dei menu della sessione stanno insieme nella unit Intf
  ID3SessionSaveFiles = interface
    ['{6D0B3F82-91E4-4A57-8C26-E3B5F7A14D90}']
    /// <summary>fileSystem->ListFiles( folder, extension ): the names as the file system gives them</summary>
    function ListFiles(const AFolder, AExtension: AnsiString): TArray<AnsiString>;
    /// <summary>The timestamp of the file (seconds since 1970, UTC); 0 when it is not there</summary>
    function FileTimestamp(const ARelativePath: AnsiString): Int64;
    /// <summary>fileSystem->OpenFileRead( path ) != NULL</summary>
    function FileExists(const ARelativePath: AnsiString): Boolean;
    /// <summary>The bytes of a text file; false when it is not there</summary>
    function ReadText(const ARelativePath: AnsiString; out AText: AnsiString): Boolean;
    /// <summary>fileSystem->RemoveFile( path )</summary>
    procedure RemoveFile(const ARelativePath: AnsiString);
    /// <summary>Sys_TimeStampToStr: the date, a tab, the time, as the language of the system writes them</summary>
    function TimeStampToStr(const ATimeStamp: Int64): AnsiString;
  end;

  /// <summary>The menus of the session as the session uses them (the part of idSessionLocal of Session_menu.cpp)</summary>
  // stile-ok: S05 le interfacce piccole dei menu della sessione stanno insieme nella unit Intf
  ID3SessionMenu = interface
    ['{0C7B5E29-81F4-4A3D-96E2-D4B8A1F05C37}']
    /// <summary>idSessionLocal::StartMenu</summary>
    procedure StartMenu(const APlayIntro: Boolean);
    /// <summary>idSessionLocal::GuiFrameEvents</summary>
    procedure GuiFrameEvents;
    /// <summary>The part of idSessionLocal::ProcessEvent that is of the menus; false if the event is not taken</summary>
    function ProcessEvent(const AEvent: TD3SysEvent): Boolean;
    /// <summary>The died of RunGameTic: SetGUI( guiRestartMenu ) (guis/restart.gui, read the first time)</summary>
    procedure ShowRestartMenu;
    /// <summary>guiActive != NULL</summary>
    function IsActive: Boolean;
    /// <summary>idSessionLocal::UpdateScreen (BeginFrame, Draw, EndFrame) without the console</summary>
    procedure UpdateScreen;
    /// <summary>SetGUI( NULL, NULL )</summary>
    procedure ClearGui;
    /// <summary>The start of ExecuteMapChange: LoadLoadingGui and insideExecuteMapChange</summary>
    procedure BeginMapChange(const AMapName: AnsiString);
    /// <summary>The end of ExecuteMapChange: the progress of the loading gui drawn up to 1</summary>
    procedure FinishMapChange(const AScreen: ID3ScreenUpdater);
    /// <summary>insideExecuteMapChange = false (also when the load fails)</summary>
    procedure EndMapChange;
  end;

implementation

end.
