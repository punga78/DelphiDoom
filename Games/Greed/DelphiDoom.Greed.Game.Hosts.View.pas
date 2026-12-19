{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the parts of the game ask of the screen,    }
{  of the music and of the loading of a map                                     }
{  Port of xGreed (Jim Valavanis): the calls of raven.pas,                      }
{  utils.pas and event.pas to display.pas, menu.pas, modplay.pas and playfli    }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Game.Hosts.View;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types, DelphiDoom.Greed.Level.Intf, DelphiDoom.Greed.CheatHost.Intf,
  DelphiDoom.Greed.ItemHost.Intf, DelphiDoom.Greed.LevelHost.Intf, DelphiDoom.Greed.LevelNetHost.Intf,
  DelphiDoom.Greed.Events.Intf,
  DelphiDoom.Greed.MapSession.Intf, DelphiDoom.Greed.Game.Parts;

type
  /// <summary>
  ///   The hosts of the items, of the level, of the secret codes, of the life of a map and of the events: what they
  ///   ask goes to the view of the game (IGreedGameView: status bar, screens, films), to the pictures of the weapon,
  ///   to the music, to the renderer (the tables of the light, the sky) and to the session that loads a map. The
  ///   object does not own the parts: it finds them in the TGreedGameParts of its game
  /// </summary>
  TGreedGameViewHost = class(TInterfacedObject, IGreedItemHost, IGreedLevelHost, IGreedCheatHost,
    IGreedMapSessionHost, IGreedEventHost, IGreedLevelNetHost)
  strict private
    FParts: TGreedGameParts;
    function GetSystemClock: Cardinal;
    function IGreedMapSessionHost.GetClock = GetSystemClock;
    procedure EngineWasReset;
    procedure IGreedMapSessionHost.ResetMouse = EngineWasReset;
  public
    /// <summary>EArgumentNilException if AParts is nil</summary>
    constructor Create(AParts: TGreedGameParts);
    // IGreedItemHost
    /// <summary>Refreshes the inventory display.</summary>
    procedure RefreshInventory;
    /// <summary>Refreshes the ammo display.</summary>
    procedure RefreshAmmo;
    /// <summary>Loads the pictures of a weapon.</summary>
    procedure LoadWeapon(AWeapon: Integer);
    /// <summary>Returns the height of the weapon picture.</summary>
    function GetWeaponPictureHeight: Integer;
    /// <summary>Resets the mouse state.</summary>
    procedure ResetMouse;
    // IGreedLevelHost
    /// <summary>Refreshes the goal item display.</summary>
    procedure RefreshGoalItem;
    /// <summary>Sets the total duration of the current effect in tics.</summary>
    procedure SetTotalEffectTime(ATics: Integer);
    /// <summary>Loads the color maps from a lump.</summary>
    procedure LoadColorMaps(const ALumpName: string);
    /// <summary>Returns the ambient light of the level.</summary>
    function GetAmbientLight: Integer;
    /// <summary>Fades out the level view.</summary>
    procedure FadeOutLevel;
    /// <summary>Resets the display.</summary>
    procedure ResetDisplay;
    /// <summary>Starts a new map.</summary>
    /// <param name="AMap">Map index.</param>
    procedure NewMap(AMap, AActivate: Integer);
    // IGreedLevelNetHost
    /// <summary>Respawns the player.</summary>
    procedure RespawnPlayer;
    // IGreedCheatHost
    /// <summary>Sets the current episode.</summary>
    procedure SetGameEpisode(AEpisode: Integer);
    /// <summary>Does nothing: the command of the player is always the one run by the game tic.</summary>
    procedure RestoreTimerHook;
    // IGreedMapSessionHost
    /// <summary>Selects the song of a map.</summary>
    procedure SelectSong(AMap: Integer);
    /// <summary>Stops the music.</summary>
    procedure StopMusic;
    /// <summary>Shows the mission briefing of a map.</summary>
    procedure MissionBriefing(AMap: Integer);
    /// <summary>Shows the end game sequence of an episode.</summary>
    procedure EndGame(AEpisode: Integer);
    /// <summary>Loads the textures.</summary>
    procedure LoadTextures;
    /// <summary>Starts the wait screen.</summary>
    procedure StartWait;
    /// <summary>Updates the wait screen.</summary>
    procedure UpdateWait;
    /// <summary>Ends the wait screen.</summary>
    procedure EndWait;
    /// <summary>Resets the spawn counts.</summary>
    procedure ResetSpawnCounts;
    /// <summary>Tells whether the low resolution mode is on.</summary>
    function GetLowResolution: Boolean;
    // IGreedEventHost
    /// <summary>Plays the activation sound of a sprite.</summary>
    procedure ActivationSound(ASprite: Integer);
    /// <summary>Plays an FLI movie.</summary>
    procedure PlayFli(AMovie: Integer);
  end;

implementation

uses
  DelphiDoom.Greed.SongSelector;

{ TGreedGameViewHost }

