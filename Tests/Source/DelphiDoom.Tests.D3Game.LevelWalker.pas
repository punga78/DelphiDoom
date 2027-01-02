{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a player who walks a level   }
{  of the real data through its triggers                                       }
{                                                                              }
{  The engine of Doom3 -headless on the real data, driven as a player drives   }
{  it: the player is moved only from one trigger to the next (inside its       }
{  brushes, on its floor, where nothing would be telefragged), or in front of  }
{  a door, or behind the character that leads him; he talks to the characters }
{  (focus and attack), shoots, closes the PDA (TAB), clicks the guis and skips }
{  the cinematics (as ESC does). What the scripts of the level do is left to   }
{  them. The new warnings of the engine are kept for each step.                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.LevelWalker;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.Doom3.Engine, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.Player;

type
  /// <summary>
  ///   A player on a level of the real data: starts the map, moves from trigger to trigger, talks, clicks guis, waits
  ///   for what the scripts do; every wait has a frame limit
  /// </summary>
  TD3LevelWalker = class
  strict private
    FBase: string;
    FSave: string;
    FOutput: TStringBuilder;
    FOutputRead: Integer;
    FEngine: TD3Engine;
    FFrames: Integer;
    FCinematicsSkipped: Integer;
    FPlaceReport: string;
    FBlocker: AnsiString;
    FGuide: AnsiString;
    FShootingRange: Single;
    FMovesWithoutWay: TArray<string>;
    function FloorUnder(const AStart: TIdVec3; const ADepth: Single; out AFloor: TIdVec3): Boolean;
    function IsFreeFor(const AFeet: TIdVec3): Boolean;
    function PlaceInside(const AEntity: TD3Entity; const AAngles: TIdAngles): Boolean;
    function TryStandIn(const AName: AnsiString; const AFrames: Integer): Boolean;
    function WaitGone(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
    procedure MeasureWay(const AFrom: TIdVec3; const ATarget: AnsiString);
    function CanStandAt(const AFeet: TIdVec3): Boolean;
    function Sees(const AEntity: TD3Entity): Boolean;
    function NearestMonster: TD3Entity;
    function EnemyOfPlayer: TD3Entity;
    function StandInSightOf(const AEntity: TD3Entity): Boolean;
    function FindGuiPlace(const AEntity: TD3Entity; const AGuiId: Integer; const ATargetX, ATargetY: Single;
      out AFeet: TIdVec3; out AAngles: TIdAngles): Boolean;
    function AimAtGui(const AEntity: TD3Entity; const AGuiId: Integer; const ATargetX, ATargetY: Single;
      const AEye: TIdVec3; var AAngles: TIdAngles): Boolean;
    function SpotBehind(const ATrail: TList<TIdVec3>): TIdVec3;
    /// <summary>
    ///   The player leaves the way of a character that stands: its script (character::checkBlocked) says excuse me
    ///   and waits for the obstacle to move. Back, to the right or to the left, by ATry
    /// </summary>
    procedure StepAside(const ACharacter: TD3Entity; const ATry: Integer);
    class function PlaceOffset(const AStep: Integer): Single; static;
    function FocusOnKey(const AName: AnsiString; const AGuiId: Integer; const ATargetY, ATargetX: Single): Boolean;
  public
    /// <summary>The walker on the data in ABase (the folder with base\pak000.pk4)</summary>
    constructor Create(const ABase: string);
    /// <summary>Frees the engine and the folder of the saves</summary>
    destructor Destroy; override;
    /// <summary>Starts the engine on the map (+map) and runs AFrames frames</summary>
    procedure Start(const AMap: AnsiString; const AFrames: Integer);
    /// <summary>Runs AFrames frames, skipping the cinematics that start</summary>
    procedure RunFrames(const AFrames: Integer);
    /// <summary>Runs frames until ACondition is true (true) or AMaxFrames frames have run (false)</summary>
    function WaitUntil(const ACondition: TFunc<Boolean>; const AMaxFrames: Integer): Boolean;
    /// <summary>
    ///   Runs frames until more cinematics than ASkippedBefore (-1: those skipped so far) have been skipped and none
    ///   runs any more; false after AMaxFrames
    /// </summary>
    function WaitForCinematic(const AMaxFrames: Integer; const ASkippedBefore: Integer = -1): Boolean;
    /// <summary>The game of the map that runs</summary>
    function Game: TD3GameLocal;
    /// <summary>A camera of a cinematic is the view (gameLocal.GetCamera); false with no game</summary>
    function InCinematic: Boolean;
    /// <summary>The local player</summary>
    function Player: TD3Player;
    /// <summary>The entity of the map with that name, nil if there is none</summary>
    function Find(const AName: AnsiString): TD3Entity;
    /// <summary>The middle of the absolute bounds of the entity</summary>
    class function Center(const AEntity: TD3Entity): TIdVec3; static;
    /// <summary>
    ///   Moves the player inside the trigger (feet on the floor under its middle, the yaw of its 'angle' for the
    ///   facing triggers) and runs frames until the trigger is gone (or hidden, for an item) or AMaxFrames frames have
    ///   run; true if it is gone
    /// </summary>
    function TouchTrigger(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
    /// <summary>Moves the player inside the trigger and runs AFrames frames (for the triggers that stay)</summary>
    procedure StandIn(const AName: AnsiString; const AFrames: Integer);
    /// <summary>
    ///   Moves the player in front of the door, on one side and the other, until its trigger opens it; true when the
    ///   door is open within AMaxFrames
    /// </summary>
    function OpenDoor(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
    /// <summary>
    ///   Selects the weapon of the slot (as its key does) and waits until it is raised; true if it is ready within
    ///   AMaxFrames
    /// </summary>
    function RaiseWeapon(const ASlot, AMaxFrames: Integer): Boolean;
    /// <summary>
    ///   Shoots the monster of the map until it dies: aims at the middle of its bounds and presses the attack button
    ///   every other frame (the pistol fires on the press); true if it is dead within AMaxFrames
    /// </summary>
    function Fight(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
    /// <summary>
    ///   Shoots, from where the player stands, every monster he sees, the nearest first, and reloads while he sees
    ///   none; ends when none has been seen for AQuietFrames frames (true), or the player is dead or AMaxFrames
    ///   frames have run (false)
    /// </summary>
    function FightOff(const AQuietFrames, AMaxFrames: Integer): Boolean;
    /// <summary>
    ///   Teleports the player next to every living monster that still has him as its enemy, shoots it and brings him
    ///   back; false if one is left after AMaxFrames frames. A character that leads does not go on while there is
    ///   one (idActor::HasEnemies): in the original a far monster goes dormant and leaves the list, here it does not
    ///   with <c>g_dormancy 0</c>
    /// </summary>
    function Hunt(const AMaxFrames: Integer): Boolean;
    /// <summary>
    ///   Walks over an item of the map: true if the player took it, false if it is not there any more, he does not
    ///   need it (idPlayer::Give: a medkit at full health stays) or a monster stands on it
    /// </summary>
    function PickUp(const AName: AnsiString): Boolean;
    /// <summary>
    ///   Walks over what the dead monsters left near the player (the items with something for the inventory that
    ///   idMoveableItem::DropItems spawned)
    /// </summary>
    procedure PickUpDropped;
    /// <summary>
    ///   There is a way on foot between two entities of the map for the navigation of the character (his AAS, where a
    ///   locked door closes its areas): idAI::TravelDistance is not -1
    /// </summary>
    function CanWalk(const ACharacter, AFrom, ATo: AnsiString): Boolean;
    /// <summary>Closes the PDA if it is open, as TAB does; true when it is closed within AMaxFrames</summary>
    function ClosePda(const AMaxFrames: Integer): Boolean;
    /// <summary>
    ///   Gives the player an item as the console command <c>give</c> does: what he carries from the level before,
    ///   when the map is started with +map
    /// </summary>
    procedure Give(const AItem: AnsiString);
    /// <summary>Turns the view of the player to the point</summary>
    procedure Aim(const APoint: TIdVec3);
    /// <summary>
    ///   Moves the player in front of the character, looks at it until it has the focus, presses the attack button
    ///   (idPlayer::Weapon_NPC); false if no place gives the focus
    /// </summary>
    function Talk(const AName: AnsiString): Boolean;
    /// <summary>
    ///   Moves the player in front of the gui of the entity (AGuiId as the material says it: 1 for <c>gui</c>, 2 for
    ///   <c>gui2</c>), looks at its middle and clicks it (idPlayer::Weapon_GUI); false if no place gives the focus on
    ///   the gui. ATargetY is the height of the button on the gui (0 the top, 1 the bottom), ATargetX its place from
    ///   the left (0) to the right (1)
    /// </summary>
    function ClickGui(const AName: AnsiString; const AGuiId: Integer = 1; const ATargetY: Single = 0.5;
      const ATargetX: Single = 0.5): Boolean;
    /// <summary>
    ///   ClickGui for a small button (a key): the player lands and his view stops before he aims at it
    /// </summary>
    function PressKey(const AName: AnsiString; const AGuiId: Integer; const ATargetY, ATargetX: Single): Boolean;
    /// <summary>
    ///   Aims at the button as PressKey and keeps the attack button down until AUntil is true (true) or AMaxFrames
    ///   frames have run (false): a button that acts while it is held (the arrows of a crane)
    /// </summary>
    function HoldKey(const AName: AnsiString; const AGuiId: Integer; const ATargetY, ATargetX: Single;
      const AUntil: TFunc<Boolean>; const AMaxFrames: Integer): Boolean;
    /// <summary>
    ///   Walks behind a character that leads the player: every few frames the player is put where the character was
    ///   a moment before; he walks to it when it stands and shoots the monsters he sees, until AArrived is true
    ///   (true), or one of the two is dead or AMaxFrames frames have run (false)
    /// </summary>
    function Follow(const AName: AnsiString; const AArrived: TFunc<Boolean>; const AMaxFrames: Integer): Boolean;
    /// <summary>The lines of the engine written since the last call that tell of a problem</summary>
    function NewProblems: TArray<string>;
    /// <summary>Everything the engine wrote</summary>
    function Output: string;
    /// <summary>Writes a line on the console of the tests, with the frame</summary>
    procedure Log(const AText: string);
    /// <summary>
    ///   The character whose navigation (AAS) measures the way on foot of every move of the player; empty: no measure
    /// </summary>
    property Guide: AnsiString read FGuide write FGuide;
    /// <summary>
    ///   The player shoots only the monsters nearer than this (no limit at the start): where a shot into the
    ///   distance would hit something of the level
    /// </summary>
    property ShootingRange: Single read FShootingRange write FShootingRange;
    /// <summary>The moves with no way on foot for the guide, each with its two ends</summary>
    property MovesWithoutWay: TArray<string> read FMovesWithoutWay;
    /// <summary>The engine</summary>
    property Engine: TD3Engine read FEngine;
    /// <summary>Frames run since the start</summary>
    property Frames: Integer read FFrames;
    /// <summary>The cinematics skipped since the start (one per frame that had a camera)</summary>
    property CinematicsSkipped: Integer read FCinematicsSkipped;
  end;

implementation

uses
  System.IOUtils, System.StrUtils, System.Math, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Collision.Types, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.D3Game.Actor,
  DelphiDoom.D3Game.AI, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Item.Moveable, DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.EntityGuiTrace.Intf,
  DelphiDoom.D3Render.GuiTrace.Intf, DelphiDoom.Doom3.Types;

const
  // the eye of the player above its feet (pm_normalviewheight) and the reach of idPlayer::UpdateFocus
  EYE_HEIGHT = 68.0;
  FOCUS_DISTANCE = 80.0;
  TALK_DISTANCE = 56.0;
  TALK_YAWS = 16;
  // where the player stands to shoot a monster that he hunts
  HUNT_DISTANCES: array[0..3] of Single = (160.0, 224.0, 112.0, 80.0);
  HUNT_ROUND_FRAMES = 300;
  FOCUS_FRAMES = 4;
  FLOOR_DEPTH = 512.0;
  // the bounds of player_doommarine (pm_bboxwidth, pm_normalheight), the places tried inside a trigger
  PLAYER_HALF_WIDTH = 16.0;
  PLAYER_HEIGHT = 74.0;
  MAX_TOUCHED = 64;
  PLACE_STEPS = 4;
  PLACE_FRACTION = 0.125;
  // in front of a door, from its face
  DOOR_DISTANCE = 40.0;
  DOOR_OPEN_FRAMES = 90;
  // IMPULSE_19 of Player.h
  IMPULSE_PDA = 19;
  // IMPULSE_13 of Player.h, after some frames with no monster in sight
  IMPULSE_RELOAD = 13;
  RELOAD_FRAMES = 20;
  PICK_UP_FRAMES = 30;
  LOOT_DISTANCE = 1024;
  // the key team of player_doommarine and of the characters (the monsters are of team 1)
  PLAYER_TEAM = 0;
  GIVE_FRAMES = 2;
  // behind a character that leads: a step of frames, how many steps behind, at least how far
  FOLLOW_STEP = 20;
  // with no monster in sight for these frames the player goes on
  FOLLOW_QUIET = 10;
  FOLLOW_BEHIND = 3;
  FOLLOW_DISTANCE = 64.0;
  // a character that moved less than this in a step stands; the forward key held
  STILL_DISTANCE = 1.0;
  // nearer than this the player does not walk to it: he would stand in its way
  APPROACH_DISTANCE = 128.0;
  // farther than this the player has lost the character
  LEFT_BEHIND_DISTANCE = 160.0;
  // steps of Follow that the character stands before a player who is in its way steps aside
  STILL_STEPS = 4;
  WALK_MOVE = 127;
  // the grid of the places looked for in front of a gui
  GRID_STEP = 16;
  GRID_YAWS = 16;
  GRID_PITCH = 20.0;
  GRID_REACH = 160.0;
  // the first place from where the view, moved by small steps, gets this near to the button (within the reach of
  // idPlayer::UpdateFocus, with a margin)
  GUI_DISTANCE = 60.0;
  GUI_TOLERANCE = 0.15;
  SETTLE_FRAMES = 30;
  AIM_STEPS = 16;
  AIM_STEP = 1.0;
  SLostOnTheWay = '%s did not arrive: it is at %s in %s, the player at %s';
  SEnemyOnTheWay = 'the player has the enemy %s, health %d, at %s';
  SNoPlaceInside = '%s: no place inside it for the player (%s)';
  SNoSuchEntity = '%s: no such entity';
  SNoGuiTrace = 'the game does not trace the guis';
  SProblemWords: array [0 .. 6] of string = ('WARNING', 'Error', 'ERROR', 'runaway', 'stopped', 'unsupported',
    'not found');

constructor TD3LevelWalker.Create(const ABase: string);
begin
  inherited Create;
  FBase := ABase;
  FShootingRange := MaxSingle;
  FOutput := TStringBuilder.Create;
end;

destructor TD3LevelWalker.Destroy;
begin
  FreeAndNil(FEngine);
  FreeAndNil(FOutput);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
  inherited Destroy;
end;

procedure TD3LevelWalker.Start(const AMap: AnsiString; const AFrames: Integer);
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
begin
  FSave := TPath.Combine(TPath.GetTempPath, 'dd299walk' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(FSave);
  LOutput := FOutput;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  LEnvironment.BasePath := FBase;
  LEnvironment.SavePath := FSave;
  FEngine := TD3Engine.Create(LEnvironment);
  FEngine.Init(['+set', 'fs_basepath', AnsiString(FBase), '+set', 'fs_savepath', AnsiString(FSave), '+map', AMap]);
  RunFrames(AFrames);
end;

procedure TD3LevelWalker.RunFrames(const AFrames: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to AFrames do
  begin
    // ESC during a cinematic (idSessionLocal: the menu key skips it)
    if InCinematic then
    begin
      FEngine.Game.Game.SkipCinematic;
      Inc(FCinematicsSkipped);
    end;
    FEngine.RunFrame;
    Inc(FFrames);
  end;
end;

function TD3LevelWalker.WaitUntil(const ACondition: TFunc<Boolean>; const AMaxFrames: Integer): Boolean;
var
  LFrame: Integer;
begin
  LFrame := 0;
  Result := ACondition();
  while not Result and (LFrame < AMaxFrames) do
  begin
    RunFrames(1);
    Inc(LFrame);
    Result := ACondition();
  end;
end;

function TD3LevelWalker.WaitForCinematic(const AMaxFrames, ASkippedBefore: Integer): Boolean;
var
  LSkipped: Integer;
begin
  LSkipped := ASkippedBefore;
  if LSkipped < 0 then
    LSkipped := FCinematicsSkipped;
  Result := WaitUntil(
    function: Boolean
    begin
      Result := (FCinematicsSkipped > LSkipped) and not InCinematic;
    end, AMaxFrames);
end;

function TD3LevelWalker.InCinematic: Boolean;
var
  LGame: TD3GameComposition;
  LCamera: TD3Entity;
begin
  LGame := FEngine.Game;
  if not Assigned(LGame) then
    Exit(False);
  LCamera := LGame.Game.GetCamera;
  Result := Assigned(LCamera);
end;

function TD3LevelWalker.Game: TD3GameLocal;
begin
  Result := FEngine.Game.Game;
end;

function TD3LevelWalker.Player: TD3Player;
begin
  Result := Game.GetLocalPlayer as TD3Player;
end;

function TD3LevelWalker.Find(const AName: AnsiString): TD3Entity;
begin
  Result := Game.FindEntity(AName);
end;

class function TD3LevelWalker.Center(const AEntity: TD3Entity): TIdVec3;
begin
  Result := (AEntity.GetPhysics.GetAbsBoundsMin + AEntity.GetPhysics.GetAbsBoundsMax) * 0.5;
end;

function TD3LevelWalker.FloorUnder(const AStart: TIdVec3; const ADepth: Single; out AFloor: TIdVec3): Boolean;
var
  LTrace: TCollisionTrace;
begin
  LTrace := Default(TCollisionTrace);
  Game.GetClip.TracePoint(LTrace, AStart, AStart - TIdVec3.Create(0, 0, ADepth), CONTENTS_SOLID or
    CONTENTS_PLAYERCLIP, Player);
  Result := LTrace.Fraction < 1;
  AFloor := LTrace.EndPos;
end;

function TD3LevelWalker.IsFreeFor(const AFeet: TIdVec3): Boolean;
var
  LEntities: TList<TObject>;
  LEntity: TObject;
begin
  // what idGameLocal::KillBox would telefrag (doors, characters): a player does not stand there
  LEntities := TList<TObject>.Create;
  try
    Game.GetClip.EntitiesTouchingBounds(TGeoBounds.Make(AFeet + TIdVec3.Create(-PLAYER_HALF_WIDTH,
      -PLAYER_HALF_WIDTH, 0), AFeet + TIdVec3.Create(PLAYER_HALF_WIDTH, PLAYER_HALF_WIDTH, PLAYER_HEIGHT)),
      CONTENTS_SOLID or CONTENTS_BODY, LEntities, MAX_TOUCHED);
    Result := True;
    for LEntity in LEntities do
      if (LEntity <> Player) and (LEntity is TD3Entity) and TD3Entity(LEntity).TakeDamage then
      begin
        FBlocker := TD3Entity(LEntity).GetName;
        Exit(False);
      end;
  finally
    LEntities.Free;
  end;
end;

function TD3LevelWalker.PlaceInside(const AEntity: TD3Entity; const AAngles: TIdAngles): Boolean;
var
  LMin, LMax, LTop, LFloor, LFeet: TIdVec3;
  LStepX, LStepY: Integer;
begin
  LMin := AEntity.GetPhysics.GetAbsBoundsMin;
  LMax := AEntity.GetPhysics.GetAbsBoundsMax;
  // from the middle of the trigger down to the floor (its top may be in a ceiling), from its middle outwards: the
  // first floor where nothing that can be telefragged is and the player is really inside the brushes of the trigger
  // (the bounds of a trigger of two footprints have nothing in the middle)
  for LStepX := 0 to PLACE_STEPS * 2 do
    for LStepY := 0 to PLACE_STEPS * 2 do
    begin
      LTop := TIdVec3.Create((LMin.X + LMax.X) * 0.5 + PlaceOffset(LStepX) * (LMax.X - LMin.X),
        (LMin.Y + LMax.Y) * 0.5 + PlaceOffset(LStepY) * (LMax.Y - LMin.Y), (LMin.Z + LMax.Z) * 0.5);
      if not FloorUnder(LTop, FLOOR_DEPTH, LFloor) then
        Continue;
      LFeet := LFloor + TIdVec3.Create(0, 0, 1);
      if (LStepX = 0) and (LStepY = 0) then
      begin
        FBlocker := '';
        FPlaceReport := Format('middle: floor %.0f, free %s %s', [LFloor.Z, BoolToStr(IsFreeFor(LFeet), True),
          string(FBlocker)]);
      end;
      if not IsFreeFor(LFeet) then
        Continue;
      Player.Teleport(LFeet, AAngles, nil);
      if Player.GetPhysics.ClipContents(AEntity.GetPhysics.GetClipModel) <> 0 then
        Exit(True);
    end;
  Result := False;
  FPlaceReport := FPlaceReport + Format(', bounds z %.0f %.0f', [LMin.Z, LMax.Z]);
end;

class function TD3LevelWalker.PlaceOffset(const AStep: Integer): Single;
begin
  // 0, +1, -1, +2, -2 ... in fractions of the size: 0, +0.125, -0.125 ... up to +-0.375
  if AStep = 0 then
    Exit(0);
  Result := ((AStep + 1) div 2) * PLACE_FRACTION;
  if not Odd(AStep) then
    Result := -Result;
end;

procedure TD3LevelWalker.StandIn(const AName: AnsiString; const AFrames: Integer);
begin
  if not TryStandIn(AName, AFrames) then
    raise Exception.CreateFmt(SNoPlaceInside, [string(AName), FPlaceReport]);
end;

function TD3LevelWalker.TryStandIn(const AName: AnsiString; const AFrames: Integer): Boolean;
var
  LTrigger: TD3Entity;
  LAngles: TIdAngles;
  LYaw: Single;
  LFrom: TIdVec3;
begin
  LTrigger := Find(AName);
  if not Assigned(LTrigger) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  LAngles := Player.ViewAngles;
  // a facing trigger wants the view along its angle
  if LTrigger.SpawnArgs.GetFloat('angle', '0', LYaw) then
    LAngles := TIdAngles.Create(0, LYaw, 0);
  LFrom := Player.GetPhysics.GetOrigin;
  Result := PlaceInside(LTrigger, LAngles);
  if not Result then
    Exit;
  MeasureWay(LFrom, AName);
  RunFrames(AFrames);
end;

function TD3LevelWalker.TouchTrigger(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
begin
  StandIn(AName, 1);
  Result := WaitGone(AName, AMaxFrames);
end;

function TD3LevelWalker.WaitGone(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
var
  LName: AnsiString;
begin
  LName := AName;
  Result := WaitUntil(
    function: Boolean
    var
      LTrigger: TD3Entity;
    begin
      // a trigger removes itself, an item picked up hides itself first
      LTrigger := Find(LName);
      Result := not Assigned(LTrigger) or LTrigger.IsHidden;
    end, AMaxFrames);
end;

function TD3LevelWalker.OpenDoor(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
var
  LDoor: TD3Door;
  LCenter, LHalf, LFloor, LFeet, LFrom: TIdVec3;
  LSide: Integer;
  LDirection: TIdVec3;
  LReach: Single;
begin
  if not (Find(AName) is TD3Door) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  LDoor := TD3Door(Find(AName));
  LCenter := Center(LDoor);
  LHalf := (LDoor.GetPhysics.GetAbsBoundsMax - LDoor.GetPhysics.GetAbsBoundsMin) * 0.5;
  Result := LDoor.IsOpen;
  // both sides of the door along its thinnest horizontal axis, then the other axis
  for LSide := 0 to 3 do
  begin
    if Result then
      Break;
    if (LSide < 2) = (LHalf.X < LHalf.Y) then
    begin
      LDirection := TIdVec3.Create(1, 0, 0);
      LReach := LHalf.X;
    end
    else
    begin
      LDirection := TIdVec3.Create(0, 1, 0);
      LReach := LHalf.Y;
    end;
    if Odd(LSide) then
      LDirection := LDirection * -1;
    if not FloorUnder(LCenter + LDirection * (LReach + DOOR_DISTANCE), FLOOR_DEPTH, LFloor) then
      Continue;
    LFeet := LFloor + TIdVec3.Create(0, 0, 1);
    if not IsFreeFor(LFeet) then
      Continue;
    LFrom := Player.GetPhysics.GetOrigin;
    Player.Teleport(LFeet, TIdAngles.Create(0, (LDirection * -1).ToYaw, 0), nil);
    MeasureWay(LFrom, AName);
    Result := WaitUntil(
      function: Boolean
      begin
        Result := LDoor.IsOpen;
      end, AMaxFrames div 4);
  end;
  // the door is moving: it is out of the way when it has opened
  if Result then
    RunFrames(DOOR_OPEN_FRAMES);
end;

function TD3LevelWalker.RaiseWeapon(const ASlot, AMaxFrames: Integer): Boolean;
var
  LPlayer: TD3Player;
begin
  LPlayer := Player;
  if LPlayer.Weapons.IdealWeapon <> ASlot then
    LPlayer.Weapons.SelectWeapon(ASlot, False);
  Result := WaitUntil(
    function: Boolean
    begin
      Result := (LPlayer.Weapons.CurrentWeapon = ASlot) and LPlayer.Weapons.GetWeapon.IsReady;
    end, AMaxFrames);
end;

function TD3LevelWalker.Fight(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
var
  LMonster: TD3Entity;
  LFrame: Integer;
  LHeld: Boolean;
begin
  LMonster := Find(AName);
  if not Assigned(LMonster) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  LHeld := False;
  LFrame := 0;
  while (LFrame < AMaxFrames) and (LMonster.Health > 0) and (Player.Health > 0) do
  begin
    Aim(Center(LMonster));
    LHeld := not LHeld;
    FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, LHeld);
    RunFrames(1);
    Inc(LFrame);
  end;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  Result := LMonster.Health <= 0;
  Log(Format('fight %s: %d frames, monster %d, player %d', [string(AName), LFrame, LMonster.Health,
    Player.Health]));
end;

procedure TD3LevelWalker.MeasureWay(const AFrom: TIdVec3; const ATarget: AnsiString);
var
  LTo: TIdVec3;
begin
  if not (Find(FGuide) is TD3AI) then
    Exit;
  LTo := Player.GetPhysics.GetOrigin;
  if TD3AI(Find(FGuide)).Movement.TravelDistance(AFrom, LTo) >= 0 then
    Exit;
  FMovesWithoutWay := FMovesWithoutWay + [Format('%s: from (%.0f %.0f %.0f) to (%.0f %.0f %.0f)', [string(ATarget),
    AFrom.X, AFrom.Y, AFrom.Z, LTo.X, LTo.Y, LTo.Z])];
  Log('no way on foot to ' + FMovesWithoutWay[High(FMovesWithoutWay)]);
end;

function TD3LevelWalker.CanStandAt(const AFeet: TIdVec3): Boolean;
begin
  // not inside the walls, and nothing that would be telefragged
  Result := (Game.GetClip.Contents(AFeet, Player.GetPhysics.GetClipModel, TIdMat3.Identity, CONTENTS_SOLID or
    CONTENTS_PLAYERCLIP, Player) = 0) and IsFreeFor(AFeet);
end;

function TD3LevelWalker.Sees(const AEntity: TD3Entity): Boolean;
var
  LTrace: TCollisionTrace;
begin
  LTrace := Default(TCollisionTrace);
  Game.GetClip.TracePoint(LTrace, Player.View.FirstPersonViewOrigin, Center(AEntity), CONTENTS_SOLID, Player);
  Result := LTrace.Fraction >= 1;
end;

function TD3LevelWalker.NearestMonster: TD3Entity;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LDistance, LBest: Single;
begin
  Result := nil;
  LBest := FShootingRange;
  for LIndex := 0 to Game.NumEntities - 1 do
  begin
    LEntity := Game.GetEntityByNumber(LIndex);
    if not (LEntity is TD3AI) or LEntity.IsHidden or (LEntity.Health <= 0) or not LEntity.TakeDamage or
      (TD3AI(LEntity).Team = PLAYER_TEAM) then
      Continue;
    LDistance := (Center(LEntity) - Player.View.FirstPersonViewOrigin).Length;
    if (LDistance < LBest) and Sees(LEntity) then
    begin
      LBest := LDistance;
      Result := LEntity;
    end;
  end;
end;

function TD3LevelWalker.FightOff(const AQuietFrames, AMaxFrames: Integer): Boolean;
var
  LMonster: TD3Entity;
  LFrame, LQuiet: Integer;
  LHeld: Boolean;
begin
  LHeld := False;
  LFrame := 0;
  LQuiet := 0;
  while (LFrame < AMaxFrames) and (LQuiet < AQuietFrames) and (Player.Health > 0) do
  begin
    LMonster := NearestMonster;
    LHeld := Assigned(LMonster) and not LHeld;
    if Assigned(LMonster) then
    begin
      LQuiet := 0;
      Aim(Center(LMonster));
    end
    else
      Inc(LQuiet);
    if LQuiet = RELOAD_FRAMES then
      FEngine.Game.TestUsercmds.SendImpulse(IMPULSE_RELOAD);
    FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, LHeld);
    RunFrames(1);
    Inc(LFrame);
    if Assigned(LMonster) and (LMonster.Health <= 0) then
      Log(Format('%s killed, player %d', [string(LMonster.GetName), Player.Health]));
  end;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  Result := (Player.Health > 0) and (LQuiet >= AQuietFrames);
  if Result and (LFrame = LQuiet) then
    Exit;
  Log(Format('fight off: %d frames, player %d, armor %d, weapon %s, clip %d', [LFrame, Player.Health, Player.Armor,
    string(Player.Weapons.CurrentWeaponName), Player.Weapons.GetWeapon.AmmoInClip]));
end;

function TD3LevelWalker.EnemyOfPlayer: TD3Entity;
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  Result := nil;
  for LIndex := 0 to Game.NumEntities - 1 do
  begin
    LEntity := Game.GetEntityByNumber(LIndex);
    if (LEntity is TD3AI) and (not LEntity.IsHidden) and (LEntity.Health > 0) and
      Assigned(TD3AI(LEntity).Enemy) and (TD3AI(LEntity).Enemy.GetEnemy = Player) then
      Exit(LEntity);
  end;
end;

function TD3LevelWalker.StandInSightOf(const AEntity: TD3Entity): Boolean;
var
  LYaw: Integer;
  LDistance: Single;
  LSpot, LFloor, LFeet: TIdVec3;
  LTrace: TCollisionTrace;
begin
  for LDistance in HUNT_DISTANCES do
    for LYaw := 0 to TALK_YAWS - 1 do
    begin
      LSpot := Center(AEntity) + TIdAngles.Create(0, LYaw * 360.0 / TALK_YAWS, 0).ToForward * LDistance;
      if not FloorUnder(LSpot, EYE_HEIGHT * 2, LFloor) then
        Continue;
      LFeet := LFloor + TIdVec3.Create(0, 0, 1);
      if not CanStandAt(LFeet) then
        Continue;
      LTrace := Default(TCollisionTrace);
      Game.GetClip.TracePoint(LTrace, LFeet + TIdVec3.Create(0, 0, EYE_HEIGHT), Center(AEntity), CONTENTS_SOLID,
        Player);
      if LTrace.Fraction < 1 then
        Continue;
      Player.Teleport(LFeet, Player.ViewAngles, nil);
      Exit(True);
    end;
  Result := False;
end;

function TD3LevelWalker.Hunt(const AMaxFrames: Integer): Boolean;
var
  LMonster: TD3Entity;
  LFrom: TIdVec3;
  LStart: Integer;
  LPlaced: Boolean;
begin
  LFrom := Player.GetPhysics.GetOrigin;
  LStart := Frames;
  LMonster := EnemyOfPlayer;
  while Assigned(LMonster) and (Player.Health > 0) and (Frames - LStart < AMaxFrames) do
  begin
    LPlaced := StandInSightOf(LMonster);
    Log(Format('hunt %s, health %d, at %s: %s', [string(LMonster.GetName), LMonster.Health,
      string(LMonster.GetPhysics.GetOrigin.ToString(0)), IfThen(LPlaced, 'in sight', 'no place')]));
    FightOff(RELOAD_FRAMES, HUNT_ROUND_FRAMES);
    LMonster := EnemyOfPlayer;
  end;
  Result := not Assigned(LMonster) and (Player.Health > 0);
  if Frames > LStart then
    Player.Teleport(LFrom + TIdVec3.Create(0, 0, 1), Player.ViewAngles, nil);
end;

function TD3LevelWalker.PickUp(const AName: AnsiString): Boolean;
begin
  Result := Assigned(Find(AName)) and not Find(AName).IsHidden;
  if Result then
    Result := TryStandIn(AName, 1) and WaitGone(AName, PICK_UP_FRAMES);
  Log(Format('pick up %s: %s, player %d, armor %d', [string(AName), BoolToStr(Result, True), Player.Health,
    Player.Armor]));
end;

procedure TD3LevelWalker.PickUpDropped;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LNames: TArray<AnsiString>;
  LName: AnsiString;
begin
  LNames := nil;
  for LIndex := 0 to Game.NumEntities - 1 do
  begin
    LEntity := Game.GetEntityByNumber(LIndex);
    // the gibs are idMoveableItem too, with nothing to give
    if (LEntity is TD3MoveableItem) and not LEntity.IsHidden and
      (LEntity.SpawnArgs.MatchPrefix('inv_ammo') >= 0) and
      ((Center(LEntity) - Player.View.FirstPersonViewOrigin).Length < LOOT_DISTANCE) then
      LNames := LNames + [LEntity.GetName];
  end;
  for LName in LNames do
    PickUp(LName);
end;

function TD3LevelWalker.CanWalk(const ACharacter, AFrom, ATo: AnsiString): Boolean;
var
  LName: AnsiString;
  LFloors: array [0 .. 1] of TIdVec3;
  LIndex: Integer;
  LDistance: Single;
begin
  for LIndex := 0 to High(LFloors) do
  begin
    if LIndex = 0 then
      LName := AFrom
    else
      LName := ATo;
    if not Assigned(Find(LName)) then
      raise Exception.CreateFmt(SNoSuchEntity, [string(LName)]);
    if not FloorUnder(Center(Find(LName)), FLOOR_DEPTH, LFloors[LIndex]) then
      Exit(False);
  end;
  if not (Find(ACharacter) is TD3AI) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(ACharacter)]);
  LDistance := TD3AI(Find(ACharacter)).Movement.TravelDistance(LFloors[0], LFloors[1]);
  Result := LDistance >= 0;
  Log(Format('way from %s to %s: %.0f', [string(AFrom), string(ATo), LDistance]));
end;

function TD3LevelWalker.ClosePda(const AMaxFrames: Integer): Boolean;
begin
  // TAB: IMPULSE_19 toggles the PDA (the first PDA picked up opens it, idPlayer::GivePDA)
  if Player.Pda.IsOpen then
    FEngine.Game.TestUsercmds.SendImpulse(IMPULSE_PDA);
  Result := WaitUntil(
    function: Boolean
    begin
      Result := not Player.Pda.IsOpen;
    end, AMaxFrames);
end;

procedure TD3LevelWalker.Give(const AItem: AnsiString);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString('give ' + AItem, False);
    TD3GiveCommand.Execute(FEngine.Game.Game, FEngine.Game.Game, FEngine.Game.Machine.Events, LArgs);
  finally
    LArgs.Free;
  end;
  // the item touches its owner with an event posted at 0 ms
  RunFrames(GIVE_FRAMES);
end;

procedure TD3LevelWalker.Aim(const APoint: TIdVec3);
var
  LForward: TIdVec3;
begin
  LForward := APoint - Player.View.FirstPersonViewOrigin;
  if LForward.Length < 1 then
    Exit;
  LForward.Normalize;
  // idVec3::ToAngles: the pitch of the angles is the opposite of the elevation of the vector
  Player.ViewAngles := TIdAngles.Create(-LForward.ToPitch, LForward.ToYaw, 0);
end;

function TD3LevelWalker.Talk(const AName: AnsiString): Boolean;
var
  LCharacter: TD3Entity;
  LCenter, LFeet, LFloor, LEye: TIdVec3;
  LYaw, LTry: Integer;
  LStartYaw: Single;
begin
  LCharacter := Find(AName);
  if not Assigned(LCharacter) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  LCenter := Center(LCharacter);
  LStartYaw := LCharacter.GetPhysics.GetAxis.Rows[0].ToYaw;
  Result := False;
  for LYaw := 0 to TALK_YAWS - 1 do
  begin
    // in front of the character first, then all around it
    LEye := LCenter + TIdAngles.Create(0, LStartYaw + LYaw * 360.0 / TALK_YAWS, 0).ToForward * TALK_DISTANCE;
    if not FloorUnder(LEye + TIdVec3.Create(0, 0, 32), FLOOR_DEPTH, LFloor) then
      Continue;
    LFeet := LFloor + TIdVec3.Create(0, 0, 1);
    if not IsFreeFor(LFeet) then
      Continue;
    Player.Teleport(LFeet, Player.ViewAngles, nil);
    for LTry := 1 to FOCUS_FRAMES do
    begin
      Aim(Center(LCharacter));
      RunFrames(1);
      if Player.Focus.Character = LCharacter then
        Break;
    end;
    if Player.Focus.Character = LCharacter then
    begin
      Result := True;
      Break;
    end;
  end;
  if not Result then
    Exit;
  Log(Format('talk to %s from (%.0f %.0f %.0f), talk state %d', [string(AName), LFeet.X, LFeet.Y, LFeet.Z,
    Ord(TD3AI(LCharacter).GetTalkState)]));
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
  RunFrames(1);
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  RunFrames(1);
end;

function TD3LevelWalker.AimAtGui(const AEntity: TD3Entity; const AGuiId: Integer; const ATargetX, ATargetY: Single;
  const AEye: TIdVec3; var AAngles: TIdAngles): Boolean;
var
  LTrace: ID3EntityGuiTrace;
  LPoint: TD3GuiPoint;
  LStep, LMove: Integer;
  LBest, LMiss: Single;
  LAngles, LBestAngles: TIdAngles;
begin
  if not Supports(Game, ID3EntityGuiTrace, LTrace) then
    raise Exception.Create(SNoGuiTrace);
  LBest := MaxSingle;
  LBestAngles := AAngles;
  // a step up, down, left or right while the view gets nearer to the button
  for LStep := 0 to AIM_STEPS do
    for LMove := 0 to 4 do
    begin
      LAngles := LBestAngles;
      case LMove of
        1: LAngles.Pitch := LAngles.Pitch + AIM_STEP;
        2: LAngles.Pitch := LAngles.Pitch - AIM_STEP;
        3: LAngles.Yaw := LAngles.Yaw + AIM_STEP;
        4: LAngles.Yaw := LAngles.Yaw - AIM_STEP;
      end;
      LPoint := LTrace.GuiTrace(AEntity.EntityNumber, AEye, AEye + LAngles.ToForward * GUI_DISTANCE);
      if not LPoint.IsHit or (LPoint.GuiId <> AGuiId) then
        Continue;
      LMiss := Max(Abs(LPoint.X - ATargetX), Abs(LPoint.Y - ATargetY));
      if LMiss < LBest then
      begin
        LBest := LMiss;
        LBestAngles := LAngles;
      end;
      // from the first angles nothing of that gui is seen
      if (LStep = 0) and (LMove = 0) and (LBest = MaxSingle) then
        Exit(False);
    end;
  AAngles := LBestAngles;
  Result := LBest < GUI_TOLERANCE;
end;

function TD3LevelWalker.FindGuiPlace(const AEntity: TD3Entity; const AGuiId: Integer; const ATargetX,
  ATargetY: Single; out AFeet: TIdVec3; out AAngles: TIdAngles): Boolean;
var
  LMin, LMax, LEye, LFloor, LForward: TIdVec3;
  LX, LY, LYaw, LPitch: Integer;
begin
  LMin := AEntity.GetPhysics.GetAbsBoundsMin;
  LMax := AEntity.GetPhysics.GetAbsBoundsMax;
  LX := Trunc(LMin.X - GRID_REACH);
  while LX <= LMax.X + GRID_REACH do
  begin
    LY := Trunc(LMin.Y - GRID_REACH);
    while LY <= LMax.Y + GRID_REACH do
    begin
      if FloorUnder(TIdVec3.Create(LX, LY, (LMin.Z + LMax.Z) * 0.5), FLOOR_DEPTH, LFloor) then
      begin
        AFeet := LFloor + TIdVec3.Create(0, 0, 1);
        LEye := AFeet + TIdVec3.Create(0, 0, EYE_HEIGHT);
        // to the middle of the entity (a panel), then all around (the frame of a door, an elevator)
        LForward := Center(AEntity) - LEye;
        LForward.Normalize;
        AAngles := TIdAngles.Create(-LForward.ToPitch, LForward.ToYaw, 0);
        if AimAtGui(AEntity, AGuiId, ATargetX, ATargetY, LEye, AAngles) and CanStandAt(AFeet) then
          Exit(True);
        for LYaw := 0 to GRID_YAWS - 1 do
          for LPitch := -1 to 1 do
          begin
            AAngles := TIdAngles.Create(LPitch * GRID_PITCH, LYaw * 360.0 / GRID_YAWS, 0);
            if AimAtGui(AEntity, AGuiId, ATargetX, ATargetY, LEye, AAngles) and CanStandAt(AFeet) then
              Exit(True);
          end;
      end;
      Inc(LY, GRID_STEP);
    end;
    Inc(LX, GRID_STEP);
  end;
  Result := False;
end;

function TD3LevelWalker.ClickGui(const AName: AnsiString; const AGuiId: Integer;
  const ATargetY, ATargetX: Single): Boolean;
var
  LEntity: TD3Entity;
  LFeet, LFrom: TIdVec3;
  LAngles: TIdAngles;
begin
  LEntity := Find(AName);
  if not Assigned(LEntity) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  Result := FindGuiPlace(LEntity, AGuiId, ATargetX, ATargetY, LFeet, LAngles);
  if not Result then
    Exit;
  LFrom := Player.GetPhysics.GetOrigin;
  Player.Teleport(LFeet, LAngles, nil);
  MeasureWay(LFrom, AName);
  RunFrames(2);
  Result := Player.Focus.GuiEntity = LEntity;
  Log(Format('gui of %s from (%.0f %.0f %.0f): focus %s, active %s', [string(AName), LFeet.X, LFeet.Y, LFeet.Z,
    BoolToStr(Result, True), BoolToStr(Player.Focus.GuiActive, True)]));
  if not Result then
    Exit;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
  RunFrames(1);
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  RunFrames(1);
end;

function TD3LevelWalker.FocusOnKey(const AName: AnsiString; const AGuiId: Integer;
  const ATargetY, ATargetX: Single): Boolean;
var
  LEntity: TD3Entity;
  LFeet: TIdVec3;
  LAngles: TIdAngles;
begin
  LEntity := Find(AName);
  if not Assigned(LEntity) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  if not FindGuiPlace(LEntity, AGuiId, ATargetX, ATargetY, LFeet, LAngles) then
    Exit(False);
  Player.Teleport(LFeet, LAngles, nil);
  RunFrames(SETTLE_FRAMES);
  LAngles := Player.ViewAngles;
  if not AimAtGui(LEntity, AGuiId, ATargetX, ATargetY, Player.View.FirstPersonViewOrigin, LAngles) then
    Exit(False);
  Player.ViewAngles := LAngles;
  RunFrames(2);
  Result := Player.Focus.GuiEntity = LEntity;
end;

function TD3LevelWalker.PressKey(const AName: AnsiString; const AGuiId: Integer;
  const ATargetY, ATargetX: Single): Boolean;
begin
  Result := FocusOnKey(AName, AGuiId, ATargetY, ATargetX);
  if not Result then
    Exit;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
  RunFrames(1);
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  RunFrames(1);
end;

function TD3LevelWalker.HoldKey(const AName: AnsiString; const AGuiId: Integer; const ATargetY, ATargetX: Single;
  const AUntil: TFunc<Boolean>; const AMaxFrames: Integer): Boolean;
begin
  Result := FocusOnKey(AName, AGuiId, ATargetY, ATargetX);
  if not Result then
    Exit;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
  Result := WaitUntil(AUntil, AMaxFrames);
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  RunFrames(2);
end;

function TD3LevelWalker.SpotBehind(const ATrail: TList<TIdVec3>): TIdVec3;
var
  LIndex: Integer;
  LNow: TIdVec3;
begin
  LIndex := ATrail.Count - 1 - FOLLOW_BEHIND;
  LNow := ATrail.Last;
  // a slow walker is not far enough from there: a player left behind (around a corner) goes on along its trail
  if ((LNow - ATrail[ATrail.Count - 2]).Length > STILL_DISTANCE) and
    ((LNow - Player.GetPhysics.GetOrigin).Length > LEFT_BEHIND_DISTANCE) then
    while (LIndex > 0) and ((LNow - ATrail[LIndex]).Length <= FOLLOW_DISTANCE) do
      Dec(LIndex);
  Result := ATrail[LIndex];
end;

procedure TD3LevelWalker.StepAside(const ACharacter: TD3Entity; const ATry: Integer);
begin
  Aim(Center(ACharacter));
  case ATry mod 3 of
    0: FEngine.Game.TestUsercmds.SetMoves(0, -WALK_MOVE, 0);
    1: FEngine.Game.TestUsercmds.SetMoves(-WALK_MOVE, 0, 0);
  else
    FEngine.Game.TestUsercmds.SetMoves(0, WALK_MOVE, 0);
  end;
end;

function TD3LevelWalker.Follow(const AName: AnsiString; const AArrived: TFunc<Boolean>;
  const AMaxFrames: Integer): Boolean;
var
  LTrail: TList<TIdVec3>;
  LCharacter, LMonster: TD3Entity;
  LFrame, LBefore, LStill: Integer;
  LSpot, LFloor, LFeet, LCharacterFeet: TIdVec3;
begin
  LCharacter := Find(AName);
  if not Assigned(LCharacter) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  LTrail := TList<TIdVec3>.Create;
  try
    LFrame := 0;
    LStill := 0;
    Result := AArrived();
    while not Result and (LFrame < AMaxFrames) do
    begin
      LBefore := Frames;
      LMonster := NearestMonster;
      if Assigned(LMonster) then
        FightOff(FOLLOW_QUIET, AMaxFrames - LFrame)
      else
      begin
        // it stands and waits for a player who comes nearer (state_Wait of the sentry asks for his velocity)
        LFeet := Player.GetPhysics.GetOrigin;
        LCharacterFeet := LCharacter.GetPhysics.GetOrigin;
        if (LTrail.Count > 0) and ((LTrail.Last - LCharacterFeet).Length < STILL_DISTANCE) then
          Inc(LStill)
        else
          LStill := 0;
        if (LStill > 0) and ((LFeet - LCharacterFeet).Length > APPROACH_DISTANCE) then
        begin
          Aim(Center(LCharacter));
          FEngine.Game.TestUsercmds.SetMoves(WALK_MOVE, 0, 0);
        end
        else if (LStill > 0) and (LStill mod STILL_STEPS = 0) then
          StepAside(LCharacter, LStill div STILL_STEPS);
        RunFrames(FOLLOW_STEP);
        FEngine.Game.TestUsercmds.SetMoves(0, 0, 0);
      end;
      Inc(LFrame, Frames - LBefore);
      // the script of a dead character removes it
      if (Find(AName) <> LCharacter) or (LCharacter.Health <= 0) or (Player.Health <= 0) then
      begin
        Log(Format('%s or the player is dead on the way', [string(AName)]));
        Exit(False);
      end;
      LTrail.Add(LCharacter.GetPhysics.GetOrigin);
      // where the character was FOLLOW_BEHIND steps ago, if it is far enough from it not to be in its way
      if LTrail.Count > FOLLOW_BEHIND then
      begin
        LSpot := SpotBehind(LTrail);
        if ((LSpot - LCharacter.GetPhysics.GetOrigin).Length > FOLLOW_DISTANCE) and
          FloorUnder(LSpot + TIdVec3.Create(0, 0, 32), FLOOR_DEPTH, LFloor) and
          IsFreeFor(LFloor + TIdVec3.Create(0, 0, 1)) then
        begin
          Player.Teleport(LFloor + TIdVec3.Create(0, 0, 1), Player.ViewAngles, nil);
          Aim(Center(LCharacter));
        end;
      end;
      Result := AArrived();
    end;
    if not Result then
    begin
      LMonster := EnemyOfPlayer;
      Log(Format(SLostOnTheWay, [string(AName), string(LCharacter.GetPhysics.GetOrigin.ToString(0)),
        string((LCharacter as TD3Actor).ScriptState), string(Player.GetPhysics.GetOrigin.ToString(0))]));
      if Assigned(LMonster) then
        Log(Format(SEnemyOnTheWay, [string(LMonster.GetName), LMonster.Health,
          string(LMonster.GetPhysics.GetOrigin.ToString(0))]));
    end;
  finally
    LTrail.Free;
  end;
end;

function TD3LevelWalker.NewProblems: TArray<string>;
var
  LLines: TStringList;
  LLine, LWord: string;
begin
  Result := nil;
  LLines := TStringList.Create;
  try
    LLines.Text := FOutput.ToString(FOutputRead, FOutput.Length - FOutputRead);
    FOutputRead := FOutput.Length;
    for LLine in LLines do
      for LWord in SProblemWords do
        if ContainsText(LLine, LWord) then
        begin
          Result := Result + [LLine];
          Break;
        end;
  finally
    LLines.Free;
  end;
end;

function TD3LevelWalker.Output: string;
begin
  Result := FOutput.ToString;
end;

procedure TD3LevelWalker.Log(const AText: string);
begin
  System.Writeln(Format('[%6d] %s', [FFrames, AText]));
end;

end.
