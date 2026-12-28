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
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles,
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
    function FloorUnder(const AStart: TIdVec3; const ADepth: Single; out AFloor: TIdVec3): Boolean;
    function IsFreeFor(const AFeet: TIdVec3): Boolean;
    function PlaceInside(const AEntity: TD3Entity; const AAngles: TIdAngles): Boolean;
    class function PlaceOffset(const AStep: Integer): Single; static;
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
    ///   the gui
    /// </summary>
    function ClickGui(const AName: AnsiString; const AGuiId: Integer = 1): Boolean;
    /// <summary>
    ///   Walks behind a character that leads the player: every few frames the player is put where the character was
    ///   a moment before, until AArrived is true or AMaxFrames frames have run
    /// </summary>
    function Follow(const AName: AnsiString; const AArrived: TFunc<Boolean>; const AMaxFrames: Integer): Boolean;
    /// <summary>The lines of the engine written since the last call that tell of a problem</summary>
    function NewProblems: TArray<string>;
    /// <summary>Everything the engine wrote</summary>
    function Output: string;
    /// <summary>Writes a line on the console of the tests, with the frame</summary>
    procedure Log(const AText: string);
    /// <summary>The engine</summary>
    property Engine: TD3Engine read FEngine;
    /// <summary>Frames run since the start</summary>
    property Frames: Integer read FFrames;
    /// <summary>The cinematics skipped since the start (one per frame that had a camera)</summary>
    property CinematicsSkipped: Integer read FCinematicsSkipped;
  end;

implementation

uses
  System.IOUtils, System.StrUtils, System.Generics.Collections, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Collision.Types, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.D3Game.AI, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.EntityGuiTrace.Intf,
  DelphiDoom.D3Render.GuiTrace.Intf, DelphiDoom.Doom3.Types;

const
  // the eye of the player above its feet (pm_normalviewheight) and the reach of idPlayer::UpdateFocus
  EYE_HEIGHT = 68.0;
  FOCUS_DISTANCE = 80.0;
  TALK_DISTANCE = 56.0;
  TALK_YAWS = 16;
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
  GIVE_FRAMES = 2;
  // behind a character that leads: a step of frames, how many steps behind, at least how far
  FOLLOW_STEP = 20;
  FOLLOW_BEHIND = 3;
  FOLLOW_DISTANCE = 64.0;
  // the grid of the places looked for in front of a gui
  GRID_STEP = 16;
  GRID_YAWS = 16;
  GRID_PITCH = 20.0;
  GRID_REACH = 160.0;
  SNoPlaceInside = '%s: no place inside it for the player (%s)';
  SNoSuchEntity = '%s: no such entity';
  SNoGuiTrace = 'the game does not trace the guis';
  SProblemWords: array [0 .. 6] of string = ('WARNING', 'Error', 'ERROR', 'runaway', 'stopped', 'unsupported',
    'not found');

constructor TD3LevelWalker.Create(const ABase: string);
begin
  inherited Create;
  FBase := ABase;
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
var
  LTrigger: TD3Entity;
  LAngles: TIdAngles;
  LYaw: Single;
begin
  LTrigger := Find(AName);
  if not Assigned(LTrigger) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  LAngles := Player.ViewAngles;
  // a facing trigger wants the view along its angle
  if LTrigger.SpawnArgs.GetFloat('angle', '0', LYaw) then
    LAngles := TIdAngles.Create(0, LYaw, 0);
  if not PlaceInside(LTrigger, LAngles) then
    raise Exception.CreateFmt(SNoPlaceInside, [string(AName), FPlaceReport]);
  RunFrames(AFrames);
end;

function TD3LevelWalker.TouchTrigger(const AName: AnsiString; const AMaxFrames: Integer): Boolean;
var
  LName: AnsiString;
begin
  StandIn(AName, 1);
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
  LCenter, LHalf, LFloor, LFeet: TIdVec3;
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
    Player.Teleport(LFeet, TIdAngles.Create(0, (LDirection * -1).ToYaw, 0), nil);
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

