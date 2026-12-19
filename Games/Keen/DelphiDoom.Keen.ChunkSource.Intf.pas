{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ChunkSource.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>A file made of chunks: the graphics file or the audio file</summary>
  IKeenChunkSource = interface
    /// <summary>Returns the number of chunks.</summary>
    ['{E4D18A63-7B95-4C20-B3F7-5A0C92E86D14}']
    function GetChunkCount: Integer;
    /// <summary>False for a chunk with no data (a sparse tile)</summary>
    function HasChunk(AIndex: Integer): Boolean;
    /// <summary>The bytes of the chunk as they are in the file; empty for a sparse chunk</summary>
    function ReadCompressed(AIndex: Integer): TBytes;
    /// <summary>The expanded bytes of the chunk; empty for a sparse chunk</summary>
    function Read(AIndex: Integer): TBytes;
    /// <summary>Number of chunks.</summary>
    property ChunkCount: Integer read GetChunkCount;
  end;

implementation

end.
