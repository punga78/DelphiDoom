{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the missiles of an animated entity        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.cpp                                 }
{  (idAnimated::Event_LaunchMissiles, idAnimated::Event_LaunchMissilesUpdate). }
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
unit DelphiDoom.D3Game.Animated.Missiles;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.Animated;

type
  /// <summary>
  ///   The script event <c>launchMissiles</c> of <c>idAnimated</c>: an entity of a cinematic (the revenant that comes
  ///   in <c>recycling1</c>) shoots from one of its joints to another
  /// </summary>
  TD3AnimatedMissiles = class sealed
  strict private
    class function JointPosition(const AAnimated: TD3Animated; const AJoint: Integer): TIdVec3; static;
    class procedure Warn(const AAnimated: TD3Animated; const AGame: TD3GameLocal; const AMessage: string;
      const AName: AnsiString); static;
  public
    /// <summary>The two handlers on the type <c>idAnimated</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idAnimated::Event_LaunchMissiles: the first missile goes now, the others one every <c>AFrameDelay</c> frames
    ///   of an animation (24 a second); a second call drops the missiles still to go. An unknown projectile is a
    ///   warning, an unknown launch joint an error of the game.
    ///   Difference: the original reads the bits of the float of the script as a whole number, here it is truncated
    ///   (the only script that calls it gives 0)
    /// </summary>
    class procedure Launch(const AAnimated: TD3Animated; const AGame: TD3GameLocal;
      const AUpdate: TDoomScriptEventDef; const AProjectileName, ASound, ALaunchJoint, ATargetJoint: AnsiString;
      const ANumShots, AFrameDelay: Integer); static;
    /// <summary>
    ///   idAnimated::Event_LaunchMissilesUpdate: one missile from the launch joint towards the target joint, then the
    ///   event of the next one while <c>ANumShots</c> is more than 0.
    ///   Difference: with an unknown target joint the missile goes to the origin of the entity (the original reads a
    ///   position that it never wrote)
    /// </summary>
    class procedure LaunchNext(const AAnimated: TD3Animated; const AGame: TD3GameLocal;
      const AUpdate: TDoomScriptEventDef; const ALaunchJoint, ATargetJoint, ANumShots,
      AFrameDelay: Integer); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.DoomScript.Types, DelphiDoom.Models.Anim.Blend.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.ShotWorld;

const
  SLaunchMissiles = 'launchMissiles';
  SLaunchMissilesUpdate = '<launchMissiles>';
  SProjectileNameKey = 'projectilename';
  SMissileSoundKey = 'missilesound';
  SMissileSound = 'snd_missile';
  SUnknownProjectile = 'idAnimated ''%s'' at (%s): unknown projectile ''%s''';
  SCalledWithUnknown = 'idAnimated ''%s'' at (%s): ''launchMissiles'' called with unknown projectile ''%s''';
  SUnknownLaunchJoint = 'idAnimated ''%s'' at (%s): unknown launch joint ''%s''';
  SUnknownTargetJoint = 'idAnimated ''%s'' at (%s): unknown target joint ''%s''';
  SUnknownJoint = 'Unknown joint ''%s''';
  INVALID_JOINT = -1;
  // SND_CHANNEL_WEAPON
  CHANNEL_WEAPON = 6;

