{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of p_secnodes for the rule tests}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real p_secnodes in DelphiDoom.Tests.Rules only: the list head and the creation call that p_maputl names (the real unit keeps the sector lists of the things).
unit p_secnodes;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

type
  TSecnodeRoutines = class sealed
  public
    class var
      sector_list: pointer;
  public
    /// <summary>Does nothing: the tests do not keep the sector lists of the things</summary>
    class procedure P_CreateSecNodeList(AThing: Pmobj_t; AX, AY: fixed_t); static;
  end;

implementation

class procedure TSecnodeRoutines.P_CreateSecNodeList(AThing: Pmobj_t; AX, AY: fixed_t);
begin
end;

end.