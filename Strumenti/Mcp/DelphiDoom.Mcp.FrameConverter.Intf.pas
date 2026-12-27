{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - a frame of the game as a PNG                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.FrameConverter.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.GameRun.Types;

type
  /// <summary>Turns the BMP that the engine writes with -framedump into a PNG</summary>
  IMcpFrameConverter = interface
    ['{91D2B7E8-46A3-4F0C-8B5D-E3C27A60F914}']
    /// <summary>
    ///   The PNG of a BMP of 32 bits per pixel without compression (rows from the top or from the
    ///   bottom); the fourth byte of a pixel is not alpha (the engine leaves it 0): every pixel is
    ///   opaque. EMcpToolException for another kind of file
    /// </summary>
    function BitmapToPng(const ABitmap: TBytes): TMcpFrameImage;
  end;

implementation

end.
