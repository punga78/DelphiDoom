{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts                                         }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Source.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Types;

type
  /// <summary>Where the bytes of the archive are: a file, a stream, a fake in a test</summary>
  IWarSource = interface
    ['{5B0E2C71-8A34-4D69-B1F5-2C9D7E04A318}']
    /// <summary>Bytes of the data</summary>
    function GetSize: Int64;
    /// <summary>Reads ACount bytes at AOffset into ABuffer; EWarException if they are not all there</summary>
    procedure ReadAt(AOffset: Int64; var ABuffer; ACount: Integer);
    /// <summary>Size of the source in bytes.</summary>
    property Size: Int64 read GetSize;
  end;

implementation

end.