constructor TGreedGameViewHost.Create(AParts: TGreedGameParts);
begin
  inherited Create;
  if not Assigned(AParts) then
    raise EArgumentNilException.Create('AParts');
  FParts := AParts;
end;

procedure TGreedGameViewHost.RefreshInventory;
begin
  // oldinventory := -2; inventoryleft; inventoryright
  FParts.Inventory.Refresh;
end;

procedure TGreedGameViewHost.RefreshAmmo;
begin
  FParts.View.RefreshAmmo;
end;

procedure TGreedGameViewHost.LoadWeapon(AWeapon: Integer);
begin
  FParts.WeaponView.LoadWeapon(AWeapon);
end;

function TGreedGameViewHost.GetWeaponPictureHeight: Integer;
begin
  Result := FParts.WeaponView.PictureHeight(0);
end;

procedure TGreedGameViewHost.ResetMouse;
begin
  // ResetMouse of d_ints.pas puts the cursor of the system at the centre of the window: what the mouse moved
  // and was not read yet is thrown away
  if Assigned(FParts.Mouse) then
    FParts.Mouse.Reset;
end;

procedure TGreedGameViewHost.EngineWasReset;
begin
  // the session asks for ResetMouse at the end of resetengine, where the original has put the clock of the game
  // and fxtimecount back to 0: fxtimecount is of the renderer (the glow and the flicker of the walls)
  FParts.Renderer.SetEffectsTime(FParts.Session.FxTimeCount);
  FParts.View.ResetMessages;
  ResetMouse;
end;

procedure TGreedGameViewHost.RefreshGoalItem;
begin
  FParts.Session.OldGoalItem := -1;
  FParts.View.RefreshGoalItem;
end;

procedure TGreedGameViewHost.RespawnPlayer;
begin
  FParts.Session.RespawnPlayer;
end;

procedure TGreedGameViewHost.SetTotalEffectTime(ATics: Integer);
begin
  FParts.View.SetTotalEffectTime(ATics);
end;

procedure TGreedGameViewHost.LoadColorMaps(const ALumpName: string);
begin
  FParts.Renderer.LoadColorMaps(ALumpName);
end;

function TGreedGameViewHost.GetAmbientLight: Integer;
begin
  Result := FParts.AmbientLight;
end;

procedure TGreedGameViewHost.FadeOutLevel;
begin
  FParts.View.FadeOutLevel;
end;

procedure TGreedGameViewHost.ResetDisplay;
begin
  FParts.View.ResetDisplay;
end;

procedure TGreedGameViewHost.NewMap(AMap, AActivate: Integer);
begin
  FParts.Session.NewMap(AMap, AActivate);
  // the sky is the one that the script of the new map names
  FParts.Renderer.SetBackdrop(FParts.Events.Backdrop);
end;

procedure TGreedGameViewHost.SetGameEpisode(AEpisode: Integer);
begin
  FParts.GameEpisode := AEpisode;
  FParts.View.SetGameEpisode(AEpisode);
end;

procedure TGreedGameViewHost.RestoreTimerHook;
begin
  // INT_TimerHook(PlayerCommand): the command of the player is always the one that the tic of the game runs
end;

procedure TGreedGameViewHost.SelectSong(AMap: Integer);
var
  LSong: TGreedSong;
begin
  LSong := TGreedSongSelector.Select(AMap, FParts.State.Demo, FParts.State.NetMode);
  FParts.Music.Play(LSong.FileName, LSong.Pattern);
end;

procedure TGreedGameViewHost.StopMusic;
begin
  FParts.Music.Stop;
end;

procedure TGreedGameViewHost.MissionBriefing(AMap: Integer);
begin
  FParts.View.MissionBriefing(AMap);
end;

procedure TGreedGameViewHost.EndGame(AEpisode: Integer);
begin
  FParts.View.EndGame(AEpisode);
end;

procedure TGreedGameViewHost.LoadTextures;
begin
  // the renderer reads the lumps of the walls and of the flats when it first draws them
end;

procedure TGreedGameViewHost.StartWait;
begin
  FParts.View.StartWait;
end;

procedure TGreedGameViewHost.UpdateWait;
begin
  FParts.View.UpdateWait;
end;

procedure TGreedGameViewHost.EndWait;
begin
  FParts.View.EndWait;
end;

procedure TGreedGameViewHost.ResetSpawnCounts;
begin
  FParts.Spawner.ResetCounts;
end;

function TGreedGameViewHost.GetSystemClock: Cardinal;
begin
  Result := FParts.Clock.Clock;
end;

function TGreedGameViewHost.GetLowResolution: Boolean;
begin
  Result := FParts.LowResolution;
end;

procedure TGreedGameViewHost.ActivationSound(ASprite: Integer);
begin
  FParts.SpriteLogic.ActivationSound(ASprite);
end;

procedure TGreedGameViewHost.PlayFli(AMovie: Integer);
begin
  FParts.View.PlayFli(AMovie);
end;

end.
