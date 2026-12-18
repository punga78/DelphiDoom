{******************************************************************************}
{                                                                              }
{  DelphiDoom: palette library - translation tables between two palettes        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Palette.TranslationBuilder;

{$I DelphiDoom.Palette.inc}

interface

uses
  System.SysUtils, DelphiDoom.Palette.Types, DelphiDoom.Palette.Intf;

type
  /// <summary>V_CreateTranslation, and the identity table</summary>
  TTranslationBuilder = class(TInterfacedObject, ITranslationBuilder)
  strict private
    FMatcher: IColorMatcher;
  public
    /// <summary>
    /// Creates a builder that uses the given color matcher.
    /// </summary>
    constructor Create(const AMatcher: IColorMatcher);
    /// <summary>
    /// Builds a 256-byte table that maps each color of AToPalette to its nearest color in
    /// AFromPalette.
    /// </summary>
    /// <param name="AFromPalette">Palette in which the nearest color is searched.</param>
    /// <param name="AToPalette">Palette that provides the colors to match; at least 768 bytes.</param>
    /// <remarks>Raises EPaletteException if AToPalette is shorter than 768 bytes.</remarks>
    function Build(const AFromPalette, AToPalette: TBytes): TBytes;
    /// <summary>
    /// Returns the 256-byte table in which every index maps to itself.
    /// </summary>
    function Identity: TBytes;
  end;

implementation

{ TTranslationBuilder }

constructor TTranslationBuilder.Create(const AMatcher: IColorMatcher);
begin
  inherited Create;
  FMatcher := AMatcher;
end;

function TTranslationBuilder.Build(const AFromPalette, AToPalette: TBytes): TBytes;
var
  LIndex: Integer;
begin
  if Length(AToPalette) < PALETTE_BYTE_COUNT then
    raise EPaletteException.CreateFmt(SPaletteTooShort, [Length(AToPalette), PALETTE_BYTE_COUNT]);
  SetLength(Result, COLORMAP_ROW_SIZE);
  for LIndex := 0 to PALETTE_COLOR_COUNT - 1 do
    Result[LIndex] := FMatcher.BestColor(AToPalette[LIndex * 3], AToPalette[LIndex * 3 + 1],
      AToPalette[LIndex * 3 + 2], AFromPalette, 0, PALETTE_COLOR_COUNT - 1);
end;

function TTranslationBuilder.Identity: TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, COLORMAP_ROW_SIZE);
  for LIndex := 0 to COLORMAP_ROW_SIZE - 1 do
    Result[LIndex] := Byte(LIndex);
end;

end.
