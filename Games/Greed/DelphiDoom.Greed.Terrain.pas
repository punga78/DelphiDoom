{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the height of the floor and of the ceiling       }
{  Port of xGreed (Jim Valavanis): RF_GetFloorZ and                             }
{  RF_GetCeilingZ of r_public.pas                                               }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Terrain;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

{$Q-}
{$R-}

interface

uses
  DelphiDoom.Greed.Types, DelphiDoom.Greed.World.Intf;

type
  /// <summary>
  ///   How high the floor and the ceiling are at a point of the map (fixed point, the tile is 64 units of
  ///   2^16): flat, with a constant slope or triangulated with the heights of the four corners of the tile. The
  ///   water flats (57..59) lower the floor by 20 units. The wraparound of the products is wanted, as in the
  ///   original; a corner outside the map has height 0 (the original read what came after the array)
  /// </summary>
  TGreedTerrain = class
    strict private
      type
        TCorners = record
          H1, H2, H3, H4: TGreedFixed;
          FractionX, FractionY: TGreedFixed;
        end;
  strict private
    const
      TILE_SHIFT = GREED_FRACBITS + 6;
      FIRST_WATER = 57;
      LAST_WATER = 59;
      WATER_DEPTH = 20 * GREED_FRACUNIT;
    class function TileOf(AValue: TGreedFixed): Integer; static; inline;
    class function ShapedFloorZ(AWorld: PGreedWorldView; ASpot: Integer; AX, AY: TGreedFixed): TGreedFixed; static;
    class function ShapedCeilingZ(AWorld: PGreedWorldView; ASpot: Integer; AX, AY: TGreedFixed): TGreedFixed; static;
    class function Height(AWorld: PGreedWorldView; APlane: TGreedPlane; ASpot: Integer): TGreedFixed; static; inline;
    class function CornersOf(AWorld: PGreedWorldView; APlane: TGreedPlane; ASpot: Integer;
      AX, AY: TGreedFixed): TCorners; static;
    class function Triangulated(var ACorners: TCorners; APolyType: Integer): TGreedFixed; static;
  public
    /// <summary>
    ///   On the memory of the world (IGreedWorld.View), for who asks for every tile of every sprite at every
    ///   tic: no call to the interface, and no call at all where the floor (or the ceiling) is flat
    /// </summary>
    class function FloorZ(AWorld: PGreedWorldView; AX, AY: TGreedFixed): TGreedFixed; overload; static; inline;
    /// <summary>Height of the ceiling at a point, on the memory of the world</summary>
    class function CeilingZ(AWorld: PGreedWorldView; AX, AY: TGreedFixed): TGreedFixed; overload; static; inline;
    /// <summary>Height of the floor at a point</summary>
    class function FloorZ(const AWorld: IGreedWorld; AX, AY: TGreedFixed): TGreedFixed; overload; static;
    /// <summary>Height of the ceiling at a point</summary>
    class function CeilingZ(const AWorld: IGreedWorld; AX, AY: TGreedFixed): TGreedFixed; overload; static;
  end;

implementation

uses
  DelphiDoom.Greed.FixedMath, DelphiDoom.MathCore.FixedMath;

const
  TILE_UNIT = 64 * GREED_FRACUNIT;

class function TGreedTerrain.Height(AWorld: PGreedWorldView; APlane: TGreedPlane; ASpot: Integer): TGreedFixed;
begin
  Result := AWorld^.Value(APlane, ASpot) * GREED_FRACUNIT;
end;

class function TGreedTerrain.CornersOf(AWorld: PGreedWorldView; APlane: TGreedPlane; ASpot: Integer;
  AX, AY: TGreedFixed): TCorners;
begin
  Result.H1 := Height(AWorld, APlane, ASpot);
  Result.H2 := Height(AWorld, APlane, ASpot + 1);
  Result.H3 := Height(AWorld, APlane, ASpot + GREED_MAP_SIZE);
  Result.H4 := Height(AWorld, APlane, ASpot + GREED_MAP_SIZE + 1);
  // from 0 to FRACUNIT - 1
  Result.FractionX := (AX and (TILE_UNIT - 1)) div 64;
  Result.FractionY := (AY and (TILE_UNIT - 1)) div 64;
end;

// the plane of the triangle that the point is in, from the three corners that are in it
class function TGreedTerrain.Triangulated(var ACorners: TCorners; APolyType: Integer): TGreedFixed;
var
  LTop, LBottom: TGreedFixed;
begin
  if APolyType = GREED_POLY_UL_TO_LR then
  begin
    if ACorners.FractionX > ACorners.FractionY then
      ACorners.H3 := ACorners.H1 - (ACorners.H2 - ACorners.H1)
    else
      ACorners.H2 := ACorners.H1 + (ACorners.H1 - ACorners.H3);
  end
  else
  begin
    if ACorners.FractionX < GREED_FRACUNIT - ACorners.FractionY then
      ACorners.H4 := ACorners.H2 + (ACorners.H2 - ACorners.H1)
    else
      ACorners.H1 := ACorners.H2 - (ACorners.H4 - ACorners.H2);
  end;
  LTop := ACorners.H1 + TGreedFixedMath.Mul(ACorners.H2 - ACorners.H1, ACorners.FractionX);
  LBottom := ACorners.H3 + TGreedFixedMath.Mul(ACorners.H4 - ACorners.H3, ACorners.FractionX);
  Result := LTop + TGreedFixedMath.Mul(LBottom - LTop, ACorners.FractionY);
