{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.WorkingMap.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   The map that the game plays: the 3 planes of words (background, foreground, info) that the actors and
  ///   the animation of the tiles change. It starts as a copy of a map of the file
  /// </summary>
  IKeenWorkingMap = interface
    /// <summary>Returns the map number.</summary>
    ['{F1D40B87-95E2-4C3A-A6D8-3E7C0A52B914}']
    function GetNumber: Integer;
    /// <summary>Returns the map name.</summary>
    function GetName: string;
    /// <summary>Returns the map width in tiles.</summary>
    function GetWidth: Integer;
    /// <summary>Returns the map height in tiles.</summary>
    function GetHeight: Integer;
    /// <summary>The words of a plane, row after row; the array is the storage (what a caller writes, the map has)</summary>
    function GetPlane(APlane: Integer): TArray<Word>;
    /// <summary>Map number.</summary>
    property Number: Integer read GetNumber;
    /// <summary>Map name.</summary>
    property Name: string read GetName;
    /// <summary>Map width in tiles.</summary>
    property Width: Integer read GetWidth;
    /// <summary>Map height in tiles.</summary>
    property Height: Integer read GetHeight;
    /// <summary>Tile data of the given plane.</summary>
    property Planes[APlane: Integer]: TArray<Word> read GetPlane;
  end;

implementation

end.
