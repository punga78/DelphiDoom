{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts of the levels                           }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.LevelLoader.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Level.Types,
  DelphiDoom.War.Level.Intf;

type
  /// <summary>Reads the levels of an archive</summary>
  IWarLevelLoader = interface
    ['{9A4B7C13-2E5D-4086-B3F1-6D8A0E7C4B29}']
    /// <summary>How many level info records the catalog lists</summary>
    function GetLevelCount: Integer;
    /// <summary>The archive index of the APosition-th level info of the catalog, in the order of the table</summary>
    function GetLevelIndex(APosition: Integer): Integer;
    /// <summary>True if the record is a level info of the catalog that the archive has</summary>
    function IsLevel(AIndex: Integer): Boolean;
    /// <summary>
    ///   The level info AIndex with its visual and passable maps; EWarException if the record is not a level or
    ///   one of the records it needs cannot be read
    /// </summary>
    function Load(AIndex: Integer): IWarLevel;
    /// <summary>Only the level info record (no maps)</summary>
    function LoadInfo(AIndex: Integer): TWarLevelInfo;
    /// <summary>Number of levels.</summary>
    property LevelCount: Integer read GetLevelCount;
  end;

implementation

end.
