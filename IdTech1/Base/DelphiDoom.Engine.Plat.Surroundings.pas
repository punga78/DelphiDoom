{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what is around a sector, for the platforms             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Plat.Surroundings;

interface

uses
  DelphiDoom.Thinkers.Platform.Intf;

type
  /// <summary>
  ///   Answers the platforms about a sector of the level (the handle is a Psector_t): the floors
  ///   around it, its heights, its floor picture and its type. It writes in the sector itself
  /// </summary>
  TEnginePlatSurroundings = class(TInterfacedObject, IPlatSurroundings)
  public
    /// <summary>
    ///   Returns the lowest floor height among the sectors next to ASector, via P_FindLowestFloorSurrounding; ASector
    ///   is a Psector_t passed as Pointer.
    /// </summary>
    function LowestFloorSurrounding(ASector: Pointer): Integer;
    /// <summary>
    ///   Returns the highest floor height among the sectors next to ASector, via P_FindHighestFloorSurrounding.
    /// </summary>
    function HighestFloorSurrounding(ASector: Pointer): Integer;
    /// <summary>
    ///   Returns the lowest floor of the neighbouring sectors that is higher than AHeight, via
    ///   P_FindNextHighestFloor, used to choose the upper stop of a lift.
    /// </summary>
    function NextHighestFloor(ASector: Pointer; AHeight: Integer): Integer;
    /// <summary>
    ///   Reads the current floorheight field of the sector ASector.
    /// </summary>
    function GetFloorHeight(ASector: Pointer): Integer;
    /// <summary>
    ///   Reads the current ceilingheight field of the sector ASector.
    /// </summary>
    function GetCeilingHeight(ASector: Pointer): Integer;
    /// <summary>
    ///   Writes APicture, truncated to a SmallInt, into the floorpic field of the sector ASector (a lift changing the
    ///   flat of its sector).
    /// </summary>
    procedure SetFloorPicture(ASector: Pointer; APicture: Integer);
    /// <summary>
    ///   Clears the special field of the sector ASector and, except in Heretic and Hexen that have no such field,
    ///   also its oldspecial field.
    /// </summary>
    procedure ClearSpecial(ASector: Pointer);
  end;

implementation

uses
  r_defs,
  p_spec;

{ TEnginePlatSurroundings }

function TEnginePlatSurroundings.LowestFloorSurrounding(ASector: Pointer): Integer;
begin
  Result := TSpecBaseRoutines.P_FindLowestFloorSurrounding(Psector_t(ASector));
end;

function TEnginePlatSurroundings.HighestFloorSurrounding(ASector: Pointer): Integer;
begin
  Result := TSpecBaseRoutines.P_FindHighestFloorSurrounding(Psector_t(ASector));
end;

function TEnginePlatSurroundings.NextHighestFloor(ASector: Pointer; AHeight: Integer): Integer;
begin
  Result := TSpecBaseRoutines.P_FindNextHighestFloor(Psector_t(ASector), AHeight);
end;

function TEnginePlatSurroundings.GetFloorHeight(ASector: Pointer): Integer;
begin
  Result := Psector_t(ASector).floorheight;
end;

function TEnginePlatSurroundings.GetCeilingHeight(ASector: Pointer): Integer;
begin
  Result := Psector_t(ASector).ceilingheight;
end;

procedure TEnginePlatSurroundings.SetFloorPicture(ASector: Pointer; APicture: Integer);
begin
  Psector_t(ASector).floorpic := SmallInt(APicture);
end;

procedure TEnginePlatSurroundings.ClearSpecial(ASector: Pointer);
begin
  Psector_t(ASector).special := 0;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  // Heretic and Hexen sectors have no old special
  Psector_t(ASector).oldspecial := 0;
{$IFEND}
end;

end.
