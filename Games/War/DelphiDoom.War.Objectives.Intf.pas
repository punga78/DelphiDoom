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
unit DelphiDoom.War.Objectives.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types,
  DelphiDoom.War.Census.Intf;

type
  /// <summary>The condition of victory and defeat of the maps</summary>
  IWarObjectives = interface
    ['{4E9A2D07-8B61-4C35-A0F2-7D5C1B8E3946}']
    /// <summary>
    ///   The three wcamp_check*Objectives; wlrNone for the maps that have no condition. Player 0 is the one who plays,
    ///   player 1 the enemy
    /// </summary>
    function Check(AMapType: Integer; const ACensus: IWarCensus): TWarLevelResult;
  end;

implementation

end.
