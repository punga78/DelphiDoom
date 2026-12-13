{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of p_map for the rule tests}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real p_map in DelphiDoom.Tests.Rules only: the scratch variables of the movement check that p_maputl reads (the real unit is the movement code).
unit p_map;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h,
  r_defs;

type
  TMapCheck = class sealed
  public
    class var Thing: Pmobj_t;
    class var X: fixed_t;
    class var Y: fixed_t;
    class var FloorPic: integer;
  end;

  // stile-ok: S05 shim of the real unit, which declares both
  TMapBaseRoutines = class sealed
  public
    /// <summary>The overhead that a jumping player needs: none in the sectors of the tests</summary>
    class function P_SectorJumpOverhead(const ASector: Psector_t; const APlayer: pointer = nil): integer; static;
  end;

implementation

class function TMapBaseRoutines.P_SectorJumpOverhead(const ASector: Psector_t; const APlayer: pointer = nil): integer;
begin
  // the sectors of the tests have no jump overhead
  result := 0;
end;

end.