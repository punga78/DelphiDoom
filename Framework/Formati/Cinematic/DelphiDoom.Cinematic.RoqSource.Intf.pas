{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - IRoqSource                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.RoqSource.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  DelphiDoom.Imaging.Types, DelphiDoom.Cinematic.Types;

type
  /// <summary>Where the bytes of a RoQ file come from (a file, a lump, a buffer)</summary>
  IRoqSource = interface
    /// <summary>
    /// Size of the file in bytes, counted from where the source started.
    /// </summary>
    ['{4B7E2C18-95A3-4D60-8F1E-C3A2D70B5E94}']
    function GetSize: Int64;
    /// <summary>
    /// Offset of the next byte to read, from the start of the file.
    /// </summary>
    function GetPosition: Int64;
    /// <summary>Reads up to ACount bytes; the result is how many were read (less at the end)</summary>
    function Read(var ABuffer; ACount: Integer): Integer;
    /// <summary>Moves to a position from the start (used to rewind)</summary>
    procedure Seek(APosition: Int64);
    /// <summary>
    /// Length of the RoQ data in bytes.
    /// </summary>
    property Size: Int64 read GetSize;
    /// <summary>
    /// Current read offset in bytes; Seek(0) rewinds.
    /// </summary>
    property Position: Int64 read GetPosition;
  end;

implementation

end.
