{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ChunkLayout.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>How long a chunk is once expanded, when the file does not say</summary>
  IKeenChunkLayout = interface
    ['{18D6A0C3-92E7-4F5B-B340-6C71E5A9D082}']
    /// <summary>
    ///   The expanded length of the chunk, or -1 if the chunk starts with a 32 bit number that says it
    ///   (the pictures and the sprites; the tiles have a length that is the same for all)
    /// </summary>
    function ImplicitLength(AIndex: Integer): Integer;
    /// <summary>
    ///   True for a chunk whose data may be shorter than what the header and the length say: the shareware files
    ///   have 40 of the 72 8x8 tiles that graphkdr.h declares, and an audio file shorter than its header. The
    ///   chunk is then read up to the end of the data and what is missing is zero (a short read in the C)
    /// </summary>
    function IsLenient(AIndex: Integer): Boolean;
  end;

implementation

end.
