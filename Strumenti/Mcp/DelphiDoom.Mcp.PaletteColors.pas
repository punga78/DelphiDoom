{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the palette of the image tools                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.PaletteColors;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Imaging.Types;

type
  /// <summary>
  ///   The palette the image tools convert with: the one of a game (the data of
  ///   Framework\Formati\Palette) or the first one of a PLAYPAL lump, always as 768 bytes R, G, B
  /// </summary>
  TMcpPaletteColors = class sealed
  public
    /// <summary>The games whose palette the server has: doom, heretic, hexen, strife</summary>
    class function GameNames: TArray<string>; static;
    /// <summary>The 768 bytes of the palette of a game (any case); EMcpToolException for another name</summary>
    class function FromGame(const AGame: string): TBytes; static;
    /// <summary>The first palette of a PLAYPAL lump; EMcpToolException when it has fewer than 768 bytes</summary>
    class function FromPlaypal(const ALump: TBytes): TBytes; static;
    /// <summary>EMcpToolException when APalette is not 768 bytes</summary>
    class procedure Check(const APalette: TBytes); static;
    /// <summary>The 256 colors as $00BBGGRR (red in the low byte, as Framework\Formati\Imaging wants them)</summary>
    class function ToPixels(const APalette: TBytes): TImagingPixels; static;
  end;

implementation

uses
  DelphiDoom.Palette.GamePalettes,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Resource.Types;

const
  GAME_NAMES: array[0..3] of string = ('doom', 'heretic', 'hexen', 'strife');
  GAME_PALETTES: array[0..3] of TGamePalette = (gpDoom, gpHeretic, gpHexen, gpStrife);

resourcestring
  SUnknownGame = 'The server has no palette for "%s": use doom, heretic, hexen or strife, or give paletteWad';
  SShortPlaypal = 'A PLAYPAL needs at least %d bytes, this one has %d';
  SBadPalette = 'A palette needs %d bytes, not %d';

{ TMcpPaletteColors }

class function TMcpPaletteColors.GameNames: TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(GAME_NAMES));
  for LIndex := 0 to High(GAME_NAMES) do
    Result[LIndex] := GAME_NAMES[LIndex];
end;

class function TMcpPaletteColors.FromGame(const AGame: string): TBytes;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(GAME_NAMES) do
    if SameText(AGame, GAME_NAMES[LIndex]) then
      Exit(TGamePalettes.Colors(GAME_PALETTES[LIndex]));
  raise EMcpToolException.CreateFmt(SUnknownGame, [AGame]);
end;

class function TMcpPaletteColors.FromPlaypal(const ALump: TBytes): TBytes;
begin
  if Length(ALump) < MCP_PALETTE_BYTES then
    raise EMcpToolException.CreateFmt(SShortPlaypal, [MCP_PALETTE_BYTES, Length(ALump)]);
  Result := Copy(ALump, 0, MCP_PALETTE_BYTES);
end;

class procedure TMcpPaletteColors.Check(const APalette: TBytes);
begin
  if Length(APalette) <> MCP_PALETTE_BYTES then
    raise EMcpToolException.CreateFmt(SBadPalette, [MCP_PALETTE_BYTES, Length(APalette)]);
end;

class function TMcpPaletteColors.ToPixels(const APalette: TBytes): TImagingPixels;
var
  LIndex: Integer;
begin
  Check(APalette);
  SetLength(Result, MCP_PALETTE_COLORS);
  for LIndex := 0 to MCP_PALETTE_COLORS - 1 do
    Result[LIndex] := Cardinal(APalette[3 * LIndex]) or (Cardinal(APalette[3 * LIndex + 1]) shl 8) or
      (Cardinal(APalette[3 * LIndex + 2]) shl 16);
end;

end.
