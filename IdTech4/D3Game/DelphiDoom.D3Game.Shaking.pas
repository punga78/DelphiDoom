{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idShaking                                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idShaking).            }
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
unit DelphiDoom.D3Game.Shaking;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.PhysicsParametric,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idShaking (<c>func_shaking</c>): a parametric body that shakes its angles by <c>shake</c> degrees (a decelerated
  ///   sine of a quarter of <c>period</c> seconds, without end) from a random phase. It shakes from the spawn unless
  ///   <c>start_off</c>; each <c>activate</c> starts or stops it. The clip mask of the original (MASK_SOLID) is not
  ///   kept: the parametric physics of the port has none, and the body is not a pusher.
  /// </summary>
  TD3Shaking = class(TD3Entity)
  strict private
    FActive: Boolean;
    FPhysicsObj: TD3PhysicsParametric;
    procedure SpawnShaking;
    procedure BeginShaking;
    procedure EventActivate;
  public
    /// <summary>idShaking::Spawn: draws one number of the game for the phase unless <c>start_off</c></summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idShaking::Save: whether it shakes and the physics object</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idShaking::Restore into the physics the spawn function made</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idShaking</c> (superclass <c>idEntity</c>) with <c>activate</c>; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>True while it shakes</summary>
    property Active: Boolean read FActive;
    /// <summary>The parametric physics of the spawn</summary>
    property PhysicsObj: TD3PhysicsParametric read FPhysicsObj;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.MathCore.Float.Extrapolate, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Types;

const
  SShakingClass = 'idShaking';
  SPhysicsDiffer = 'idShaking::Restore: the physics object differs from the save';
  // gameLocal.random.RandomInt( 1000 )
  PHASE_RANGE = 1000;

class procedure TD3Shaking.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SShakingClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Shaking.Create(LGame, LGame);
    end, TD3Shaking.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Shaking(ATarget).EventActivate;
    end);
end;

class procedure TD3Shaking.SpawnClass(const AInstance: TD3Class);
begin
  TD3Shaking(AInstance).SpawnShaking;
end;

procedure TD3Shaking.SpawnShaking;
begin
  FPhysicsObj := TD3PhysicsParametric.CreateMoverPhysics(CreatePhysicsHost, GetPhysics,
    GetPhysics.GetAbsBoundsMin - GetPhysics.GetOrigin, GetPhysics.GetAbsBoundsMax - GetPhysics.GetOrigin,
    Game.GetClip, Self);
  FPhysicsObj.SetOrigin(GetPhysics.GetOrigin);
  FPhysicsObj.SetAxis(GetPhysics.GetAxis);
  SetPhysics(FPhysicsObj);

  FActive := False;
  if not SpawnArgs.GetBool('start_off') then
    BeginShaking;
end;

procedure TD3Shaking.BeginShaking;
var
  LPhase: Integer;
  LShake: TIdAngles;
  LPeriod: Integer;
  LZeroAngles: TIdAngles;
begin
  FActive := True;
  LPhase := Game.RandomInt(PHASE_RANGE);
  LShake := SpawnArgs.GetAngles('shake', '0.5 0.5 0.5');
  // int period = GetFloat * 1000 (a float product), then period * 0.25f given to an int: both truncate
  LPeriod := Trunc(Single(SpawnArgs.GetFloat('period', '0.05') * Single(1000)));
  LZeroAngles.Zero;
  FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_DECELSINE or ID_EXTRAPOLATION_NOSTOP, LPhase,
    Trunc(LPeriod * Single(0.25)), TIdRotationConversions.MatToAngles(GetPhysics.GetAxis), LShake, LZeroAngles);
end;

procedure TD3Shaking.EventActivate;
var
  LZeroAngles: TIdAngles;
begin
  if not FActive then
    BeginShaking
  else
  begin
    FActive := False;
    LZeroAngles.Zero;
    FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0,
      TIdRotationConversions.MatToAngles(FPhysicsObj.GetAxis), LZeroAngles, LZeroAngles);
  end;
end;

class procedure TD3Shaking.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LShaking: TD3Shaking;
begin
  LShaking := TD3Shaking(AInstance);
  ASave.WriteBool(LShaking.FActive);
  // savefile->WriteStaticObject( physicsObj )
  LShaking.FPhysicsObj.SaveTo(ASave);
end;

class procedure TD3Shaking.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LShaking: TD3Shaking;
begin
  LShaking := TD3Shaking(AInstance);
  LShaking.FActive := ARestore.ReadBool;
  if not Assigned(LShaking.FPhysicsObj) then
    ARestore.Error(SPhysicsDiffer);
  LShaking.FPhysicsObj.RestoreFrom(ARestore);
end;

end.
