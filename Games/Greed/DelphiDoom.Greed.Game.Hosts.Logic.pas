{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the parts of the game as they call each other    }
{  Port of xGreed (Jim Valavanis): the calls between                            }
{  raven.pas, sprites.pas, spawn.pas, event.pas, utils.pas and modplay.pas      }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Game.Hosts.Logic;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types, DelphiDoom.Greed.Game.Intf, DelphiDoom.Greed.PlayerHealth.Intf,
  DelphiDoom.Greed.SpriteKiller.Intf, DelphiDoom.Greed.Player.Intf,
  DelphiDoom.Greed.PlayerControl.Intf, DelphiDoom.Greed.Level.Intf, DelphiDoom.Greed.SwitchHost.Intf,
  DelphiDoom.Greed.TicParts.Intf, DelphiDoom.Greed.Elevator.Intf,
  DelphiDoom.Greed.Door.Intf, DelphiDoom.Greed.SpriteLogic.Intf, DelphiDoom.Greed.SpriteLogic.Types,
  DelphiDoom.Greed.SpriteDeath,
  DelphiDoom.Greed.PlayerMovement, DelphiDoom.Greed.Game.Parts, DelphiDoom.Greed.Net.Intf,
  DelphiDoom.Greed.NetHost.Intf;

type
  /// <summary>
  ///   What a part of the game asks of the other parts: in the original these are calls between units (the sprites
  ///   call hurt and KillSprite of utils.pas, the elevators RunEvent of event.pas, everything SoundEffect of
  ///   modplay.pas). Each method is one call to the part that does it. The object does not own the parts: it finds
  ///   them in the TGreedGameParts of its game, that outlives it
  /// </summary>
  TGreedGameLogicHost = class(TInterfacedObject, IGreedGameSound, IGreedPlayerHealth, IGreedSpriteKiller,
    IGreedSpriteHost, IGreedDeathHost, IGreedPlayerContext, IGreedPlayerFeedback, IGreedMovementHost,
    IGreedDoorSoundSink, IGreedElevatorHost, IGreedDoorHost, IGreedSwitchHost, IGreedTicParts,
    IGreedPlayerControlHost, IGreedNetHost)
  strict private
    FParts: TGreedGameParts;
    // IGreedNetHost: what a packet of another player asks of raven.pas
    procedure NetTryDoor(ACenterX, ACenterY: TGreedFixed);
    procedure NetCheckItems(ATileX, ATileY: Integer; AUseIt: Boolean; ACharType: Integer);
    procedure NetCheckHere(AUseIt: Boolean; ACenterX, ACenterY: TGreedFixed; AAngle: Integer);
    procedure RefreshGoalItem;
    procedure IGreedNetHost.TryDoor = NetTryDoor;
    procedure IGreedNetHost.CheckItems = NetCheckItems;
    procedure IGreedNetHost.CheckHere = NetCheckHere;
  public
    /// <summary>EArgumentNilException if AParts is nil</summary>
    constructor Create(AParts: TGreedGameParts);
    // IGreedGameSound
    /// <summary>Plays a sound effect at a world position.</summary>
    procedure SoundEffect(ASound, AVariation: Integer; AX, AY: TGreedFixed);
    // IGreedPlayerHealth
    /// <summary>Hurts the player by the given amount.</summary>
    procedure Hurt(AAmount: Integer);
    /// <summary>Heals the player by the given amount.</summary>
    procedure Heal(AAmount: Integer);
    /// <summary>Adds med packs to the player.</summary>
    procedure MedPaks(AAmount: Integer);
    /// <summary>Adds points to the score.</summary>
    procedure AddScore(AAmount: Integer);
    // IGreedSpriteKiller
    /// <summary>Kills a sprite hit by a weapon.</summary>
    procedure KillSprite(ASprite, AWeapon: Integer);
    // IGreedSpriteHost
    /// <summary>Pushes the player along an angle at the given speed.</summary>
    /// <returns>True when the player was moved.</returns>
    function ThrustPlayer(AAngle: Integer; ASpeed: TGreedFixed): Boolean;
    // IGreedDeathHost
    /// <summary>Returns the next pseudo-random number of the game.</summary>
    function RandomNumber: Integer;
    /// <summary>Returns the game clock.</summary>
    function GetClock: Integer;
    /// <summary>Returns the number of the player.</summary>
    function GetPlayerNumber: Integer;
    /// <summary>Returns the first lump of the player characters.</summary>
    function GetFirstCharacterLump: Integer;
    /// <summary>Runs a map event.</summary>
    procedure RunEvent(AEvent: Integer);
    /// <summary>Plays a sound at a world position.</summary>
    procedure PlaySound(ASound, AVariation: Integer; AX, AY: TGreedFixed);
    /// <summary>Spawns a sprite.</summary>
    /// <returns>The index of the new sprite.</returns>
    function SpawnSprite(AKind, AX, AY, AZ, AOwner: Integer): Integer;
    // IGreedPlayerContext
    /// <summary>Tells whether god mode is on.</summary>
    function GetGodMode: Boolean;
    /// <summary>Returns the special effect currently active.</summary>
    function GetSpecialEffect: Integer;
    /// <summary>Tells whether the game is running in network mode.</summary>
    function GetNetMode: Boolean;
    /// <summary>Returns the current time count.</summary>
    function GetTimeCount: Integer;
    /// <summary>Returns the time of the last hurt sound sent over the network.</summary>
    function GetNetHurtSoundTime: Integer;
    /// <summary>Sets the time of the last hurt sound sent over the network.</summary>
    procedure SetNetHurtSoundTime(AValue: Integer);
    // IGreedPlayerFeedback
    /// <summary>Asks the view to show the hurt border.</summary>
    procedure ShowHurtBorder;
    /// <summary>Sends a sound effect over the network when in network mode.</summary>
    procedure PlayNetSound(ASound, AVariation: Integer; AX, AY: TGreedFixed);
    // IGreedMovementHost
    /// <summary>Sends a door opening over the network.</summary>
    procedure NetOpenDoor(AX, AY: TGreedFixed);
    // IGreedDoorSoundSink
    /// <summary>Records that the player bumped into a door, so that its sound is played.</summary>
    procedure DoorBumped(ADoorX, ADoorY: Integer);
    // IGreedDoorHost
    /// <summary>Plays the door sound at a world position.</summary>
    procedure PlayDoorSound(AX, AY: TGreedFixed);
    // IGreedSwitchHost
    /// <summary>Tries to open the door at the given center.</summary>
    /// <returns>True when a door was found and handled.</returns>
    function TryDoor(ACenterX, ACenterY: TGreedFixed): Boolean;
    // IGreedTicParts
    /// <summary>Updates the input; does nothing because the commands are read by the timer.</summary>
    procedure UpdateInput;
    /// <summary>Updates the sound.</summary>
    procedure UpdateSound;
    /// <summary>Runs the processes of the level.</summary>
    procedure RunProcesses;
    /// <summary>Clears the per-tile lights.</summary>
    procedure ClearTileLights;
    /// <summary>Moves the sprites of the level.</summary>
    procedure MoveSprites;
    /// <summary>Checks the elevators of the level.</summary>
    procedure CheckElevators;
    // IGreedPlayerControlHost
    /// <summary>Sets the lights of the renderer.</summary>
    procedure SetLights(ABlackZ: TGreedFixed);
  end;

