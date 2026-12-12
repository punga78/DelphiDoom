{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idRiser                                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idRiser).            }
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
unit DelphiDoom.D3Game.Mover.Riser;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Mover.Periodic;

type
  /// <summary>
  ///   idRiser: at <c>activate</c> it shows itself and rises for <c>time</c> seconds at <c>height</c> units a
  ///   second (the
  ///   original gives <c>height</c> as the speed). With the <c>hide</c> key, a visible one is hidden instead.
  /// </summary>
  TD3Riser = class(TD3MoverPeriodic)
  strict private
    procedure SpawnRiser;
    procedure EventActivate;
  public
    /// <summary>idRiser::Spawn (the spawns of idEntity and idMover_Periodic run first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.MathCore.Float.Extrapolate,
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef;

class procedure TD3Riser.SpawnClass(const AInstance: TD3Class);
begin
  TD3Riser(AInstance).SpawnRiser;
end;

class procedure TD3Riser.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Riser(ATarget).EventActivate;
    end);
end;

procedure TD3Riser.SpawnRiser;
var
  LZero: TIdVec3;
begin
  CreatePeriodicPhysics;
  if not SpawnArgs.GetBool('solid', '1') then
    PhysicsObj.SetContents(0);
  LZero.Zero;
  PhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, GetPhysics.GetOrigin, LZero, LZero);
  SetPhysics(PhysicsObj);
end;

procedure TD3Riser.EventActivate;
var
  LTime: Single;
  LHeight: Single;
  LDuration: Single;
  LDelta: TIdVec3;
  LZero: TIdVec3;
begin
  if not IsHidden and SpawnArgs.GetBool('hide') then
  begin
    Hide;
    Exit;
  end;

  Show;
  SpawnArgs.GetFloat('time', '4', LTime);
  SpawnArgs.GetFloat('height', '32', LHeight);

  LZero.Zero;
  LDelta.Zero;
  LDelta.Z := LHeight;

  LDuration := LTime * 1000;
  PhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_LINEAR, Game.GetTime, Trunc(LDuration), PhysicsObj.GetOrigin,
    LDelta, LZero);
end;

end.
