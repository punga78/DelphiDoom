{******************************************************************************}
{                                                                              }
{  DelphiDoom: idLib core - TIdLibFileData                                     }
{                                                                              }
{  Replaces the singletons idLib::common and idLib::fileSystem of Doom 3       }
{  (idlib\Lib.h): a class that needs them gets them from its constructor.      }
{  Port of idLib (id Software, Doom 3, GPL v3), see README.md of Framework\Matematica\IdLib. }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later; the      }
{  parts derived from Doom 3 are GPL v3 with the additional terms of id.       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.IdLib.IdLibFileData;

{$I DelphiDoom.IdLib.Core.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>A file that idLib read: the bytes, the name the file system resolved and its time</summary>
  TIdLibFileData = record
    Data: TBytes;
    /// <summary>idFile::GetFullPath</summary>
    FullPath: AnsiString;
    /// <summary>idFile::Timestamp</summary>
    Timestamp: Int64;
  end;

implementation

end.