class procedure TD3AnimatedMissiles.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LUpdate: TDoomScriptEventDef;
begin
  LGame := AGame;
  LUpdate := ARegistry.Define(SLaunchMissilesUpdate, 'dddd');
  AType.AddEvent(ARegistry.Define(SLaunchMissiles, 'ssssdf'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      Launch(TD3Animated(ATarget), LGame, LUpdate, AArgs[0].StringValue, AArgs[1].StringValue, AArgs[2].StringValue,
        AArgs[3].StringValue, AArgs[4].IntValue, TDoomScriptConvert.FloatToInt(AArgs[5].FloatValue));
    end);
  AType.AddEvent(LUpdate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      LaunchNext(TD3Animated(ATarget), LGame, AEvent, AArgs[0].IntValue, AArgs[1].IntValue, AArgs[2].IntValue,
        AArgs[3].IntValue);
    end);
end;

class procedure TD3AnimatedMissiles.Warn(const AAnimated: TD3Animated; const AGame: TD3GameLocal;
  const AMessage: string; const AName: AnsiString);
var
  LGame: ID3EntityGame;
begin
  LGame := AGame;
  LGame.Warning(AnsiString(Format(AMessage, [string(AAnimated.GetName),
    string(AAnimated.GetPhysics.GetOrigin.ToString(0)), string(AName)])));
end;

class function TD3AnimatedMissiles.JointPosition(const AAnimated: TD3Animated; const AJoint: Integer): TIdVec3;
var
  LAxis: TIdMat3;
begin
  if not AAnimated.GetJointWorldTransform(AJoint, Result, LAxis) then
    Result := AAnimated.GetPhysics.GetOrigin;
end;

class procedure TD3AnimatedMissiles.Launch(const AAnimated: TD3Animated; const AGame: TD3GameLocal;
  const AUpdate: TDoomScriptEventDef; const AProjectileName, ASound, ALaunchJoint, ATargetJoint: AnsiString;
  const ANumShots, AFrameDelay: Integer);
var
  LLaunch, LTarget: Integer;
begin
  if not Assigned(AGame.FindEntityDefDict(AProjectileName)) then
  begin
    Warn(AAnimated, AGame, SUnknownProjectile, AProjectileName);
    Exit;
  end;

  LLaunch := AAnimated.GetJointHandle(ALaunchJoint);
  if LLaunch = INVALID_JOINT then
  begin
    Warn(AAnimated, AGame, SUnknownLaunchJoint, ALaunchJoint);
    AGame.Error(AnsiString(Format(SUnknownJoint, [string(ALaunchJoint)])));
  end;

  LTarget := AAnimated.GetJointHandle(ATargetJoint);
  if LTarget = INVALID_JOINT then
    Warn(AAnimated, AGame, SUnknownTargetJoint, ATargetJoint);

  AAnimated.SpawnArgs.SetValue(SProjectileNameKey, AProjectileName);
  AAnimated.SpawnArgs.SetValue(SMissileSoundKey, ASound);

  AAnimated.CancelEvent(AUpdate);
  LaunchNext(AAnimated, AGame, AUpdate, LLaunch, LTarget, ANumShots - 1, AFrameDelay);
end;

class procedure TD3AnimatedMissiles.LaunchNext(const AAnimated: TD3Animated; const AGame: TD3GameLocal;
  const AUpdate: TDoomScriptEventDef; const ALaunchJoint, ATargetJoint, ANumShots, AFrameDelay: Integer);
var
  LName: AnsiString;
  LLength: Integer;
  LFrom, LDirection: TIdVec3;
  LWorld: ID3ShotWorld;
  LProjectile: ID3MissileProjectile;
begin
  LName := AAnimated.SpawnArgs.GetString(SProjectileNameKey);
  if not Assigned(AGame.FindEntityDefDict(LName)) then
  begin
    Warn(AAnimated, AGame, SCalledWithUnknown, LName);
    Exit;
  end;

  // the sound of the event (missilesound) is never played, as in the original
  AAnimated.StartSound(SMissileSound, CHANNEL_WEAPON, 0, LLength);

  LFrom := JointPosition(AAnimated, ALaunchJoint);
  LDirection := JointPosition(AAnimated, ATargetJoint) - LFrom;
  LDirection.Normalize;

  LWorld := TD3GameShotWorld.Create(AGame, AGame);
  LProjectile := LWorld.SpawnProjectile(LName);
  LProjectile.CreateAt(AAnimated, LFrom, LDirection);
  LProjectile.Launch(LFrom, LDirection, TIdVec3.Create(0, 0, 0), 0, 1, 1);

  if ANumShots > 0 then
    AAnimated.PostEventMS(AUpdate, AnimFrameToMilliseconds(AFrameDelay), [TDoomScriptConvert.IntArg(ALaunchJoint),
      TDoomScriptConvert.IntArg(ATargetJoint), TDoomScriptConvert.IntArg(ANumShots - 1),
      TDoomScriptConvert.IntArg(AFrameDelay)]);
end;

end.
