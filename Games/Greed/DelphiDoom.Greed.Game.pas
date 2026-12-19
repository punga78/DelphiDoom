{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the game: all the parts of the logic together    }
{  Port of xGreed (Jim Valavanis): PlayLoop, UpdateView,                        }
{  InitData and maingame of raven.pas, INT_TimerISR of d_ints.pas, newplayer    }
{  of utils.pas                                                                 }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Game;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

// the tics and the positions are 32 bit numbers that wrap as in the original
{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types, DelphiDoom.Greed.Intf, DelphiDoom.Greed.SaveTypes,
  DelphiDoom.Greed.Save.Intf, DelphiDoom.Greed.Actor.Types, DelphiDoom.Greed.LinkedPool,
  DelphiDoom.Greed.World.Intf, DelphiDoom.Greed.Random, DelphiDoom.Greed.Frame.Intf,
  DelphiDoom.Greed.Sound.Intf, DelphiDoom.Greed.Listener.Intf, DelphiDoom.Greed.Music.Intf,
  DelphiDoom.Greed.SoundEffects.Intf,
  DelphiDoom.Greed.Game.Intf, DelphiDoom.Greed.Messages.Intf, DelphiDoom.Greed.PlayerHealth.Intf,
  DelphiDoom.Greed.SpriteKiller.Intf, DelphiDoom.Greed.Game.State, DelphiDoom.Greed.Level.Intf,
  DelphiDoom.Greed.CheatHost.Intf, DelphiDoom.Greed.ItemHost.Intf, DelphiDoom.Greed.LevelHost.Intf,
  DelphiDoom.Greed.SwitchHost.Intf, DelphiDoom.Greed.TicParts.Intf,
  DelphiDoom.Greed.PlayerControl.Intf, DelphiDoom.Greed.GameView.Intf, DelphiDoom.Greed.GameView.Types,
  DelphiDoom.Greed.GameRenderer.Intf,
  DelphiDoom.Greed.GameRendererFactory.Intf, DelphiDoom.Greed.RenderMemory.Intf,
  DelphiDoom.Greed.Mouse.Intf,
  DelphiDoom.Greed.Inventory, DelphiDoom.Greed.Game.Parts, DelphiDoom.Greed.Net.Intf, DelphiDoom.Greed.NetHost.Intf;

const
  /// <summary>MAX_VIEW_WIDTH and MAX_VIEW_HEIGHT: the view in which the weapon and the status bar are placed</summary>
  GREED_GAME_VIEW_WIDTH = 320;
  GREED_GAME_VIEW_HEIGHT = 200;
  /// <summary>
  ///   windowHeight when the program starts (RF_Startup sets the view of 640 x 400): newplayer of the first game
  ///   puts it in player.scrollmax
  /// </summary>
  GREED_GAME_START_WINDOW_HEIGHT = 400;
  /// <summary>AMBIENTLIGHT: SC.ambientlight of a game without a configuration file</summary>
  GREED_GAME_AMBIENT_LIGHT = 2048;

type
  /// <summary>Where the rear view camera of the enemy view looks from (x, y, z and angle of a pevent_t)</summary>
  TGreedEnemyView = record
    X, Y, Z: TGreedFixed;
    Angle: Integer;
  end;

  /// <summary>
  ///   A game of Greed: the state, the world, the lists of sprites and elevators and every part of the logic
  ///   (spawner, sprites, player, weapons, items, switches, doors, elevators, events, the life of a map), wired to
  ///   each other, and the loop of the original cut in the two pieces that its program calls:
  ///   Tic is what the timer of the original does 70 times a second (INT_TimerISR: the clock goes on, the commands
  ///   are read on the odd tics, PlayerCommand moves the player); Frame is one turn of PlayLoop: the flags that the
  ///   commands raised are served (inventory, use, warp jammer, nexus, end of the level, grenade, warp, secret
  ///   codes), the level lives (TimeUpdate, twelve times a turn as in the original: sprites, processes of the
  ///   script, spawn areas, elevators, bonus item), walls and flats are animated, warps and doors are checked, the
  ///   view is drawn (UpdateView: the renderer calls back for four of the TimeUpdate and for the shot), the weapon
  ///   in the hand goes on with its animation. NewGame is newplayer and the start of maingame.
  ///   What is drawn over the view and what is shown between the maps is asked of IGreedGameView; the messages of
  ///   IGreedMessages; the sounds of IGreedSoundEffects and IGreedMusic; the commands come from IGreedControls.
  ///   The rear view camera (RearView) is a second view of 64 x 64 pixels drawn by the same renderer before the
  ///   view of the player, every CameraDelay tics while it is on: its picture is given to the view with the overlay.
  ///   The net game: AttachNet gives the game the session (the Net* routines of net.pas); the wait for the other
  ///   players (NetWaitStart) is run by the program before the first turn.
  ///   Recording and playing a game are a job of the program (TGreedDemoRecorder, TGreedDemoPlayer): the game only
  ///   needs its commands, its clock and its tics to be the same.
  ///   Not ported: the VR helmet (the TimeUpdate of RF_CheckActionFlag are always made, as with SC.vrhelmet 0).
  ///   Difference: the original runs the timer in a thread, held while a view is drawn; here the program calls Tic
  ///   between two Frame
  /// </summary>
  TGreedGame = class  // stile-ok: S05 il record e' il solo dato che la partita riceve per la vista
  strict private
    FParts: TGreedGameParts;
    FLogicHost: IInterface;
    FViewHost: IInterface;
    FRenderHost: IInterface;
    FListener: IGreedListener;
    FSampler: IGreedControlsSampler;
    FMapLoader: IGreedMapLoader;
    FSaveGames: IGreedSaveGames;
    FStatusBar: Boolean;
    FCameraDelay: Integer;
    FWeaponX: Integer;
    FWeaponY: Integer;
    FStartPending: Boolean;
    FRearFrame: TGreedFrame;
    FRearBuffer: TBytes;
    FEnemyView: TGreedEnemyView;
    FNetLeft: Boolean;
    function GetState: TGreedGameState;
    function GetNetHost: IGreedNetHost;
    procedure PlayTurn(var AFrame: TGreedFrame);
    function GetWorld: IGreedWorld;
    function GetInventory: TGreedInventory;
    function GetQuitGame: Boolean;
    function GetDead: Boolean;
    function GetMap: Integer;
    function GetAmbientLight: Integer;
    procedure SetAmbientLight(AValue: Integer);
    function GetLowResolution: Boolean;
    procedure SetLowResolution(AValue: Boolean);
    function GetViolence: Boolean;
    function GetMouse: IGreedMouse;
    procedure SetMouse(const AValue: IGreedMouse);
    procedure SetViolence(AValue: Boolean);
    function GetOriginalLightOverflow: Boolean;
    procedure SetOriginalLightOverflow(AValue: Boolean);
    procedure CreateParts;
    procedure InitData;
    function LastMap: Integer;
    procedure ServeToggles;
    procedure ServeInventory;
    procedure AnimateWalls;
    procedure ServeDisplayToggles;
    procedure RearView;
    procedure ServeRearView;
    procedure UpdateView(var AFrame: TGreedFrame);
    procedure SelectNewSong;
    procedure RunMenu;
    procedure RunHelp;
    procedure RunBrief;
    procedure RunQuickExit;
    procedure RunPause;
  public
    /// <summary>
    ///   Everything is asked as an interface: the archive of the lumps, what loads a map, what makes the renderer
    ///   (the game gives it its sprites, its clock and its random numbers), the commands of the player, the sound
    ///   effects and the music, the random numbers (rndofs: one sequence for the whole game), the saved games, the
    ///   clock of the system (the original adds it to some random choices), the view (status bar, screens, films,
    ///   menus) and the line of the messages. EArgumentNilException if one is nil
    /// </summary>
    constructor Create(const AArchive: IGreedArchive; const AMapLoader: IGreedMapLoader;
      const ARendererFactory: IGreedGameRendererFactory; const AControls: IGreedControls;
      const AEffects: IGreedSoundEffects; const AMusic: IGreedMusic; const ARandom: IGreedRandom;
      const ASaveGames: IGreedSaveGames; const AClock: IGreedSystemClock; const AView: IGreedGameView;
      const AMessages: IGreedMessages);
    destructor Destroy; override;
    /// <summary>
    ///   DEMO, GAME1, GAME2 and GAME3 of constant.pas: the demo ends after the map 2, the episodes after the maps
    ///   7, 15 and 21. AEpisode is 1..3 (anything else is the episode 3, as in the original)
    /// </summary>
    procedure SetEdition(ADemo: Boolean; AEpisode: Integer);
    /// <summary>
    ///   newplayer(map, chartype, difficulty) and the start of maingame: a new player of that character (0..5) on
    ///   that map (the first is 0), the map loaded with its script and its sprites, the clock at zero
    /// </summary>
    procedure NewGame(AMap, ACharacter, ADifficulty: Integer);
    /// <summary>
    ///   What maingame does before PlayLoop: the data of the loop (InitData) and the first light. NewGame already
    ///   does it; a game loaded from the menu before play (LoadGame) needs it (StartPending) and clears the flag
    /// </summary>
    procedure StartPlay;
    /// <summary>INT_TimerISR: one tic of the timer. Nothing once the game is over (QuitGame)</summary>
    procedure Tic;
    /// <summary>
    ///   One turn of PlayLoop; the view is drawn into AFrame (any size up to 640 x 400) unless the turn ends
    ///   before (a film was played, the level ended the game). Nothing once the game is over
    /// </summary>
    procedure Frame(var AFrame: TGreedFrame);
    /// <summary>SaveGame(n) and LoadGame(n) of utils.pas</summary>
    procedure SaveGame(ANumber: Integer);
    /// <summary>LoadGame(n) of utils.pas: loads the saved game of that number; False on failure</summary>
    function LoadGame(ANumber: Integer): Boolean;
    /// <summary>
    ///   The game becomes a net game (netmode of the original, set by the parameter "-net" before anything is
    ///   loaded): ALink is the session (TGreedNetSession, made with State, the parts and NetHost of this game; see
    ///   TGreedNetFactory). To call before NewGame: the player starts at the place of its number, the others are
    ///   told what it does and what they do arrives during the turns of the loop. A game of one player never
    ///   calls it and nothing changes for it. EArgumentNilException if ALink is nil
    /// </summary>
    procedure AttachNet(const ALink: IGreedNetLink);
    /// <summary>
    ///   What maingame does after PlayLoop in a net game: NetQuitGame, once. Frame does it when the game is over
    ///   (QuitGame); a program that stops playing before that calls it. Nothing in a game of one player
    /// </summary>
    procedure LeaveNet;
    /// <summary>What the session of a net game asks of this game when a packet says so</summary>
    property NetHost: IGreedNetHost read GetNetHost;
    /// <summary>The globals of the original: the player, the clocks, the flags</summary>
    property State: TGreedGameState read GetState;
    /// <summary>The world of the current map</summary>
    property World: IGreedWorld read GetWorld;
    /// <summary>The parts, for who needs more than the game says (tests, tools)</summary>
    property Parts: TGreedGameParts read FParts;
    /// <summary>The objects that the player carries</summary>
    property Inventory: TGreedInventory read GetInventory;
    /// <summary>Where the player is, for the sound effects</summary>
    property Listener: IGreedListener read FListener;
    /// <summary>quitgame: the player left, or the last map of the edition ended</summary>
    property QuitGame: Boolean read GetQuitGame;
    /// <summary>player.angst = 0: the restart command starts the map again</summary>
    property Dead: Boolean read GetDead;
    /// <summary>player.map</summary>
    property Map: Integer read GetMap;
    /// <summary>SC.ambientlight (0..4096): the light of the level when no warp is changing it</summary>
    property AmbientLight: Integer read GetAmbientLight write SetAmbientLight;
    /// <summary>
    ///   lowresolution of raven.pas: the look up and down has half the range and half the speed, as LoadData does;
    ///   the size of the view is the one of the frame given to Frame
    /// </summary>
    property LowResolution: Boolean read GetLowResolution write SetLowResolution;
    /// <summary>SC.violence: blood and corpses</summary>
    property Violence: Boolean read GetViolence write SetViolence;
    /// <summary>
    ///   The mouse that the game puts back in the middle of the window when the player is moved by a warp or a
    ///   level starts (ResetMouse of d_ints.pas); nil, the default, if none is installed. Its buttons and its
    ///   movement come with the commands (IGreedControls)
    /// </summary>
    property Mouse: IGreedMouse read GetMouse write SetMouse;
    /// <summary>
    ///   The status bar is shown (currentViewSize is not the full view): drawing it chooses an item of the
    ///   inventory when none is chosen. True by default
    /// </summary>
    property StatusBar: Boolean read FStatusBar write FStatusBar;
    /// <summary>SC.camdelay: tics between two pictures of the rear view (TICRATE = one picture and off)</summary>
    property CameraDelay: Integer read FCameraDelay write FCameraDelay;
    /// <summary>
    ///   rearbuf: the last picture of the rear view camera (64 x 64 pixels as the renderer made them, before
    ///   I_TranslateBuffer); nil until the camera takes its first picture
    /// </summary>
    property RearBuffer: TBytes read FRearBuffer;
    /// <summary>
    ///   The defect of the original with the light of a very hot sprite on the first or on the last row of the
    ///   map: the light is written outside reallight, over mapflags, actionflag (the weapon of the player fires by
    ///   itself) and the variables of the renderer (TGreedLightOverflow). False, the default: the light outside
    ///   the map is dropped, as the comparison with the original does (its harness gives reallight room)
    /// </summary>
    property OriginalLightOverflow: Boolean read GetOriginalLightOverflow write SetOriginalLightOverflow;
    /// <summary>
    ///   playerdata[goalitem - 1] of net.pas for the camera: where the rear view looks from when the secret code
    ///   "taco" (enemy view) is on and a goal item is chosen. All zero out of a net game, as in the original
    /// </summary>
    property EnemyView: TGreedEnemyView read FEnemyView write FEnemyView;
    /// <summary>A game was loaded (LoadGame) and StartPlay has not run since; NewGame clears it</summary>
    property StartPending: Boolean read FStartPending;
    /// <summary>weaponx and weapony of the last view, in the 320 x 200 view</summary>
    property WeaponX: Integer read FWeaponX;
    /// <summary>weapony of the last view, in the 320 x 200 view</summary>
    property WeaponY: Integer read FWeaponY;
  end;

implementation

uses
  DelphiDoom.Greed.World, DelphiDoom.Greed.Terrain, DelphiDoom.Greed.Game.Constants, DelphiDoom.Greed.Game.Tables,
  DelphiDoom.Greed.Render.Types, DelphiDoom.Greed.Spawner.Intf, DelphiDoom.Greed.Events.Intf,
  DelphiDoom.Greed.MapSession.Intf, DelphiDoom.Greed.Spawner, DelphiDoom.Greed.Events,
  DelphiDoom.Greed.SpriteLogic, DelphiDoom.Greed.SpriteLogic.Intf, DelphiDoom.Greed.SpriteDeath,
  DelphiDoom.Greed.Player.Intf, DelphiDoom.Greed.PlayerRules, DelphiDoom.Greed.PlayerMovement,
  DelphiDoom.Greed.PlayerControl, DelphiDoom.Greed.PlayerWeapons, DelphiDoom.Greed.WeaponPictures,
  DelphiDoom.Greed.Elevator.Intf, DelphiDoom.Greed.ElevatorRules, DelphiDoom.Greed.Door.Intf,
  DelphiDoom.Greed.DoorRules, DelphiDoom.Greed.ItemRules, DelphiDoom.Greed.SwitchRules,
  DelphiDoom.Greed.LevelRules, DelphiDoom.Greed.CheatCodes, DelphiDoom.Greed.MapSession,
  DelphiDoom.Greed.Game.Hosts.Logic, DelphiDoom.Greed.Game.Hosts.View, DelphiDoom.Greed.Game.Hosts.Render,
  DelphiDoom.Greed.LightOverflow;

const
  TIC_RATE = 70;
  /// the maps at which each edition is over (PlayLoop)
  END_MAP_DEMO = 3;
  END_MAP_GAME1 = 8;
  END_MAP_GAME2 = 16;
  END_MAP_GAME3 = 22;
  WALL_ANIMATION_TICS = 12;
  DAMAGE_FLOOR_HURT = 30;
  /// F_DAMAGE of r_refdef.pas, in the flags of a floor
  FLOOR_DAMAGE = 1 shl 7;
  SONG_COUNT = 32;
  /// the flats and the wall that the loop animates, three pictures each
  ANIMATED_FLATS: array[0..1] of Integer = (57, 217);
  ANIMATED_WALL = 228;
  SPECIAL_EFFECT_NEVER = $7FFFFFFF;

{ TGreedGame }

constructor TGreedGame.Create(const AArchive: IGreedArchive; const AMapLoader: IGreedMapLoader;
  const ARendererFactory: IGreedGameRendererFactory; const AControls: IGreedControls;
  const AEffects: IGreedSoundEffects; const AMusic: IGreedMusic; const ARandom: IGreedRandom;
  const ASaveGames: IGreedSaveGames; const AClock: IGreedSystemClock; const AView: IGreedGameView;
  const AMessages: IGreedMessages);
var
  LRenderHost: TGreedGameRenderHost;
begin
  inherited Create;
  if not Assigned(AArchive) then
    raise EArgumentNilException.Create('AArchive');
  if not Assigned(AMapLoader) then
    raise EArgumentNilException.Create('AMapLoader');
  if not Assigned(ARendererFactory) then
    raise EArgumentNilException.Create('ARendererFactory');
  if not Assigned(AControls) then
    raise EArgumentNilException.Create('AControls');
  if not Assigned(AEffects) then
    raise EArgumentNilException.Create('AEffects');
  if not Assigned(AMusic) then
    raise EArgumentNilException.Create('AMusic');
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create('ARandom');
  if not Assigned(ASaveGames) then
    raise EArgumentNilException.Create('ASaveGames');
  if not Assigned(AClock) then
    raise EArgumentNilException.Create('AClock');
  if not Assigned(AView) then
    raise EArgumentNilException.Create('AView');
  if not Assigned(AMessages) then
    raise EArgumentNilException.Create('AMessages');
  FMapLoader := AMapLoader;
  FSaveGames := ASaveGames;
  FStatusBar := True;
  // SC.camdelay of InitDefaults
  FCameraDelay := TIC_RATE div 2;
  Supports(AControls, IGreedControlsSampler, FSampler);
  FParts := TGreedGameParts.Create;
  FParts.Archive := AArchive;
  FParts.Random := ARandom;
  FParts.Clock := AClock;
  FParts.Effects := AEffects;
  FParts.Music := AMusic;
  FParts.View := AView;
  FParts.Messages := AMessages;
  FParts.Controls := AControls;
  FParts.AmbientLight := GREED_GAME_AMBIENT_LIGHT;
  FParts.GameEpisode := 1;
  FParts.World := TGreedWorld.Create;
  FParts.Sprites := TGreedLinkedPool<TGreedSprite>.Create(GREED_MAX_SPRITES, 'sprites');
  FParts.Elevators := TGreedLinkedPool<TGreedElevator>.Create(GREED_MAX_ELEVATORS, 'elevators');
  FParts.State := TGreedGameState.Create(FParts.World, FParts.Sprites, FParts.Elevators);
  // playernum of net.pas is 1 in a game that is not in a net: the shots and the mines of the player carry it
  FParts.State.PlayerNum := 1;
  // InitDefaults of modplay.pas: the first newlights brings the light up to the one of the settings
  FParts.State.Lighting := 1;
  FParts.State.ChangeLight := FParts.AmbientLight;
  FLogicHost := TGreedGameLogicHost.Create(FParts);
  FViewHost := TGreedGameViewHost.Create(FParts);
  LRenderHost := TGreedGameRenderHost.Create(FParts);
  FRenderHost := LRenderHost;
  FListener := LRenderHost;
  FParts.Renderer := ARendererFactory.CreateRenderer(FParts.Sprites, LRenderHost, ARandom);
  if not Assigned(FParts.Renderer) then
    raise EArgumentNilException.Create('ARendererFactory.CreateRenderer');
  FParts.Renderer.SetActionHook(LRenderHost);
  CreateParts;
end;

procedure TGreedGame.CreateParts;
var
  LParts: TGreedGameParts;
  LSound: IGreedGameSound;
  LHealth: IGreedPlayerHealth;
  LKiller: IGreedSpriteKiller;
begin
  LParts := FParts;
  LSound := FLogicHost as IGreedGameSound;
  LHealth := FLogicHost as IGreedPlayerHealth;
  LKiller := FLogicHost as IGreedSpriteKiller;
  LParts.Spawner := TGreedSpawner.Create(LParts.State, LParts.Archive, LParts.Random, LSound,
    FRenderHost as IGreedSpritePictures);
  LParts.SpawnerIntf := LParts.Spawner;
  LParts.Events := TGreedEvents.Create(LParts.State, LParts.Archive, LParts.SpawnerIntf, LSound,
    FViewHost as IGreedEventHost);
  LParts.EventsIntf := LParts.Events;
  LParts.PlayerRules := TGreedPlayerRules.Create(FLogicHost as IGreedPlayerContext, FLogicHost as IGreedPlayerFeedback);
  LParts.Movement := TGreedPlayerMovement.Create(LParts.World, FLogicHost as IGreedMovementHost);
  LParts.Movement.DoorSoundSink := FLogicHost as IGreedDoorSoundSink;
  LParts.Death := TGreedSpriteDeath.Create(LParts.Sprites, FLogicHost as IGreedDeathHost);
  LParts.SpriteLogic := TGreedSpriteLogic.Create(LParts.State, LParts.SpawnerIntf, LParts.Random, LSound, LHealth,
    LKiller,
    FLogicHost as IGreedSpriteHost);
  // reallight: the sprites light the tiles that the renderer draws
  if Assigned(LParts.Renderer.TileLights) then
    LParts.SpriteLogic.RealLight := LParts.Renderer.TileLights;
  LParts.ElevatorRules := TGreedElevatorRules.Create(LParts.World, LParts.Elevators, FLogicHost as IGreedElevatorHost);
  LParts.DoorRules := TGreedDoorRules.Create(LParts.World, FLogicHost as IGreedDoorHost);
  LParts.WeaponPictures := TGreedWeaponPictures.Create(LParts.State, LParts.Archive);
  LParts.WeaponView := LParts.WeaponPictures;
  LParts.Weapons := TGreedPlayerWeapons.Create(LParts.State, LParts.SpawnerIntf, LSound, LParts.WeaponView);
  LParts.WeaponsIntf := LParts.Weapons;
  LParts.Control := TGreedPlayerControl.Create(LParts.State, LParts.Movement, LParts.Controls,
    FLogicHost as IGreedPlayerControlHost,
    LParts.WeaponsIntf);
  LParts.Inventory := TGreedInventory.Create(LParts.State, LParts.SpawnerIntf, LSound, LHealth, LParts.Messages);
  LParts.Items := TGreedItemRules.Create(LParts.State, LParts.SpawnerIntf, LSound, LParts.EventsIntf, LParts.Messages,
    LHealth, LParts.Random,
    LParts.Clock, FViewHost as IGreedItemHost);
  LParts.Switches := TGreedSwitchRules.Create(LParts.State, LSound, LParts.EventsIntf, FLogicHost as IGreedSwitchHost);
  LParts.Level := TGreedLevelRules.Create(LParts.State, LParts.SpawnerIntf, LSound, LParts.Messages, LParts.Random,
    LParts.Clock,
    FLogicHost as IGreedTicParts, FViewHost as IGreedLevelHost);
  LParts.Cheats := TGreedCheatCodes.Create(LParts.State, LParts.Messages, LHealth, LKiller,
    FViewHost as IGreedCheatHost);
  LParts.Session := TGreedMapSession.Create(LParts.State, LParts.Archive, FMapLoader, LParts.Events,
    LParts.EventsIntf, LParts.SpawnerIntf,
    LParts.Random, FSaveGames, LParts.WeaponView, FViewHost as IGreedMapSessionHost);
end;

destructor TGreedGame.Destroy;
begin
  if Assigned(FParts) then
  begin
    if Assigned(FParts.Renderer) then
      FParts.Renderer.SetActionHook(nil);
    // the session of the net game has references to the parts
    if Assigned(FParts.State) then
      FParts.State.Net := nil;
    FreeAndNil(FParts.Session);
    FreeAndNil(FParts.Cheats);
    FreeAndNil(FParts.Level);
    FreeAndNil(FParts.Switches);
    FreeAndNil(FParts.Items);
    FreeAndNil(FParts.Inventory);
    FreeAndNil(FParts.Control);
    FParts.WeaponsIntf := nil;
    FParts.Weapons := nil;
    FParts.WeaponView := nil;
    FParts.WeaponPictures := nil;
    FreeAndNil(FParts.DoorRules);
    FreeAndNil(FParts.ElevatorRules);
    FreeAndNil(FParts.SpriteLogic);
    FreeAndNil(FParts.Death);
    FreeAndNil(FParts.Movement);
    FreeAndNil(FParts.PlayerRules);
    FParts.EventsIntf := nil;
    FParts.Events := nil;
    FParts.SpawnerIntf := nil;
    FParts.Spawner := nil;
    FParts.Renderer := nil;
  end;
  FListener := nil;
  FRenderHost := nil;
  FViewHost := nil;
  FLogicHost := nil;
  if Assigned(FParts) then
  begin
    FreeAndNil(FParts.State);
    FreeAndNil(FParts.Sprites);
    FreeAndNil(FParts.Elevators);
    FParts.World := nil;
  end;
  FreeAndNil(FParts);
  inherited Destroy;
end;

function TGreedGame.GetState: TGreedGameState;
begin
  Result := FParts.State;
end;

function TGreedGame.GetWorld: IGreedWorld;
begin
  Result := FParts.World;
end;

function TGreedGame.GetNetHost: IGreedNetHost;
begin
  Result := FLogicHost as IGreedNetHost;
end;

procedure TGreedGame.AttachNet(const ALink: IGreedNetLink);
begin
  if not Assigned(ALink) then
    raise EArgumentNilException.Create('ALink');
  FParts.State.Net := ALink;
  FParts.State.NetMode := True;
  // playernum := greedcom.consoleplayer (NetInit): the first player is 0, not 1 as in a game of one player
  FParts.State.PlayerNum := ALink.ConsolePlayer;
  FParts.State.NumPlayers := ALink.NumPlayers;
  FNetLeft := False;
end;

procedure TGreedGame.LeaveNet;
begin
  // maingame after PlayLoop: NetQuitGame, once
  if FParts.State.NetMode and not FNetLeft then
  begin
    FNetLeft := True;
    FParts.State.Net.QuitGame;
  end;
end;

function TGreedGame.GetInventory: TGreedInventory;
begin
  Result := FParts.Inventory;
end;

function TGreedGame.GetQuitGame: Boolean;
begin
  Result := FParts.State.QuitGame;
end;

function TGreedGame.GetDead: Boolean;
begin
  Result := FParts.State.Player.Angst = 0;
end;

function TGreedGame.GetMap: Integer;
begin
  Result := FParts.State.Player.Map;
end;

function TGreedGame.GetAmbientLight: Integer;
begin
  Result := FParts.AmbientLight;
end;

procedure TGreedGame.SetAmbientLight(AValue: Integer);
begin
  // as the sliders of the menu: the light goes to the new value at the next newlights
  FParts.AmbientLight := AValue;
  FParts.State.Lighting := 1;
  FParts.State.ChangeLight := AValue;
end;

function TGreedGame.GetLowResolution: Boolean;
begin
  Result := FParts.LowResolution;
end;

procedure TGreedGame.SetLowResolution(AValue: Boolean);
begin
  FParts.LowResolution := AValue;
  if AValue then
  begin
    FParts.Control.MaxScroll := GREED_MAXSCROLL1 div 2;
    FParts.Control.ScrollRate := GREED_SCROLLRATE1 div 2;
  end
  else
  begin
    FParts.Control.MaxScroll := GREED_MAXSCROLL1;
    FParts.Control.ScrollRate := GREED_SCROLLRATE1;
  end;
end;

function TGreedGame.GetMouse: IGreedMouse;
begin
  Result := FParts.Mouse;
end;

procedure TGreedGame.SetMouse(const AValue: IGreedMouse);
begin
  FParts.Mouse := AValue;
end;

function TGreedGame.GetViolence: Boolean;
begin
  Result := FParts.Spawner.Violence;
end;

procedure TGreedGame.SetViolence(AValue: Boolean);
begin
  FParts.Spawner.Violence := AValue;
end;

function TGreedGame.GetOriginalLightOverflow: Boolean;
begin
  Result := Assigned(FParts.SpriteLogic.LightOverflow);
end;

procedure TGreedGame.SetOriginalLightOverflow(AValue: Boolean);
var
  LMemory: IGreedRenderMemory;
begin
  if not AValue then
  begin
    FParts.SpriteLogic.LightOverflow := nil;
    Exit;
  end;
  Supports(FParts.Renderer, IGreedRenderMemory, LMemory);
  FParts.SpriteLogic.LightOverflow := TGreedLightOverflow.Create(FParts.World, FParts.Control, LMemory);
end;

procedure TGreedGame.SetEdition(ADemo: Boolean; AEpisode: Integer);
begin
  FParts.State.Demo := ADemo;
  FParts.State.Game1 := AEpisode = 1;
  FParts.State.Game2 := AEpisode = 2;
  FParts.State.Game3 := not (FParts.State.Game1 or FParts.State.Game2);
  FParts.GameEpisode := AEpisode;
end;

procedure TGreedGame.InitData;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  LState.QuitGame := False;
  LState.MapMode := 0;
  LState.HeatMode := False;
  LState.MotionMode := False;
  LState.TurnRate := 0;
  LState.MoveRate := 0;
  LState.FallRate := 0;
  LState.StrafRate := 0;
  LState.MapZoom := 8;
  LState.SecretBuf := '';
  FParts.Weapons.InitProbe;
  FParts.View.ResetDisplay;
end;

procedure TGreedGame.NewGame(AMap, ACharacter, ADifficulty: Integer);
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  // newplayer
  LState.GameLoaded := True;
  TGreedPlayerRules.NewPlayer(LState.Player, AMap, ACharacter, ADifficulty, LState.LevelScore,
    GREED_GAME_START_WINDOW_HEIGHT);
  FParts.Session.ResetEngine;
  (FViewHost as IGreedLevelHost).NewMap(LState.Player.Map, 1);
  LState.TimeCount := 0;
  LState.KeyboardDelay := 0;
  FParts.WeaponView.LoadWeapon(LState.Player.Weapons[0]);
  // maingame
  StartPlay;
  // PlayLoop
  LState.TimeCount := 0;
  // the map after the last one of the edition is not a map: newmap shows the end of the episode and loads
  // nothing. The original gets there only from EndLevel, which ends the game; a game that starts there is over
  // (the original would go on in an empty world, where CheckBonusItem never finds a tile)
  if AMap = LastMap then
    LState.QuitGame := True;
end;

procedure TGreedGame.StartPlay;
begin
  InitData;
  FParts.Control.NewLights;
  FStartPending := False;
end;

procedure TGreedGame.Tic;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  if LState.QuitGame then
    Exit;
  Inc(LState.TimeCount);
  if (LState.TimeCount and 1 <> 0) and Assigned(FSampler) then
    FSampler.ReadControls;
  FParts.Control.PlayerCommand;
end;

function TGreedGame.LastMap: Integer;
begin
  if FParts.State.Demo then
    Result := END_MAP_DEMO
  else if FParts.State.Game1 then
    Result := END_MAP_GAME1
  else if FParts.State.Game2 then
    Result := END_MAP_GAME2
  else
    Result := END_MAP_GAME3;
end;

procedure TGreedGame.ServeToggles;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  if LState.ToggleAutoRun then
  begin
    LState.AutoRun := not LState.AutoRun;
    if LState.AutoRun then
      FParts.Messages.WriteMessage('Auto-Run On')
    else
      FParts.Messages.WriteMessage('Auto-Run Off');
    LState.ToggleAutoRun := False;
  end;
  if LState.ToggleAutoTarget then
  begin
    LState.AutoTarget := not LState.AutoTarget;
    if LState.AutoTarget then
      FParts.Messages.WriteMessage('Auto-Target On')
    else
      FParts.Messages.WriteMessage('Auto-Target Off');
    LState.ToggleAutoTarget := False;
  end;
end;

procedure TGreedGame.ServeInventory;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  if LState.GoIRight then
  begin
    FParts.Inventory.Right;
    LState.GoIRight := False;
  end;
  if LState.GoILeft then
  begin
    FParts.Inventory.Left;
    LState.GoILeft := False;
  end;
  if LState.UseItem then
  begin
    FParts.Inventory.Use;
    LState.UseItem := False;
  end;
end;

procedure TGreedGame.AnimateWalls;
var
  LState: TGreedGameState;
  LStep, LIndex, LPicture, LFlat: Integer;
begin
  LState := FParts.State;
  if LState.TimeCount < LState.WallAnimationTime then
    Exit;
  Inc(LState.WallAnimCount);
  // the three pictures of each animation turn: 0 the next one, 1 the one before, 2 its own
  case LState.WallAnimCount mod 3 of
    0: LStep := 1;
    1: LStep := 2;
  else
    LStep := 0;
  end;
  for LIndex := 0 to 2 do
  begin
    LPicture := (LIndex + LStep) mod 3;
    for LFlat in ANIMATED_FLATS do
      FParts.Renderer.SetFlatTranslation(LFlat + LIndex, LFlat + LPicture);
    FParts.Renderer.SetWallTranslation(ANIMATED_WALL + LIndex, ANIMATED_WALL + LPicture);
  end;
  LState.WallAnimationTime := LState.TimeCount + WALL_ANIMATION_TICS;
  if (FParts.World.GetValue(gpFloorFlags, LState.Player.MapSpot) and FLOOR_DAMAGE <> 0) and
    (LState.Player.Z = TGreedTerrain.FloorZ(FParts.World, LState.Player.X, LState.Player.Y) + LState.Player.Height) then
    FParts.PlayerRules.Hurt(LState.Player, DAMAGE_FLOOR_HURT);
end;

procedure TGreedGame.ServeDisplayToggles;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  if LState.ToggleHeatMode then
  begin
    if LState.HeatMode then
      LState.HeatMode := False
    else
    begin
      LState.HeatMode := True;
      if LState.MapMode = 2 then
        LState.MapMode := 1;
    end;
    LState.ToggleHeatMode := False;
  end;
  if LState.ToggleMotionMode then
  begin
    if LState.MotionMode then
      LState.MotionMode := False
    else
    begin
      LState.MotionMode := True;
      if LState.MapMode = 2 then
        LState.MapMode := 1;
    end;
    LState.ToggleMotionMode := False;
  end;
  if LState.ToggleMapMode then
  begin
    case LState.MapMode of
      0:
        LState.MapMode := 1;
      1:
        if LState.HeatMode or LState.MotionMode then
          LState.MapMode := 0
        else
          LState.MapMode := 2;
      2:
        LState.MapMode := 0;
    end;
    LState.ToggleMapMode := False;
  end;
  if LState.ToggleGoalItem then
    FParts.Level.NewGoalItem;
end;

procedure TGreedGame.RearView;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  if Length(FRearFrame.Pixels) = 0 then
    FRearFrame := TGreedFrame.Make(GREED_REAR_VIEW_SIZE, GREED_REAR_VIEW_SIZE);
  // a whole view of the renderer: its four RF_CheckActionFlag run the level and the shot of the player, the walls
  // it sees are marked in the map of the player, its animations go on
  if (LState.EnemyViewMode <> 0) and (LState.GoalItem > 0) then
    // playerdata[goalitem - 1] of net.pas: the place of another player, which is all zero out of a net game
    FParts.Renderer.RenderCamera(FParts.World, LState.Player, FEnemyView.X, FEnemyView.Y, FEnemyView.Z,
      FEnemyView.Angle,
      FRearFrame)
  else
    FParts.Renderer.RenderCamera(FParts.World, LState.Player, LState.Player.X, LState.Player.Y, LState.Player.Z,
      LState.Player.Angle + GREED_WEST, FRearFrame);
  // rearbuf: the picture stays until the next one
  FRearBuffer := Copy(FRearFrame.Pixels, 0, GREED_REAR_VIEW_SIZE * GREED_REAR_VIEW_SIZE);
end;

procedure TGreedGame.ServeRearView;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  if LState.ToggleRearView then
  begin
    LState.RearViewOn := not LState.RearViewOn;
    LState.ToggleRearView := False;
    LState.RearViewDelay := LState.TimeCount;
  end;
  if LState.RearViewOn and (LState.TimeCount >= LState.RearViewDelay) then
  begin
    LState.RearViewTime := LState.TimeCount + 2 * TIC_RATE;
    RearView;
    LState.RearViewDelay := LState.TimeCount + FCameraDelay;
    if FCameraDelay = TIC_RATE then
      LState.RearViewOn := False;
  end;
end;

procedure TGreedGame.UpdateView(var AFrame: TGreedFrame);
var
  LState: TGreedGameState;
  LOverlay: TGreedViewOverlay;
  LHeadBob: Integer;
begin
  LState := FParts.State;
  FParts.Weapons.WeaponBobView := LState.WeapBob;
  LOverlay := Default(TGreedViewOverlay);
  LOverlay.TimeCount := LState.TimeCount;
  if LState.HeadBobOn then
    LHeadBob := TGreedGameTables.HeadMove[LState.HeadBob]
  else
    LHeadBob := 0;
  // the renderer calls CheckActionFlag four times: a TimeUpdate each, and the shot of the player
  FParts.Renderer.RenderView(FParts.World, LState.Player, LState.Player.X, LState.Player.Y,
    LState.Player.Z + LHeadBob, LState.Player.Angle,
    AFrame);
  FParts.Level.TimeUpdate;
  // the holo picture and the box of the rear view are drawn here by the original: the view draws them with the
  // rest of the overlay, the clock does not move in between
  LOverlay.RearViewVisible := (LState.TimeCount < LState.RearViewTime) and (Length(FRearBuffer) > 0);
  LOverlay.RearView := FRearBuffer;
  FParts.Level.TimeUpdate;
  LOverlay.WeaponVisible := LState.Player.Angst <> 0;
  LOverlay.WeaponLump := -1;
  if LOverlay.WeaponVisible then
  begin
    FParts.Weapons.UpdateWeaponView(True, GREED_GAME_VIEW_WIDTH, GREED_GAME_VIEW_HEIGHT, FWeaponX, FWeaponY);
    LOverlay.WeaponLump := FParts.WeaponPictures.PictureLump(LState.WeapMode);
    LOverlay.WeaponX := FWeaponX;
    LOverlay.WeaponY := FWeaponY;
    LOverlay.WeaponMode := LState.WeapMode;
  end;
  FParts.Level.TimeUpdate;
  LOverlay.MapMode := LState.MapMode;
  LOverlay.HeatMode := LState.HeatMode;
  LOverlay.MotionMode := LState.MotionMode;
  // displayinventory of the status bar
  // displayinventory of the status bar chooses an item when none is chosen or the chosen one is finished
  if FStatusBar and ((FParts.Inventory.Cursor = GREED_INVENTORY_NONE) or
    (LState.Player.Inventory[FParts.Inventory.Cursor] = 0)) then
    FParts.Inventory.Right;
  FParts.View.DrawOverlay(AFrame, LOverlay);
  // the line that the player typed for the others (netmsgstatus 2: the enter key)
  if FParts.Control.NetMsgStatus = 2 then
  begin
    if LState.NetMode then
      LState.Net.SendMessage(AnsiString(FParts.Control.NetMessage));
    FParts.Control.NetMsgStatus := 0;
  end;
  FParts.Level.TimeUpdate;
end;

procedure TGreedGame.SelectNewSong;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  Inc(LState.SongNum);
  LState.SongNum := LState.SongNum mod SONG_COUNT;
  (FViewHost as IGreedMapSessionHost).SelectSong(LState.SongNum);
  LState.NewSong := False;
end;

procedure TGreedGame.RunMenu;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  LState.Player.TimeCount := LState.TimeCount;
  if FParts.View.ShowMenu then
    LState.QuitGame := True;
  // the clock of a net game does not stop for a menu
  if not LState.NetMode then
    LState.TimeCount := LState.Player.TimeCount;
  LState.ActivateMenu := False;
  LState.KeyboardDelay := LState.TimeCount + GREED_KBDELAY;
end;

procedure TGreedGame.RunHelp;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  LState.Player.TimeCount := LState.TimeCount;
  FParts.View.ShowHelp;
  LState.ActivateHelp := False;
  LState.TimeCount := LState.Player.TimeCount;
  LState.KeyboardDelay := LState.TimeCount + GREED_KBDELAY;
end;

procedure TGreedGame.RunBrief;
begin
  FParts.View.MissionBriefing(FParts.State.Player.Map);
  FParts.State.ActivateBrief := False;
end;

procedure TGreedGame.RunQuickExit;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  LState.QuickExit := False;
  if FParts.View.ConfirmQuit then
    LState.QuitGame := True;
  LState.KeyboardDelay := LState.TimeCount + GREED_KBDELAY;
end;

procedure TGreedGame.RunPause;
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  if LState.Paused then
  begin
    LState.GamePause := True;
    if LState.NetMode then
      LState.Net.Pause;
  end;
  LState.Player.TimeCount := LState.TimeCount;
  FParts.View.ShowPause;
  LState.TimeCount := LState.Player.TimeCount;
  if LState.Paused and LState.NetMode then
    LState.Net.UnPause;
  LState.Paused := False;
  LState.GamePause := False;
  LState.KeyboardDelay := LState.TimeCount + GREED_KBDELAY;
end;

procedure TGreedGame.Frame(var AFrame: TGreedFrame);
begin
  if FParts.State.QuitGame then
  begin
    LeaveNet;
    Exit;
  end;
  PlayTurn(AFrame);
  if FParts.State.QuitGame then
    LeaveNet;
end;

procedure TGreedGame.PlayTurn(var AFrame: TGreedFrame);
var
  LState: TGreedGameState;
begin
  LState := FParts.State;
  // a film was played (the player died in it): nothing moves until the player asks to start again
  if LState.FliPlayed <> 0 then
  begin
    if LState.DeadRestart then
      FParts.Level.StartOver(2);
    Exit;
  end;
  ServeToggles;
  ServeInventory;
  if LState.CheckTrigger then
  begin
    LState.CheckTrigger := False;
    FParts.Switches.CheckHere(True, LState.Player.X, LState.Player.Y, LState.Player.Angle);
    if LState.FliPlayed <> 0 then
      Exit;
  end;
  if LState.WarpJammer then
    FParts.Level.JamWarps;
  if LState.FallDamage <> 0 then
  begin
    // just makes a grunt sound
    FParts.Effects.Start(GREED_SN_HIT0 + LState.Player.CharType, 15, LState.Player.X, LState.Player.Y);
    if LState.NetMode then
      LState.Net.SoundEffect(GREED_SN_HIT0 + LState.Player.CharType, 15, LState.Player.X, LState.Player.Y);
    LState.FallDamage := 0;
  end;
  // a net game has no exit: the level never ends
  if (LState.Player.LevelScore = 0) and (not LState.ExitExists) and (not LState.NetMode) and
    (((LState.Primaries[0] <> -1) and (LState.Player.Primaries[0] = LState.PCount[0])) or
      (LState.Primaries[0] = -1)) and
    (((LState.Primaries[2] <> -1) and (LState.Player.Primaries[1] = LState.PCount[1])) or
      (LState.Primaries[2] = -1)) then
    FParts.Level.PrepareNexus;
  if LState.ExitLevel then
  begin
    FParts.Level.EndLevel;
    if LState.Player.Map >= LastMap then
    begin
      LState.QuitGame := True;
      Exit;
    end;
  end;
  if LState.TimeCount > LState.SpecialEffectTime then
  begin
    LState.SpecialEffect := 0;
    LState.SpecialEffectTime := SPECIAL_EFFECT_NEVER;
  end;
  if FParts.Inventory.FireGrenade then
    FParts.Inventory.ThrowGrenade;
  if LState.Warping <> 0 then
    FParts.Level.WarpAnim;
  // check special code flag
  FParts.Cheats.SpecialCode;
  // update sprite movement
  FParts.Level.TimeUpdate;
  AnimateWalls;
  FParts.Items.CheckWarps(LState.Player.X, LState.Player.Y);
  if LState.FliPlayed <> 0 then
    Exit;
  FParts.DoorRules.Check(LState.Player.X, LState.Player.Y);
  if LState.DeadRestart then
    FParts.Level.StartOver(2);
  if FParts.Control.ResizeScreen then
  begin
    FParts.View.ChangeViewSize(FParts.Control.BiggerScreen);
    FParts.Control.ResizeScreen := False;
  end;
  if LState.ScrollView <> 0 then
    FParts.Control.ChangeScroll;
  FParts.Level.TimeUpdate;
  ServeDisplayToggles;
  ServeRearView;
  UpdateView(AFrame);
  if LState.NewSong then
    SelectNewSong;
  if LState.ActivateMenu then
    RunMenu;
  if LState.ActivateHelp then
    RunHelp;
  if LState.ActivateBrief then
    RunBrief;
  FParts.Level.TimeUpdate;
  if LState.QuickExit then
    RunQuickExit;
  if LState.NetMode then
    LState.Net.GetData;
  // netpaused: another player of the net game paused
  if LState.Paused or (LState.NetMode and LState.Net.Paused) then
    RunPause;
  Inc(LState.Frames);
  FParts.Level.TimeUpdate;
  // update lights if necessary
  if LState.ChangeLight <> 0 then
    FParts.Control.NewLights;
  // update weapon to be displayed
  FParts.WeaponsIntf.AdvanceWeaponMode;
end;

procedure TGreedGame.SaveGame(ANumber: Integer);
begin
  FParts.Session.SaveGame(ANumber);
end;

function TGreedGame.LoadGame(ANumber: Integer): Boolean;
begin
  Result := FParts.Session.LoadGame(ANumber);
  if Result then
  begin
    FStartPending := True;
    FParts.Renderer.SetBackdrop(FParts.Events.Backdrop);
  end;
end;

end.
