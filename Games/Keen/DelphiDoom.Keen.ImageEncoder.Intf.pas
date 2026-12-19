{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ImageEncoder.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>Turns an image of EGA colors into the bytes of an image file</summary>
  IKeenImageEncoder = interface
    /// <summary>Encodes the image into a file format and returns the bytes.</summary>
    ['{A04C7E93-5D18-4B62-9F3A-C81E0D456B27}']
    function Encode(const AImage: TKeenChunkyImage): TBytes;
  end;

implementation

end.
