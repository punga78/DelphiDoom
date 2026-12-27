{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the screenshot of a save                       }
{                                                                              }
{  Written for this repository. Licensed under the GNU General Public          }
{  License, version 2 or later.                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SaveScreenshot.Intf;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The screenshot that idSessionLocal::SaveGame writes for a save that is not an autosave: the game drawn in a
  ///   crop of 320 x 240 of the virtual screen and read back (CropRenderSize, game->Draw, CaptureRenderToFile).
  ///   Without OpenGL there is none (CaptureRenderToFile returns when glConfig.isInitialized is false)
  /// </summary>
  ID3SaveScreenshot = interface
    ['{5D8E1A37-B2C4-4F69-8E03-A71F6C9D24B8}']
    /// <summary>The bytes of the TGA file; false when there is nothing to draw on (no renderer)</summary>
    function Capture(out ATga: TBytes): Boolean;
  end;

implementation

end.
