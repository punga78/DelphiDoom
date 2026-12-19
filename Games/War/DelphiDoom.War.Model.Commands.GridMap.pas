{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the map of the commands over the grid and the fog }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.Commands.GridMap;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Map.PathGrid, DelphiDoom.War.Map.Fog, DelphiDoom.War.Model.Commands.Intf;

type
  /// <summary>
  ///   IWarCommandMap over the TWarPathGrid of a game map and, if given, its TWarFogOfWar (neither is owned). Without a
  ///   fog everything is visible, as the original with the fog of war turned off
  /// </summary>
  TWarGridCommandMap = class(TInterfacedObject, IWarCommandMap)
  strict private
    FGrid: TWarPathGrid;
    FFog: TWarFogOfWar;
  public
    /// <summary>Creates the command map over the path grid and the optional fog of war.</summary>
    constructor Create(const AGrid: TWarPathGrid; const AFog: TWarFogOfWar = nil);
    /// <summary>Returns the identifier of the entity at the tile.</summary>
    function EntityIdAt(ATileX, ATileY: Integer): Word;
    /// <summary>Tells whether the tile is visible.</summary>
    function IsTileVisible(ATileX, ATileY: Integer): Boolean;
    /// <summary>Tells whether the tile is in fog.</summary>
    function IsTileFog(ATileX, ATileY: Integer): Boolean;
    /// <summary>Tells whether the tile is unknown.</summary>
    function IsTileUnknown(ATileX, ATileY: Integer): Boolean;
    /// <summary>Tells whether the whole area is unknown.</summary>
    function IsAreaUnknown(ATileX, ATileY, AWidth, AHeight: Integer): Boolean;
    /// <summary>Tells whether part of the area is visible.</summary>
    function IsAreaPartiallyVisible(ATileX, ATileY, AWidth, AHeight: Integer): Boolean;
  end;

implementation

uses
  DelphiDoom.War.Map.Types;

{ TWarGridCommandMap }

constructor TWarGridCommandMap.Create(const AGrid: TWarPathGrid; const AFog: TWarFogOfWar);
begin
  inherited Create;
  FGrid := AGrid;
  FFog := AFog;
end;

function TWarGridCommandMap.EntityIdAt(ATileX, ATileY: Integer): Word;
begin
  if not TWarPathGrid.IsInside(ATileX, ATileY) then
    Exit(0);
  Result := FGrid.GetTileEntityId(ATileX, ATileY);
end;

function TWarGridCommandMap.IsTileVisible(ATileX, ATileY: Integer): Boolean;
begin
  Result := not Assigned(FFog) or FFog.IsTileVisible(ATileX, ATileY);
end;

function TWarGridCommandMap.IsTileFog(ATileX, ATileY: Integer): Boolean;
begin
  Result := Assigned(FFog) and FFog.IsTileFog(ATileX, ATileY);
end;

function TWarGridCommandMap.IsTileUnknown(ATileX, ATileY: Integer): Boolean;
begin
  Result := Assigned(FFog) and FFog.IsTileUnknown(ATileX, ATileY);
end;

function TWarGridCommandMap.IsAreaUnknown(ATileX, ATileY, AWidth, AHeight: Integer): Boolean;
begin
  Result := Assigned(FFog) and FFog.AreAllTilesInState(ATileX, ATileY, AWidth, AHeight, wtsUnknown);
end;

function TWarGridCommandMap.IsAreaPartiallyVisible(ATileX, ATileY, AWidth, AHeight: Integer): Boolean;
begin
  Result := not Assigned(FFog) or FFog.IsAnyTileInState(ATileX, ATileY, AWidth, AHeight, wtsVisible);
end;

end.
