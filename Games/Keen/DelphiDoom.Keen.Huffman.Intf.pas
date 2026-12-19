{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Huffman.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The Huffman expansion of the id engine (CAL_HuffExpand), with the dictionary of a file</summary>
  IKeenHuffman = interface
    ['{5A1E7C34-9B02-4D6F-8E13-C47A0B95D2F1}']
    /// <summary>
    ///   Expands ADestLength bytes from ASource, starting at ASourceOffset (the bits of a byte are taken from
    ///   the lowest). EKeenDataException when the data end before that
    /// </summary>
    function Expand(const ASource: TBytes; ASourceOffset, ADestLength: Integer): TBytes;
    /// <summary>
    ///   Like Expand, but data that end early are not an error: the bytes they cannot give stay zero. The C reads
    ///   what is after the data in that case (whatever the buffer had)
    /// </summary>
    function ExpandAvailable(const ASource: TBytes; ASourceOffset, ADestLength: Integer): TBytes;
  end;

implementation

end.
