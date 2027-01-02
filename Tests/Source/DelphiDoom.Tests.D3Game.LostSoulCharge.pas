{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a lost soul of the real data }
{  charges the player and hits him (its model, its script, its def). Skipped   }
{  without the data.                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.LostSoulCharge;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AI, DelphiDoom.Tests.D3Game.LevelWalkSteps;

type
  /// <summary>
  ///   <c>monster_flying_lostsoul</c> spawned in front of a player who stands still at the start of a level, where
  ///   nothing else attacks him
  /// </summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameLostSoulCharge = class(TD3LevelWalkSteps)
  strict private
    /// <summary>The point, at the height of the eyes, farthest from the player with a free way to him</summary>
    function FreePlace: TIdVec3;
    function SpawnLostSoul: TD3AI;
    /// <summary>The speed of the AI, and its height over the feet of the player</summary>
    procedure Measure(const ASoul: TD3AI; out ASpeed, AHeight: Single);
  public
    /// <summary>
    ///   It flies over the floor, goes at the speed of the charge (440, three times its own), and the player loses
    ///   the 12 points of melee_lostsoul_charge or those of its bite; no event of its script is without a handler
    /// </summary>
    [Test]
    procedure UnAnimaPersaDovrebbeCaricareEColpireIlGiocatore;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Scanner.IdDict, DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Actor.Eyes,
  DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.DoomScript.Types;

const
  SMap = 'game/alphalabs1';
  SName = 'the_lost_soul';
  SLostSoul = 'monster_flying_lostsoul';
  DIRECTIONS = 32;
  FAR_AWAY = 500.0;
  NEAR_ENOUGH = 100.0;
  // half of its box, and some air
  MARGIN = 40.0;
  CHARGE_FRAMES = 1500;
  CHARGE_SPEED = 300.0;
  // the height of the eyes, the two boxes and its melee_range of 20
  REACH = 120.0;
  MASK_MONSTERSOLID = CONTENTS_SOLID or CONTENTS_MONSTERCLIP or CONTENTS_BODY;

function TTestD3GameLostSoulCharge.FreePlace: TIdVec3;
var
  LIndex: Integer;
  LTrace: TCollisionTrace;
  LEyes, LEnd: TIdVec3;
  LDistance, LBest: Single;
begin
  LBest := 0;
  LEyes := TD3ActorEyes.EyePosition(Walker.Player);
  Result := LEyes;
  for LIndex := 0 to DIRECTIONS - 1 do
  begin
    LEnd := LEyes + TIdVec3.Create(Cos(2 * Pi * LIndex / DIRECTIONS), Sin(2 * Pi * LIndex / DIRECTIONS), 0) * FAR_AWAY;
    Walker.Game.GetClip.TraceBounds(LTrace, LEyes, LEnd, TGeoBounds.Make(TIdVec3.Create(-16, -16, -16),
      TIdVec3.Create(16, 16, 16)), MASK_MONSTERSOLID, Walker.Player);
    LDistance := LTrace.Fraction * FAR_AWAY - MARGIN;
    if LDistance > LBest then
    begin
      LBest := LDistance;
      Result := LEyes + (LEnd - LEyes) * (LDistance / FAR_AWAY);
    end;
  end;
  Assert.IsTrue(LBest > NEAR_ENOUGH, Format('room for the charge: %f', [LBest]));
  Report(Format('%f units from the player', [LBest]));
end;

function TTestD3GameLostSoulCharge.SpawnLostSoul: TD3AI;
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
  LPlace: TIdVec3;
  LActivate: TDoomScriptEventArgs;
begin
  LPlace := FreePlace;
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', SLostSoul);
    LArgs.SetValue('name', SName);
    LArgs.SetValue('origin', AnsiString(Format('%f %f %f', [LPlace.X, LPlace.Y, LPlace.Z],
      TFormatSettings.Invariant)));
    Assert.IsTrue(Walker.Game.SpawnEntityDef(LArgs, LEntity), 'spawned');
  finally
    LArgs.Free;
  end;
  Assert.IsTrue(LEntity is TD3AI, 'an idAI');
  Result := TD3AI(LEntity);
  // as a trigger: awake, with the player as its enemy
  LActivate := Default(TDoomScriptEventArgs);
  LActivate[0] := TD3Entity.EntityArg(Walker.Player);
  Assert.IsTrue(Result.ProcessEvent(Walker.Game.GetEvents.Activate, LActivate), 'activated');
end;

// The interfaces of the physics stay here: the soul may be gone before the end of the test.
procedure TTestD3GameLostSoulCharge.Measure(const ASoul: TD3AI; out ASpeed, AHeight: Single);
begin
  ASpeed := (ASoul.GetPhysics as ID3LinearVelocity).GetLinearVelocity.Length;
  AHeight := ASoul.GetPhysics.GetOrigin.Z - Walker.Player.GetPhysics.GetOrigin.Z;
end;

procedure TTestD3GameLostSoulCharge.UnAnimaPersaDovrebbeCaricareEColpireIlGiocatore;
var
  LSoul: TD3AI;
  LHealth, LFrame: Integer;
  LSpeed, LHeight, LLowest, LFastest: Single;
begin
  if not HasData then
    Exit;
  Walker.Start(SMap, START_FRAMES);
  Assert.IsFalse(Walker.InCinematic, 'the player is free');
  Report('the level');
  LSoul := SpawnLostSoul;
  LHealth := Walker.Player.Health;
  LFastest := 0;
  LLowest := MaxSingle;
  LFrame := 0;
  while (LFrame < CHARGE_FRAMES) and (Walker.Player.Health = LHealth) do
  begin
    Assert.IsTrue((Walker.Find(SName) = LSoul) and (LSoul.Health > 0), 'nobody kills it');
    Measure(LSoul, LSpeed, LHeight);
    LFastest := Max(LFastest, LSpeed);
    LLowest := Min(LLowest, LHeight);
    Walker.RunFrames(1);
    Inc(LFrame);
  end;
  Report(Format('%d frames, speed up to %f, %f over the feet of the player at the lowest, health %d of %d',
    [LFrame, LFastest, LLowest, Walker.Player.Health, LHealth]));
  Assert.AreEqual(Ord(TD3MoveType.Fly), Ord(LSoul.Movement.State.MoveType), 'its script sets MOVETYPE_FLY');
  Assert.IsTrue(LLowest > 0, 'it never falls');
  Assert.IsTrue(LFastest > CHARGE_SPEED, 'the speed of the charge');
  Assert.IsTrue(Walker.Player.Health < LHealth, 'the player is hit');
  Assert.IsTrue((LSoul.GetPhysics.GetOrigin - Walker.Player.GetPhysics.GetOrigin).Length < REACH, 'by the soul');
  AssertNoUnsupportedEventsBut([]);
end;

end.
