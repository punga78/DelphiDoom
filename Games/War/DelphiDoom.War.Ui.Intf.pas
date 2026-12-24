{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts of the interface and the scenes         }
{                                                                              }
{  Port of war1 (acoto87/war1), war_imui.h, war_scenes.h, (c) 2019 Alejandro   }
{  Coto Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an   }
{  altered version, not the original.                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ui.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.War.Graphics.Types, DelphiDoom.War.Render.Types,
  DelphiDoom.War.Level.Types, DelphiDoom.War.Ui.Types;

type
  IWarScene = interface;

  /// <summary>The input the game reads (WarInput): what is held and what changed in this frame, and the mouse</summary>
  IWarUiInput = interface
    /// <summary>Tells whether the mouse button is held down.</summary>
    ['{3E7C21A8-5B04-4D69-9F13-A0C84E6D27B1}']
    function IsButtonHeld(AButton: TWarMouseButton): Boolean;
    /// <summary>Tells whether the mouse button was pressed in this frame.</summary>
    function IsButtonJustPressed(AButton: TWarMouseButton): Boolean;
    /// <summary>Tells whether the mouse button was released in this frame.</summary>
    function IsButtonJustReleased(AButton: TWarMouseButton): Boolean;
    /// <summary>Tells whether the key is held down.</summary>
    function IsKeyHeld(AKey: TWarKey): Boolean;
    /// <summary>Tells whether the key was pressed in this frame.</summary>
    function IsKeyJustPressed(AKey: TWarKey): Boolean;
    /// <summary>Tells whether the key was released in this frame.</summary>
    function IsKeyJustReleased(AKey: TWarKey): Boolean;
    /// <summary>Returns the horizontal position of the mouse.</summary>
    function GetPositionX: Single;
    /// <summary>Returns the vertical position of the mouse.</summary>
    function GetPositionY: Single;
    /// <summary>Horizontal position of the mouse.</summary>
    property PositionX: Single read GetPositionX;
    /// <summary>Vertical position of the mouse.</summary>
    property PositionY: Single read GetPositionY;
  end;

  /// <summary>
  ///   A WarSprite: the size of a frame, the frames and one texture, the pixels of the frame that was put in it last
  ///   (wspr_updateSpriteImage). Counted by reference: a sprite that the cache evicts while a button still draws
  ///   with it stays alive (the C freed the texture and used it)
  /// </summary>
  // stile-ok: S05 unit *.Intf: i contratti dell'interfaccia e delle scene stanno insieme
  IWarUiSprite = interface
    /// <summary>Returns the width of a frame.</summary>
    ['{9C5A07E2-1D38-4F6B-B2A4-73E80D5C1F96}']
    function GetFrameWidth: Integer;
    /// <summary>Returns the height of a frame.</summary>
    function GetFrameHeight: Integer;
    /// <summary>Returns the number of frames.</summary>
    function GetFrameCount: Integer;
    /// <summary>Returns the image that holds the frames.</summary>
    function GetTexture: TWarImage;
    /// <summary>wspr_getSpriteFrame; EWarException if the frame is not there</summary>
    function GetFrame(AIndex: Integer): TWarSpriteFrame;
    /// <summary>wspr_updateSpriteImage: the pixels of the frame go to the texture; a frame that does not exist leaves it as it is</summary>
    procedure UpdateImage(AFrameIndex: Integer);
    /// <summary>Width of a frame.</summary>
    property FrameWidth: Integer read GetFrameWidth;
    /// <summary>Height of a frame.</summary>
    property FrameHeight: Integer read GetFrameHeight;
    /// <summary>Number of frames.</summary>
    property FrameCount: Integer read GetFrameCount;
    /// <summary>Image that holds the frames.</summary>
    property Texture: TWarImage read GetTexture;
  end;

  /// <summary>Where the sprites of the interface come from (wspr_createSpriteFromResourceIndex and the hot spot of a cursor)</summary>
  IWarUiSprites = interface
    ['{62B8D4F0-A917-4E35-8C20-5F1E9B73D6A4}']
    /// <summary>A new sprite of the record (an image, a sprite or a cursor); EWarException for another type of record</summary>
    function CreateSprite(AResourceIndex: Integer): IWarUiSprite;
    /// <summary>The hot spot of a cursor record</summary>
    procedure CursorHotspot(AResourceIndex: Integer; out AX, AY: Integer);
  end;

  /// <summary>wa_createAudio of the scenes: the sound and the music they start (the audio is #198)</summary>
  IWarSceneAudio = interface
    /// <summary>Plays the audio item with the given identifier, optionally looping.</summary>
    ['{D40E6B93-7A25-4C18-95F7-2B8C3E01A5D9}']
    procedure Play(AAudioId: Integer; ALoop: Boolean);
    /// <summary>wa_removeAudiosOfType(WAR_AUDIO_MIDI): the music that plays stops</summary>
    procedure StopMusic;
  end;

  /// <summary>
  ///   What the audio does beyond IWarSceneAudio for the sounds of a map: a sound with a place on the map (pixels), and the
  ///   rectangle of the map that is on screen, which decides how loud such a sound is (audioDataCallback of the original). The
  ///   output of the original is mono: there is a volume and no pan. Apart so that an audio that has no places stays valid
  /// </summary>
  IWarPositionalAudio = interface
    /// <summary>Plays the audio item at the given map position.</summary>
    ['{C85A2F43-0E91-47D6-B3A7-5E10D9F6824B}']
    procedure PlayAt(AAudioId: Integer; AX, AY: Single);
    /// <summary>Sets the visible map area used to position sounds.</summary>
    procedure SetViewport(AX, AY, AWidth, AHeight: Single);
  end;

  /// <summary>The settings of the game that the cheats change (fields of WarContext)</summary>
  IWarGameSettings = interface
    /// <summary>Returns whether cheats are enabled.</summary>
    ['{F2A9B5C1-6D30-47E8-8B14-C07E3A5D92F6}']
    function GetCheatsEnabled: Boolean;
    /// <summary>Sets whether cheats are enabled.</summary>
    procedure SetCheatsEnabled(AValue: Boolean);
    /// <summary>Returns whether music is enabled.</summary>
    function GetMusicEnabled: Boolean;
    /// <summary>Sets whether music is enabled.</summary>
    procedure SetMusicEnabled(AValue: Boolean);
    /// <summary>Returns whether sound effects are enabled.</summary>
    function GetSoundEnabled: Boolean;
    /// <summary>Sets whether sound effects are enabled.</summary>
    procedure SetSoundEnabled(AValue: Boolean);
    /// <summary>Returns whether audio is enabled.</summary>
    function GetAudioEnabled: Boolean;
    /// <summary>Sets whether audio is enabled.</summary>
    procedure SetAudioEnabled(AValue: Boolean);
    /// <summary>Returns the window scale.</summary>
    function GetGlobalScale: Single;
    /// <summary>Returns the game speed.</summary>
    function GetGlobalSpeed: Single;
    /// <summary>Returns the music volume.</summary>
    function GetMusicVolume: Single;
    /// <summary>Returns the sound effects volume.</summary>
    function GetSoundVolume: Single;
    /// <summary>wg_setGlobalScale: at least 1 (the window changes its size: it is the part that is not here)</summary>
    procedure SetGlobalScale(AScale: Single);
    /// <summary>wg_setGlobalSpeed: at least 1</summary>
    procedure SetGlobalSpeed(ASpeed: Single);
    /// <summary>wg_setMusicVolume: between 0 and 1</summary>
    procedure SetMusicVolume(AVolume: Single);
    /// <summary>wg_setSoundVolume: between 0 and 1</summary>
    procedure SetSoundVolume(AVolume: Single);
    /// <summary>Whether cheats are enabled.</summary>
    property CheatsEnabled: Boolean read GetCheatsEnabled write SetCheatsEnabled;
    /// <summary>Whether music is enabled.</summary>
    property MusicEnabled: Boolean read GetMusicEnabled write SetMusicEnabled;
    /// <summary>Whether sound effects are enabled.</summary>
    property SoundEnabled: Boolean read GetSoundEnabled write SetSoundEnabled;
    /// <summary>Whether audio is enabled.</summary>
    property AudioEnabled: Boolean read GetAudioEnabled write SetAudioEnabled;
    /// <summary>Window scale.</summary>
    property GlobalScale: Single read GetGlobalScale;
    /// <summary>Game speed.</summary>
    property GlobalSpeed: Single read GetGlobalSpeed;
    /// <summary>Music volume.</summary>
    property MusicVolume: Single read GetMusicVolume;
    /// <summary>Sound effects volume.</summary>
    property SoundVolume: Single read GetSoundVolume;
  end;

  /// <summary>
  ///   context->debugRender of the original: which of the debug drawings of the map are on. They belong to the game, not to a
  ///   map: they stay on from one map to the next
  /// </summary>
  IWarDebugRender = interface
    /// <summary>Returns whether the debug render flag is set.</summary>
    ['{7D3B9E54-A1C2-4F68-B05D-2E8F46A1C973}']
    function GetFlag(AFlag: TWarDebugRenderFlag): Boolean;
    /// <summary>Sets or clears the debug render flag.</summary>
    procedure SetFlag(AFlag: TWarDebugRenderFlag; AValue: Boolean);
    /// <summary>
    ///   wcheat_applyDebugRenderCheat after the check of the cheats: "status", or a name and an optional 0 or 1; the text of
    ///   the feedback
    /// </summary>
    function ApplyCheat(const AArgument: AnsiString): AnsiString;
    /// <summary>updateDebugRenderShortcuts: Ctrl and Shift held, and a key that was just pressed toggles its flag</summary>
    procedure UpdateShortcuts(const AInput: IWarUiInput);
    /// <summary>Debug render flag.</summary>
    property Flag[AFlag: TWarDebugRenderFlag]: Boolean read GetFlag write SetFlag;
  end;

  /// <summary>
  ///   What a cheat does that is not in the panel. The cheats that change a setting of the game are in
  ///   TWarSettingsCheatEffects; the ones that need a map (gold, spells, god mode...) are the part of the game that is
  ///   not here and are a no-op when there is no map, as they are in the original
  /// </summary>
  IWarCheatEffects = interface
    ['{A1F3C7D5-0B62-48E9-B3D1-6E94F52A8C07}']
    /// <summary>
    ///   wcheat_apply* of the descriptor named AName with its argument; the text of the feedback the cheat shows (empty
    ///   for none: wcheatp_setCheatsFeedback)
    /// </summary>
    function Apply(const AName: string; const AArgument: AnsiString): AnsiString;
  end;

  /// <summary>What a scene asks the game that runs it (the wg_* and the context of the original)</summary>
  IWarSceneHost = interface
    /// <summary>Returns the real time.</summary>
    ['{57E92A4C-C18D-4B30-A6F2-0D7B3E59C481}']
    function GetRealTime: Double;
    /// <summary>Returns the real time elapsed in the last frame.</summary>
    function GetRealDeltaTime: Single;
    /// <summary>Returns the global game speed.</summary>
    function GetGlobalSpeed: Single;
    /// <summary>Returns the original width of the game screen.</summary>
    function GetOriginalWidth: Integer;
    /// <summary>Returns the original height of the game screen.</summary>
    function GetOriginalHeight: Integer;
    /// <summary>Returns whether the game is the demo.</summary>
    function GetIsDemo: Boolean;
    /// <summary>SDL_StartTextInput or SDL_StopTextInput: the window starts or stops sending the characters typed</summary>
    procedure SetTextInputActive(AActive: Boolean);
    /// <summary>SDL_PushEvent(SDL_EVENT_QUIT): the player quits the game</summary>
    procedure RequestQuit;
    /// <summary>wg_setNextScene</summary>
    procedure SetNextScene(const AScene: IWarScene; ATransitionDelay: Single);
    /// <summary>wg_setNextMap after wmap_createMap of a campaign map: the map is the part of the game that is not here</summary>
    procedure SetNextCampaignMap(AMapType: Integer; ATransitionDelay: Single);
    /// <summary>wg_setNextMap after wmap_createCustomMap with the options of the custom game menu</summary>
    procedure SetNextCustomMap(AMapIndex, APlayerRace, AEnemyRace: Integer; ATransitionDelay: Single);
    /// <summary>Real time.</summary>
    property RealTime: Double read GetRealTime;
    /// <summary>Real time elapsed in the last frame.</summary>
    property RealDeltaTime: Single read GetRealDeltaTime;
    /// <summary>Global game speed.</summary>
    property GlobalSpeed: Single read GetGlobalSpeed;
    /// <summary>Original width of the game screen.</summary>
    property OriginalWidth: Integer read GetOriginalWidth;
    /// <summary>Original height of the game screen.</summary>
    property OriginalHeight: Integer read GetOriginalHeight;
    /// <summary>Whether the game is the demo.</summary>
    property IsDemo: Boolean read GetIsDemo;
  end;

  /// <summary>wsc_createScene for the scenes that a scene starts (the download scene is not ported)</summary>
  IWarSceneFactory = interface
    /// <summary>Creates the Blizzard logo scene.</summary>
    ['{8C41E7B2-D95A-4F03-A168-3B2E0F9D74C5}']
    function CreateBlizzard: IWarScene;
    /// <summary>Creates the main menu scene.</summary>
    function CreateMainMenu: IWarScene;
    /// <summary>
    ///   The introduction of the game, which goes on to the main menu: the original has the button "Replay introduction" and
    ///   no code behind it, so this scene is the port's own. A game whose services have no animations (Cinematics) never
    ///   asks for it: the scene would have nothing to play and would go straight on
    /// </summary>
    function CreateIntroduction: IWarScene;
    /// <summary>The ending of the campaign of a race, which goes on to the main menu (the port's own)</summary>
    function CreateEnding(ARace: TWarRace): IWarScene;
    /// <summary>A briefing of the humans or the orcs for a campaign map</summary>
    function CreateBriefing(ARace: TWarRace; AMapType: Integer): IWarScene;
  end;

  /// <summary>
  ///   The map of the game, which is not part of the interface and the scenes: wmap_createMap and wmap_createCustomMap.
  ///   What it makes is run as a scene (enter, update, render, leave) from the transition to the end of the map
  /// </summary>
  IWarMapLauncher = interface
    /// <summary>Creates the scene of a campaign map.</summary>
    ['{B07D5E39-2A64-4C81-9E1F-5D8A3C60F7B2}']
    function CreateCampaignMap(AMapType: Integer): IWarScene;
    /// <summary>Creates the scene of a custom map for the races of the player and of the enemy.</summary>
    function CreateCustomMap(AMapIndex, APlayerRace, AEnemyRace: Integer): IWarScene;
  end;

  /// <summary>
  ///   A scene that does something while the game is paused (Ctrl+P): wmap_updateMapPaused, the map that still scrolls
  ///   and shows its status. A scene that does not implement it does nothing then
  /// </summary>
  IWarPausableScene = interface
    /// <summary>Updates the scene while the game is paused.</summary>
    ['{8F3A61C7-5D2E-4B94-A0B8-17C94E6D3F52}']
    procedure UpdatePaused;
  end;

  /// <summary>
  ///   A scene that the scripts of the harness can change from outside: the commands that only a map understands ("unit",
  ///   "upgrade", "feature", "gold", "fog", "spawn"). False if the command is not one of the scene
  /// </summary>
  IWarScriptedScene = interface
    /// <summary>Runs a scripted command with its arguments and returns whether it was handled.</summary>
    ['{4C9E7A12-6B35-4D80-8A57-D1F2E09B3C64}']
    function ScriptCommand(const ACommand: string; const AArguments: TArray<string>): Boolean;
  end;

  /// <summary>
  ///   A part of the game whose state the snapshot of a saved game keeps (issue #253): written between two frames and
  ///   taken back on a part made the same way
  /// </summary>
  IWarSavedState = interface
    ['{9B41D6E2-37A8-4F05-8C1E-5A2D7F90B364}']
    /// <summary>Writes the state</summary>
    procedure SaveTo(const AStream: TStream);
    /// <summary>Takes back what SaveTo wrote; EWarException for damaged data, EReadError if they end too soon</summary>
    procedure LoadFrom(const AStream: TStream);
  end;

  /// <summary>
  ///   A scene whose whole state the snapshot of a saved game can keep (issue #253): the map of a campaign. A new scene
  ///   of the same map type, entered, takes back what SaveState wrote and then plays on as the one that wrote it
  /// </summary>
  IWarSnapshotScene = interface
    ['{E3A7C915-4D28-4B6F-9A03-1C85B2E7D460}']
    /// <summary>
    ///   False when this moment cannot be kept (not a campaign map, a drawing of debug on, ...): the saved game is then
    ///   the history only, and loading it plays it again
    /// </summary>
    function CanSaveState: Boolean;
    /// <summary>The type of the campaign map (117..140): the scene that LoadState wants is a map of this type</summary>
    function SnapshotMapType: Integer;
    /// <summary>Writes the state of the scene and of its model, to be asked between two frames</summary>
    procedure SaveState(const AStream: TStream);
    /// <summary>
    ///   Takes back what SaveState wrote, on a scene of the same map type just entered. EWarException if the data are not
    ///   of this map or are damaged; the scene is then to be thrown away
    /// </summary>
    procedure LoadState(const AStream: TStream);
  end;

  /// <summary>
  ///   What the buttons Save and Load of the menus ask of the program (the original has the buttons and no handler):
  ///   the program saves or loads its quick slot between two frames, never in the middle of one. May be nil in the
  ///   services of a game: then the buttons do nothing, as in the original
  /// </summary>
  IWarSessionRequests = interface
    /// <summary>Requests that the game be saved.</summary>
    ['{7A4E1C58-92D3-4B06-AF71-3E8D05B2C9F4}']
    procedure RequestSave;
    /// <summary>Requests that a saved game be loaded.</summary>
    procedure RequestLoad;
  end;

  /// <summary>A scene: the functions of a WarSceneDescriptor</summary>
  IWarScene = interface
    /// <summary>Returns the type of the scene.</summary>
    ['{1B6F83D0-E4A7-4259-8C1E-9A5D70C32B68}']
    function GetSceneType: TWarSceneType;
    /// <summary>enterSceneFunc</summary>
    procedure Enter;
    /// <summary>updateSceneFunc (or what wsc_updateScene does when there is none: the cheat panel and the animations)</summary>
    procedure Update;
    /// <summary>renderSceneFunc, the animations, renderOverlayFunc and the cheat panel, in the order of wsc_renderScene</summary>
    procedure Render;
    /// <summary>leaveSceneFunc</summary>
    procedure Leave;
    /// <summary>
    ///   SDL_EVENT_TEXT_INPUT (appendCheatTextInput): the characters the player typed. The mouse and the keys are not
    ///   events of a scene: they are read from the input, as the original does
    /// </summary>
    procedure HandleTextInput(const AText: AnsiString);
    /// <summary>Type of the scene.</summary>
    property SceneType: TWarSceneType read GetSceneType;
  end;

implementation

end.
