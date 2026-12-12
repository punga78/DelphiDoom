{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idBobber                                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idBobber).           }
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
unit DelphiDoom.D3Game.Mover.Bobber;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Mover.Periodic;

type
  /// <summary>
  ///   idBobber: swings without end by <c>height</c> units along z (x with <c>x_axis</c>, y with <c>y_axis</c>), with
  ///   a half period of <c>speed</c> / 2 seconds, shifted by <c>phase</c> seconds
  /// </summary>
  TD3Bobber = class(TD3MoverPeriodic)
  strict private
    procedure SpawnBobber;
  public
    /// <summary>idBobber::Spawn (the spawns of idEntity and idMover_Periodic run first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Extrapolate;

class procedure TD3Bobber.SpawnClass(const AInstance: TD3Class);
begin
  TD3Bobber(AInstance).SpawnBobber;
end;

procedure TD3Bobber.SpawnBobber;
var
  LSpeed: Single;
  LHeight: Single;
  LPhase: Single;
  LStart: Single;
  LDuration: Single;
  LAxisX: Boolean;
  LAxisY: Boolean;
  LDelta: TIdVec3;
  LZero: TIdVec3;
begin
  SpawnArgs.GetFloat('speed', '4', LSpeed);
  SpawnArgs.GetFloat('height', '32', LHeight);
  SpawnArgs.GetFloat('phase', '0', LPhase);
  SpawnArgs.GetBool('x_axis', '0', LAxisX);
  SpawnArgs.GetBool('y_axis', '0', LAxisY);

  // set the axis of bobbing
  LZero.Zero;
  LDelta.Zero;
  if LAxisX then
    LDelta.X := LHeight
  else if LAxisY then
    LDelta.Y := LHeight
  else
    LDelta.Z := LHeight;

  CreatePeriodicPhysics;
  LStart := LPhase * 1000;
  LDuration := LSpeed * 500;
  PhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_DECELSINE or ID_EXTRAPOLATION_NOSTOP, Trunc(LStart),
    Trunc(LDuration), GetPhysics.GetOrigin, LDelta * Single(2.0), LZero);
  SetPhysics(PhysicsObj);
end;

end.
