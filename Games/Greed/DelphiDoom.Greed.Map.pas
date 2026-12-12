{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - a map                                            }
{  Port of xGreed (Jim Valavanis)                                               }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Map;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types, DelphiDoom.Greed.Intf;

type
  /// <summary>
  ///   The 18 planes of a map (northwall, northflags, westwall ... mapslopes), 4096 bytes each, and what comes
  ///   after them in the lump. The planes are copies: the map does not share memory with the archive
  /// </summary>
  TGreedMap = class(TInterfacedObject, IGreedMap)
  strict private
    FPlanes: array[TGreedPlane] of TBytes;
    FTrailer: TBytes;
  public
    /// <summary>Copies the planes and the trailer; EGreedDataException if the bytes are too few</summary>
    /// <param name="ABytes">At least 18 * 4096 bytes</param>
    constructor Create(const ABytes: TBytes);
    /// <inheritdoc />
    function GetPlane(APlane: TGreedPlane): TBytes;
    /// <inheritdoc />
    function GetTile(APlane: TGreedPlane; AX, AY: Integer): Byte;
    /// <inheritdoc />
    function GetTrailer: TBytes;
  end;

implementation

{ TGreedMap }

constructor TGreedMap.Create(const ABytes: TBytes);
var
  LPlane: TGreedPlane;
begin
  inherited Create;
  if Length(ABytes) < GREED_MAP_BYTES then
    raise EGreedDataException.CreateFmt(SGreedMapTooShort, [GREED_MAP_BYTES, Length(ABytes)]);
  for LPlane := Low(TGreedPlane) to High(TGreedPlane) do
  begin
    FPlanes[LPlane] := Copy(ABytes, Ord(LPlane) * GREED_MAP_TILES, GREED_MAP_TILES);
  end;
  FTrailer := Copy(ABytes, GREED_MAP_BYTES, Length(ABytes) - GREED_MAP_BYTES);
end;

function TGreedMap.GetPlane(APlane: TGreedPlane): TBytes;
begin
  Result := Copy(FPlanes[APlane]);
end;

function TGreedMap.GetTile(APlane: TGreedPlane; AX, AY: Integer): Byte;
begin
  if (AX < 0) or (AX >= GREED_MAP_SIZE) or (AY < 0) or (AY >= GREED_MAP_SIZE) then
    raise EGreedDataException.CreateFmt(SGreedTileOutside, [AX, AY]);
  Result := FPlanes[APlane][AY * GREED_MAP_SIZE + AX];
end;

function TGreedMap.GetTrailer: TBytes;
begin
  Result := Copy(FTrailer);
end;

end.
