{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.EgaMemory.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The 4 planes of the video memory of the EGA, 64 KB each; an offset wraps at 64 KB</summary>
  IKeenEgaMemory = interface
    /// <summary>Reads a byte from the given plane at the given offset.</summary>
    ['{2B7E40D9-6C15-4A83-9F0E-D1A538C6B472}']
    function ReadByte(APlane, AOffset: Integer): Byte;
    /// <summary>Writes a byte to the given plane at the given offset.</summary>
    procedure WriteByte(APlane, AOffset: Integer; AValue: Byte);
    /// <summary>The copy of the latches: the byte of the four planes at ASourceOffset goes to ADestOffset (write mode 1)</summary>
    procedure CopyByte(ASourceOffset, ADestOffset: Integer);
    /// <summary>Every pixel of the memory takes the color (VW_ClearVideo)</summary>
    procedure Fill(AColor: Byte);
    /// <summary>A copy of the 64 KB of a plane</summary>
    function PlaneBytes(APlane: Integer): TBytes;
  end;

implementation

end.
