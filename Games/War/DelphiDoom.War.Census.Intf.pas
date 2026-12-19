{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts of the campaigns                        }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Census.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types;

type
  /// <summary>What the objectives need to know of the game in course (wu_* of the original)</summary>
  IWarCensus = interface
    /// <summary>Returns the race of the given player.</summary>
    ['{B27E4C90-5A18-4D63-8F0A-1E9C6B3D7A45}']
    function GetPlayerRace(APlayer: Integer): TWarRace;
    /// <summary>wu_getNumberOfBuildingsOfType with alreadyBuilt = true</summary>
    function GetBuildingsOfType(APlayer: Integer; AUnitType: Byte): Integer;
    /// <summary>wu_getTotalNumberOfUnits</summary>
    function GetTotalUnits(APlayer: Integer): Integer;
    /// <summary>wu_getTotalNumberOfDudes: the fighters, without summoned creatures and skeletons</summary>
    function GetTotalDudes(APlayer: Integer): Integer;
  end;

implementation

end.