function TD3LevelWalker.ClickGui(const AName: AnsiString; const AGuiId: Integer): Boolean;
var
  LEntity: TD3Entity;
  LTrace: ID3EntityGuiTrace;
  LMin, LMax, LEye, LForward, LBestEye, LBestForward: TIdVec3;
  LX, LY, LYaw, LPitch: Integer;
  LPoint: TD3GuiPoint;
  LAngles: TIdAngles;
begin
  LEntity := Find(AName);
  if not Assigned(LEntity) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  if not Supports(Game, ID3EntityGuiTrace, LTrace) then
    raise Exception.Create(SNoGuiTrace);
  LMin := LEntity.GetPhysics.GetAbsBoundsMin;
  LMax := LEntity.GetPhysics.GetAbsBoundsMax;
  Result := False;
  LX := Trunc(LMin.X - GRID_REACH);
  while (LX <= LMax.X + GRID_REACH) and not Result do
  begin
    LY := Trunc(LMin.Y - GRID_REACH);
    while (LY <= LMax.Y + GRID_REACH) and not Result do
    begin
      LEye := TIdVec3.Create(LX, LY, LMin.Z + EYE_HEIGHT);
      for LYaw := 0 to GRID_YAWS - 1 do
      begin
        for LPitch := -1 to 1 do
        begin
          LAngles := TIdAngles.Create(LPitch * GRID_PITCH, LYaw * 360.0 / GRID_YAWS, 0);
          LForward := LAngles.ToForward;
          LPoint := LTrace.GuiTrace(LEntity.EntityNumber, LEye, LEye + LForward * (FOCUS_DISTANCE * 0.75));
          // the first gui of the entity (gui, not gui2 or gui3: an elevator has its status on gui2)
          if LPoint.IsHit and (LPoint.GuiId = AGuiId) and (LPoint.X > 0.3) and (LPoint.X < 0.7) and
            (LPoint.Y > 0.3) and (LPoint.Y < 0.7) then
          begin
            Result := True;
            LBestEye := LEye;
            LBestForward := LForward;
            Break;
          end;
        end;
        if Result then
          Break;
      end;
      Inc(LY, GRID_STEP);
    end;
    Inc(LX, GRID_STEP);
  end;
  if not Result then
    Exit;
  LAngles := TIdAngles.Create(-LBestForward.ToPitch, LBestForward.ToYaw, 0);
  Player.Teleport(LBestEye - TIdVec3.Create(0, 0, EYE_HEIGHT), LAngles, nil);
  RunFrames(2);
  Result := Player.Focus.GuiEntity = LEntity;
  Log(Format('gui of %s from (%.0f %.0f %.0f): focus %s, active %s', [string(AName), LBestEye.X, LBestEye.Y,
    LBestEye.Z, BoolToStr(Result, True), BoolToStr(Player.Focus.GuiActive, True)]));
  if not Result then
    Exit;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
  RunFrames(1);
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  RunFrames(1);
end;

function TD3LevelWalker.Follow(const AName: AnsiString; const AArrived: TFunc<Boolean>;
  const AMaxFrames: Integer): Boolean;
var
  LTrail: TList<TIdVec3>;
  LCharacter: TD3Entity;
  LFrame: Integer;
  LSpot, LFloor: TIdVec3;
begin
  LCharacter := Find(AName);
  if not Assigned(LCharacter) then
    raise Exception.CreateFmt(SNoSuchEntity, [string(AName)]);
  LTrail := TList<TIdVec3>.Create;
  try
    LFrame := 0;
    Result := AArrived();
    while not Result and (LFrame < AMaxFrames) do
    begin
      RunFrames(FOLLOW_STEP);
      Inc(LFrame, FOLLOW_STEP);
      LTrail.Add(LCharacter.GetPhysics.GetOrigin);
      // where the character was FOLLOW_BEHIND steps ago, if it is far enough from it not to be in its way
      if LTrail.Count > FOLLOW_BEHIND then
      begin
        LSpot := LTrail[LTrail.Count - 1 - FOLLOW_BEHIND];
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
