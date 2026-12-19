{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the game does when a plane of a sector moves      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Plane.Host;

interface

uses
  DelphiDoom.Thinkers.Plane.Intf;

type
  /// <summary>
  ///   Answers the moving planes of the library with P_ChangeSector and P_DynamicSlope. It has
  ///   no state: the same object serves every sector
  /// </summary>
  TEnginePlaneHost = class(TInterfacedObject, IPlaneSectorHost)
  public
    /// <summary>
    ///   Called when a moving plane has changed the height of ASector: runs P_ChangeSector on it, with ACrush telling
    ///   whether things that no longer fit are crushed, and returns its result (True when something blocks the move).
    /// </summary>
    function ChangeSector(ASector: Pointer; ACrush: Boolean): Boolean;
    /// <summary>
    ///   Called after a plane of ASector moved: recomputes the dynamic slopes that depend on the sector with
    ///   P_DynamicSlope.
    /// </summary>
    procedure PlaneMoved(ASector: Pointer);
  end;

implementation

uses
  r_defs,
  p_map,
  p_slopes;

{ TEnginePlaneHost }

function TEnginePlaneHost.ChangeSector(ASector: Pointer; ACrush: Boolean): Boolean;
begin
  Result := TMapBaseRoutines.P_ChangeSector(Psector_t(ASector), ACrush);
end;

procedure TEnginePlaneHost.PlaneMoved(ASector: Pointer);
begin
  // JVAL: Slopes
  TSlopeRoutines.P_DynamicSlope(Psector_t(ASector));
end;

end.
