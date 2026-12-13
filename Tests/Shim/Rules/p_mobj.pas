{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of p_mobj for the rule tests                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real p_mobj in the rule test projects only: P_SpawnMobj gives a zeroed record
// and remembers what was asked (the real unit is the whole world of the engine).
unit p_mobj;

{$I Doom32.inc}

interface

uses
  doomdata,
  m_fixed,
  p_mobj_h;

type
  TShimMobjSpawn = class sealed
  public
    class var Count: integer;
    class var LastType: integer;
    class var Mobj: mobj_t;
  end;

  /// <summary>Stands for the class of the routines of the real unit (issue #266)</summary>
  // stile-ok: S05 the shim keeps its record of the calls beside the class it stands for
  TMobjBaseRoutines = class sealed
  public
    /// <summary>Gives the zeroed mobj and remembers the request</summary>
    class function P_SpawnMobj(AX, AY, AZ: fixed_t; AType: integer; const AMthing: Pmapthing_t = nil): Pmobj_t; static;
  end;

implementation

class function TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ: fixed_t; AType: integer;
  const AMthing: Pmapthing_t = nil): Pmobj_t;
begin
  FillChar(TShimMobjSpawn.Mobj, SizeOf(TShimMobjSpawn.Mobj), 0);
  TShimMobjSpawn.Mobj.x := AX;
  TShimMobjSpawn.Mobj.y := AY;
  TShimMobjSpawn.Mobj.z := AZ;
  TShimMobjSpawn.LastType := AType;
  inc(TShimMobjSpawn.Count);
  result := @TShimMobjSpawn.Mobj;
end;

end.