end;

{ TGreedTerrain }

class function TGreedTerrain.TileOf(AValue: TGreedFixed): Integer;
begin
  // _SHR of the original: the shift that keeps the sign
  if AValue >= 0 then
    Result := AValue shr TILE_SHIFT
  else
    Result := not ((not AValue) shr TILE_SHIFT);
end;

class function TGreedTerrain.FloorZ(AWorld: PGreedWorldView; AX, AY: TGreedFixed): TGreedFixed;
var
  LSpot: Integer;
  LPicture: Byte;
begin
  LSpot := TileOf(AY) * GREED_MAP_SIZE + TileOf(AX);
  if Cardinal(LSpot) >= GREED_MAP_TILES then
    // outside the map every plane reads 0: a flat floor of height 0 that is not water
    Result := 0
  else if AWorld^.MapFlags^[LSpot] and GREED_FL_FLOOR <> 0 then
    Result := ShapedFloorZ(AWorld, LSpot, AX, AY)
  else
  begin
    Result := AWorld^.Planes[gpFloorHeight]^[LSpot] * GREED_FRACUNIT;
    LPicture := AWorld^.Planes[gpFloorPic]^[LSpot];
    if (LPicture >= FIRST_WATER) and (LPicture <= LAST_WATER) then
      Result := Result - WATER_DEPTH;
  end;
end;

class function TGreedTerrain.CeilingZ(AWorld: PGreedWorldView; AX, AY: TGreedFixed): TGreedFixed;
var
  LSpot: Integer;
begin
  LSpot := TileOf(AY) * GREED_MAP_SIZE + TileOf(AX);
  if Cardinal(LSpot) >= GREED_MAP_TILES then
    Result := 0
  else if AWorld^.MapFlags^[LSpot] and GREED_FL_CEILING <> 0 then
    Result := ShapedCeilingZ(AWorld, LSpot, AX, AY)
  else
    Result := AWorld^.Planes[gpCeilingHeight]^[LSpot] * GREED_FRACUNIT;
end;

class function TGreedTerrain.FloorZ(const AWorld: IGreedWorld; AX, AY: TGreedFixed): TGreedFixed;
begin
  Result := FloorZ(AWorld.View, AX, AY);
end;

class function TGreedTerrain.CeilingZ(const AWorld: IGreedWorld; AX, AY: TGreedFixed): TGreedFixed;
begin
  Result := CeilingZ(AWorld.View, AX, AY);
end;

// the floor of a tile of the map that is not flat: a constant slope or two triangles
class function TGreedTerrain.ShapedFloorZ(AWorld: PGreedWorldView; ASpot: Integer;
  AX, AY: TGreedFixed): TGreedFixed;
var
  LPolyType, LPicture: Integer;
  LWater: TGreedFixed;
  LCorners: TCorners;
begin
  LPolyType := (AWorld^.Flags(ASpot) and GREED_FL_FLOOR) shr GREED_FLS_FLOOR;
  LPicture := AWorld^.Value(gpFloorPic, ASpot);
  if (LPicture >= FIRST_WATER) and (LPicture <= LAST_WATER) then
    LWater := -WATER_DEPTH
  else
    LWater := 0;
  LCorners := CornersOf(AWorld, gpFloorHeight, ASpot, AX, AY);
  if LPolyType = GREED_POLY_SLOPE then
  begin
    if LCorners.H1 = LCorners.H2 then
      Result := LCorners.H1 + TGreedFixedMath.Mul(LCorners.H3 - LCorners.H1, LCorners.FractionY) + LWater
    else
      Result := LCorners.H1 + TGreedFixedMath.Mul(LCorners.H2 - LCorners.H1, LCorners.FractionX) + LWater;
    Exit;
  end;
  Result := Triangulated(LCorners, LPolyType) + LWater;
end;

class function TGreedTerrain.ShapedCeilingZ(AWorld: PGreedWorldView; ASpot: Integer;
  AX, AY: TGreedFixed): TGreedFixed;
var
  LPolyType: Integer;
  LCorners: TCorners;
begin
  LPolyType := (AWorld^.Flags(ASpot) and GREED_FL_CEILING) shr GREED_FLS_CEILING;
  LCorners := CornersOf(AWorld, gpCeilingHeight, ASpot, AX, AY);
  if LPolyType = GREED_POLY_SLOPE then
  begin
    if LCorners.H1 = LCorners.H2 then
      Result := LCorners.H1 + TGreedFixedMath.Mul(LCorners.H3 - LCorners.H1, LCorners.FractionY)
    else
      Result := LCorners.H1 + TGreedFixedMath.Mul(LCorners.H2 - LCorners.H1, LCorners.FractionX);
    Exit;
  end;
  Result := Triangulated(LCorners, LPolyType);
end;

end.
