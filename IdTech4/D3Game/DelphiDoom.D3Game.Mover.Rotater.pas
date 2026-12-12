{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idRotater                                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idRotater).          }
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
unit DelphiDoom.D3Game.Mover.Rotater;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Mover.Periodic;

type
  /// <summary>
  ///   idRotater: turns without end around z (x with <c>x_axis</c>, y with <c>y_axis</c>) at <c>speed</c> degrees a
  ///   second; each <c>activate</c> starts or stops it, <c>start_on</c> starts it at spawn
  /// </summary>
  TD3Rotater = class(TD3MoverPeriodic)
  strict private
    procedure SpawnRotater;
    procedure EventActivate;
  public
    /// <summary>idRotater::Spawn (the spawns of idEntity and idMover_Periodic run first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.MathCore.Float.Extrapolate, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef;

class procedure TD3Rotater.SpawnClass(const AInstance: TD3Class);
begin
  TD3Rotater(AInstance).SpawnRotater;
end;

class procedure TD3Rotater.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Rotater(ATarget).EventActivate;
    end);
end;

procedure TD3Rotater.SpawnRotater;
var
  LZero: TIdVec3;
  LZeroAngles: TIdAngles;
begin
  CreatePeriodicPhysics;
  LZero.Zero;
  LZeroAngles.Zero;
  PhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, Game.GetTime, 0, GetPhysics.GetOrigin, LZero, LZero);
  PhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_LINEAR or ID_EXTRAPOLATION_NOSTOP, Game.GetTime, 0,
    TIdRotationConversions.MatToAngles(GetPhysics.GetAxis), LZeroAngles, LZeroAngles);
  SetPhysics(PhysicsObj);

  if SpawnArgs.GetBool('start_on') then
    ProcessEntityEvent(Game.GetEvents.Activate, Self);
end;

procedure TD3Rotater.EventActivate;
var
  LSpeed: Single;
  LAxisX: Boolean;
  LAxisY: Boolean;
  LDelta: TIdAngles;
  LZeroAngles: TIdAngles;
begin
  LDelta.Zero;
  LZeroAngles.Zero;

  if not SpawnArgs.GetBool('rotate') then
  begin
    SpawnArgs.SetValue('rotate', '1');
    SpawnArgs.GetFloat('speed', '100', LSpeed);
    SpawnArgs.GetBool('x_axis', '0', LAxisX);
    SpawnArgs.GetBool('y_axis', '0', LAxisY);

    // set the axis of rotation
    if LAxisX then
      LDelta.Roll := LSpeed
    else if LAxisY then
      LDelta.Pitch := LSpeed
    else
      LDelta.Yaw := LSpeed;
  end
  else
    SpawnArgs.SetValue('rotate', '0');

  PhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_LINEAR or ID_EXTRAPOLATION_NOSTOP, Game.GetTime, 0,
    TIdRotationConversions.MatToAngles(PhysicsObj.GetAxis), LDelta, LZeroAngles);
end;

end.