implementation

uses
  DelphiDoom.Greed.Game.Constants, DelphiDoom.Greed.Game.Tables, DelphiDoom.Greed.PlayerRules;

{ TGreedGameLogicHost }

constructor TGreedGameLogicHost.Create(AParts: TGreedGameParts);
begin
  inherited Create;
  if not Assigned(AParts) then
    raise EArgumentNilException.Create('AParts');
  FParts := AParts;
end;

procedure TGreedGameLogicHost.SoundEffect(ASound, AVariation: Integer; AX, AY: TGreedFixed);
begin
  FParts.Effects.Start(ASound, AVariation, AX, AY);
end;

procedure TGreedGameLogicHost.Hurt(AAmount: Integer);
begin
  FParts.PlayerRules.Hurt(FParts.State.Player, AAmount);
end;

procedure TGreedGameLogicHost.Heal(AAmount: Integer);
begin
  FParts.PlayerRules.Heal(FParts.State.Player, AAmount);
end;

procedure TGreedGameLogicHost.MedPaks(AAmount: Integer);
begin
  FParts.PlayerRules.MedPaks(FParts.State.Player, AAmount);
end;

procedure TGreedGameLogicHost.AddScore(AAmount: Integer);
begin
  TGreedPlayerRules.AddScore(FParts.State.Player, AAmount);
end;

procedure TGreedGameLogicHost.KillSprite(ASprite, AWeapon: Integer);
begin
  FParts.Death.Kill(ASprite);
end;

function TGreedGameLogicHost.ThrustPlayer(AAngle: Integer; ASpeed: TGreedFixed): Boolean;
begin
  Result := FParts.Movement.Thrust(FParts.State.Player, AAngle, ASpeed);
end;

function TGreedGameLogicHost.RandomNumber: Integer;
begin
  Result := FParts.Random.Next;
end;

function TGreedGameLogicHost.GetClock: Integer;
begin
  Result := Integer(FParts.Clock.Clock);
end;

function TGreedGameLogicHost.GetPlayerNumber: Integer;
begin
  Result := FParts.State.PlayerNum;
end;

function TGreedGameLogicHost.GetFirstCharacterLump: Integer;
begin
  Result := FParts.Archive.RequireIndexOf(TGreedGameTables.CharacterNames[0]);
