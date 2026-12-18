{******************************************************************************}
{                                                                              }
{  DelphiDoom: palette library - the colormaps read from the lumps              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Palette.ColormapPreparer;

{$I DelphiDoom.Palette.inc}

interface

uses
  System.SysUtils, DelphiDoom.Palette.Types, DelphiDoom.Palette.Intf;

type
  /// <summary>
  ///   What R_InitData and R_InitCustomColormaps do to the bytes of COLORMAP, of the custom
  ///   colormaps (C_START..C_END) and of FOGMAP once they are read
  /// </summary>
  TColormapPreparer = class(TInterfacedObject, IColormapPreparer)
  public
    /// <summary>
    /// Returns a copy of the colormap in which every 0 byte is replaced by ABlack.
    /// </summary>
    /// <param name="ABlack">Palette index that the engine uses as black.</param>
    function ReplaceZeros(const AColormap: TBytes; ABlack: Byte): TBytes;
    /// <summary>
    /// Returns a copy of the colormap padded with copies of its last full row up to AMinRows rows.
    /// </summary>
    /// <param name="AMinRows">Minimum number of 256-byte rows wanted.</param>
    /// <param name="AMapCount">Receives the number of rows of the result.</param>
    /// <remarks>Raises EPaletteException if the input has no full 256-byte row.</remarks>
    function ExpandRows(const AColormap: TBytes; AMinRows: Integer; out AMapCount: Integer): TBytes;
    /// <summary>
    /// Maps the 256 entries of one colormap row through the palette colors.
    /// </summary>
    /// <param name="AColormap">Colormap made of 256-byte rows.</param>
    /// <param name="ARow">Zero-based row index.</param>
    /// <param name="APaletteColors">At least 256 colors in $00RRGGBB form.</param>
    /// <returns>256 colors in $00RRGGBB form.</returns>
    /// <remarks>Raises EPaletteException if the row does not exist or the palette has fewer than 256 colors.</remarks>
    function RowColors(const AColormap: TBytes; ARow: Integer;
      const APaletteColors: TArray<Cardinal>): TArray<Cardinal>;
    /// <summary>
    /// Prepares the fog map: zero entries, and entries that are black in the light colormap, become
    /// ABlack, then each index is converted to its color.
    /// </summary>
    /// <param name="AFog">Fog map indexes; it cannot be longer than AColormap.</param>
    /// <param name="AColormap">Light colormap, compared entry by entry with the fog map.</param>
    /// <param name="ABlack">Palette index that the engine uses as black.</param>
    /// <param name="APaletteColors">At least 256 colors in $00RRGGBB form.</param>
    /// <returns>The corrected indexes and their colors, one per fog entry.</returns>
    /// <remarks>Raises EPaletteException if the fog is longer than the colormap or the palette is too short.</remarks>
    function PrepareFog(const AFog, AColormap: TBytes; ABlack: Byte;
      const APaletteColors: TArray<Cardinal>): TFogMapData;
  end;

implementation

{ TColormapPreparer }

function TColormapPreparer.ReplaceZeros(const AColormap: TBytes; ABlack: Byte): TBytes;
var
  LIndex: Integer;
begin
  Result := Copy(AColormap);
  for LIndex := 0 to High(Result) do
    if Result[LIndex] = 0 then
      Result[LIndex] := ABlack;
end;

function TColormapPreparer.ExpandRows(const AColormap: TBytes; AMinRows: Integer;
  out AMapCount: Integer): TBytes;
var
  LRow: Integer;
begin
  AMapCount := Length(AColormap) div COLORMAP_ROW_SIZE;
  if AMapCount < 1 then
    raise EPaletteException.CreateFmt(SColormapTooShort, [Length(AColormap), COLORMAP_ROW_SIZE]);
  Result := Copy(AColormap);
  if AMapCount >= AMinRows then
    Exit;
  SetLength(Result, AMinRows * COLORMAP_ROW_SIZE);
  for LRow := AMapCount to AMinRows - 1 do
    Move(Result[(AMapCount - 1) * COLORMAP_ROW_SIZE], Result[LRow * COLORMAP_ROW_SIZE],
      COLORMAP_ROW_SIZE);
  AMapCount := AMinRows;
end;

function TColormapPreparer.RowColors(const AColormap: TBytes; ARow: Integer;
  const APaletteColors: TArray<Cardinal>): TArray<Cardinal>;
var
  LIndex: Integer;
begin
  if (ARow < 0) or (Length(AColormap) < (ARow + 1) * COLORMAP_ROW_SIZE) then
    raise EPaletteException.CreateFmt(SColormapRowInvalid, [ARow]);
  if Length(APaletteColors) < PALETTE_COLOR_COUNT then
    raise EPaletteException.CreateFmt(SPaletteTooShort, [Length(APaletteColors), PALETTE_COLOR_COUNT]);
  SetLength(Result, COLORMAP_ROW_SIZE);
  for LIndex := 0 to COLORMAP_ROW_SIZE - 1 do
    Result[LIndex] := APaletteColors[AColormap[ARow * COLORMAP_ROW_SIZE + LIndex]];
end;

function TColormapPreparer.PrepareFog(const AFog, AColormap: TBytes; ABlack: Byte;
  const APaletteColors: TArray<Cardinal>): TFogMapData;
var
  LIndex: Integer;
begin
  if Length(AFog) > Length(AColormap) then
    raise EPaletteException.CreateFmt(SFogLongerThanColormap, [Length(AFog), Length(AColormap)]);
  if Length(APaletteColors) < PALETTE_COLOR_COUNT then
    raise EPaletteException.CreateFmt(SPaletteTooShort, [Length(APaletteColors), PALETTE_COLOR_COUNT]);
  Result.Indexes := Copy(AFog);
  SetLength(Result.Colors, Length(AFog));
  for LIndex := 0 to High(Result.Indexes) do
  begin
    if Result.Indexes[LIndex] = 0 then
      Result.Indexes[LIndex] := ABlack;
    // where the light colormap is black the fog is black too
    if AColormap[LIndex] = ABlack then
      Result.Indexes[LIndex] := ABlack;
    Result.Colors[LIndex] := APaletteColors[Result.Indexes[LIndex]];
  end;
end;

end.
