{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.MapRenderer.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes,
  DelphiDoom.Keen.Graphics.Intf, DelphiDoom.Keen.Map.Intf;

type
  /// <summary>Draws a whole map at once: the background tiles and, over them, the masked tiles of the foreground</summary>
  IKeenMapRenderer = interface
    /// <summary>Renders the map with the given graphics into an image.</summary>
    ['{F3185D6A-0B47-4E92-9C0A-A7E5D21C8B64}']
    function Render(const AMap: IKeenMap; const AGraphics: IKeenGraphics): TKeenChunkyImage;
  end;

implementation

end.