end;

procedure TGreedGameLogicHost.RunEvent(AEvent: Integer);
begin
  FParts.EventsIntf.RunEvent(AEvent, False);
end;

procedure TGreedGameLogicHost.PlaySound(ASound, AVariation: Integer; AX, AY: TGreedFixed);
begin
  SoundEffect(ASound, AVariation, AX, AY);
end;

function TGreedGameLogicHost.SpawnSprite(AKind, AX, AY, AZ, AOwner: Integer): Integer;
begin
  Result := FParts.SpawnerIntf.SpawnSprite(AKind, AX, AY, AZ, 0, 0, 0, False, AOwner);
end;

function TGreedGameLogicHost.GetGodMode: Boolean;
begin
  Result := FParts.State.GodMode;
end;

function TGreedGameLogicHost.GetSpecialEffect: Integer;
begin
  Result := FParts.State.SpecialEffect;
end;

function TGreedGameLogicHost.GetNetMode: Boolean;
begin
  Result := FParts.State.NetMode;
end;

function TGreedGameLogicHost.GetTimeCount: Integer;
begin
  Result := FParts.State.TimeCount;
end;

function TGreedGameLogicHost.GetNetHurtSoundTime: Integer;
begin
  Result := FParts.State.NetHurtSoundTime;
end;

procedure TGreedGameLogicHost.SetNetHurtSoundTime(AValue: Integer);
begin
  FParts.State.NetHurtSoundTime := AValue;
end;

procedure TGreedGameLogicHost.ShowHurtBorder;
begin
  FParts.State.HurtBorder := True;
end;

procedure TGreedGameLogicHost.PlayNetSound(ASound, AVariation: Integer; AX, AY: TGreedFixed);
begin
  if FParts.State.NetMode then
    FParts.State.Net.SoundEffect(ASound, AVariation, AX, AY);
end;

procedure TGreedGameLogicHost.NetOpenDoor(AX, AY: TGreedFixed);
begin
  if FParts.State.NetMode then
    FParts.State.Net.OpenDoor(AX, AY);
end;

procedure TGreedGameLogicHost.NetTryDoor(ACenterX, ACenterY: TGreedFixed);
begin
  FParts.Movement.TryDoor(ACenterX, ACenterY);
end;

procedure TGreedGameLogicHost.NetCheckItems(ATileX, ATileY: Integer; AUseIt: Boolean; ACharType: Integer);
begin
  FParts.Items.CheckItems(ATileX, ATileY, AUseIt, ACharType);
end;

procedure TGreedGameLogicHost.NetCheckHere(AUseIt: Boolean; ACenterX, ACenterY: TGreedFixed; AAngle: Integer);
begin
  FParts.Switches.CheckHere(AUseIt, ACenterX, ACenterY, AAngle);
end;

procedure TGreedGameLogicHost.RefreshGoalItem;
begin
  // oldgoalitem := -1
  FParts.Session.OldGoalItem := -1;
  FParts.View.RefreshGoalItem;
end;

procedure TGreedGameLogicHost.DoorBumped(ADoorX, ADoorY: Integer);
begin
  FParts.State.DoorSound := True;
  FParts.State.DoorX := ADoorX;
  FParts.State.DoorY := ADoorY;
end;

procedure TGreedGameLogicHost.PlayDoorSound(AX, AY: TGreedFixed);
begin
  SoundEffect(GREED_SN_DOOR, 15, AX, AY);
end;

function TGreedGameLogicHost.TryDoor(ACenterX, ACenterY: TGreedFixed): Boolean;
begin
  Result := FParts.Movement.TryDoor(ACenterX, ACenterY);
end;

procedure TGreedGameLogicHost.UpdateInput;
begin
  // UpdateMouse of xGreed is empty: the commands are read by the timer
end;

procedure TGreedGameLogicHost.UpdateSound;
begin
  FParts.Effects.Update;
end;

procedure TGreedGameLogicHost.RunProcesses;
begin
  FParts.Events.Process;
end;

procedure TGreedGameLogicHost.ClearTileLights;
var
  LLights: PGreedTileLights;
begin
  LLights := FParts.SpriteLogic.RealLight;
  if Assigned(LLights) then
    FillChar(LLights^, SizeOf(TGreedTileLights), 0);
end;

procedure TGreedGameLogicHost.MoveSprites;
begin
  FParts.SpriteLogic.MoveSprites;
end;

procedure TGreedGameLogicHost.CheckElevators;
begin
  FParts.ElevatorRules.Check(FParts.State.Player, FParts.State.FallRate);
end;

procedure TGreedGameLogicHost.SetLights(ABlackZ: TGreedFixed);
begin
  FParts.Renderer.SetLights(ABlackZ);
end;

end.
