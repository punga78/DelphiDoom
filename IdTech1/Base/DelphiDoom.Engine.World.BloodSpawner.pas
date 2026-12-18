{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the red blood of the map objects (P_SpawnBlood)        }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.World.BloodSpawner;

interface

uses
  m_fixed,
  p_mobj_h;

type
  /// <summary>
  ///   P_SpawnBlood, the same in Doom and Heretic (Strife has its own: three differences in the data)
  /// </summary>
  /// <remarks>
  ///   Once per hit on a bleeding thing, not per tic. The numbers of the random generator are
  ///   drawn in the order of the old code, in separate calls where the order matters
  /// </remarks>
  TBloodSpawner = class sealed
  public
    /// <summary>A drop of red blood at the point of a hit; the color comes from the thing that bleeds</summary>
    /// <param name="ADamage">The damage of the hit: a small one gives a smaller drop</param>
    /// <param name="AOriginator">The thing that bleeds; it cannot be nil</param>
    class procedure SpawnRed(AX, AY, AZ: fixed_t; ADamage: integer; const AOriginator: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  m_rnd,
  info_h,
  p_mobj,
  r_translations;

{ TBloodSpawner }

class procedure TBloodSpawner.SpawnRed(AX, AY, AZ: fixed_t; ADamage: integer; const AOriginator: Pmobj_t);
var
  LTh: Pmobj_t;
begin
  AZ := AZ + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 10);
  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_BLOOD));

  if AOriginator.bloodcolor <> 0 then
    TRendererTranslations.R_SetMobjBloodTranslation(LTh, AOriginator.bloodcolor);

  LTh.momz := FRACUNIT * 2;
  LTh.tics := LTh.tics - (TEngineRandomRoutines.P_Random and 3);

  if LTh.tics < 1 then
    LTh.tics := 1;

  if LTh.flags3_ex and MF3_EX_BLOODIGNOREDAMAGE = 0 then
  begin
    if (ADamage <= 12) and (ADamage >= 9) then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_BLOOD2)
    else if ADamage < 9 then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_BLOOD3);
  end;
end;

end.
