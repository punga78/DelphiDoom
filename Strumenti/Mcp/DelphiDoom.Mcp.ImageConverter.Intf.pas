{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - PNG pictures to and from patches and flats         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ImageConverter.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Resource.Types;

type
  /// <summary>
  ///   Converts PNG files to the picture lumps of the games and back, with a palette of 768 bytes
  ///   (R, G, B). Bad data are EMcpToolException with a message that says what to change
  /// </summary>
  IMcpImageConverter = interface
    ['{6B2E94D0-3A71-4C5F-8D18-E7A40C92B6F3}']
    /// <summary>
    ///   A patch (or sprite) from a PNG: pixels with alpha under MCP_ALPHA_THRESHOLD are left out,
    ///   the others become the color of the palette at the same index (a palette PNG whose colors
    ///   are those of the palette) or the nearest one
    /// </summary>
    function ImportPatch(const APng, APalette: TBytes; const AOffsets: TMcpPatchOffsets): TMcpImportedImage;
    /// <summary>A flat from a square PNG whose side is a power of two from 64 to 4096; the alpha is ignored</summary>
    function ImportFlat(const APng, APalette: TBytes): TMcpImportedImage;
    /// <summary>True when the bytes are a patch: a header and a table of columns inside the lump</summary>
    function IsPatch(const ALump: TBytes): Boolean;
    /// <summary>The PNG (RGBA, alpha 0 where no post covers the pixel) of a patch</summary>
    function ExportPatch(const ALump, APalette: TBytes): TMcpExportedImage;
    /// <summary>The PNG (a palette PNG with the 256 colors, so the indices come back) of a flat</summary>
    function ExportFlat(const ALump, APalette: TBytes): TMcpExportedImage;
    /// <summary>
    ///   The colors of a palette PNG as 768 bytes R, G, B (black after the last color of its PLTE);
    ///   EMcpToolException for a PNG of another type
    /// </summary>
    function ReadPngPalette(const APng: TBytes): TBytes;
  end;

implementation

end.
