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
unit DelphiDoom.War.Campaign.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types;

type
  /// <summary>The table of the campaign maps</summary>
  IWarCampaigns = interface
    ['{6D1F8A52-0C3B-47E9-9B25-F4A7E1C3D860}']
    /// <summary>
    ///   wcamp_getCampaignData; a type that is not in the table gets the data of the custom map (the original
    ///   used the type as an index into the table, 141, and read past its end)
    /// </summary>
    function GetData(AMapType: Integer): TWarCampaignMapData;
    /// <summary>wcamp_tryGetMapType: the map of a mission (1..12) of the humans or the orcs</summary>
    function TryGetMapType(ARace: TWarRace; AMission: Integer; out AMapType: Integer): Boolean;
    /// <summary>wmap_getCampaignMapTypeByLevelInfoIndex: the type of the map that is the level info AIndex</summary>
    function MapTypeOfLevel(AIndex: Integer): Integer;
    /// <summary>True for the two missions after which the demo ends (updateObjectives)</summary>
    function IsDemoLastLevel(AIndex: Integer): Boolean;
  end;

implementation

end.
