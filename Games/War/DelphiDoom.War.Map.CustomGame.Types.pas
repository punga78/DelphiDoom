{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the options and the result of a custom game       }
{                                                                              }
{  Port of war1 (acoto87/war1), war_launch.h (WarCustomGameOptions), (c) 2019   }
{  Alejandro Coto Gutierrez, zlib License (see Games\War\LICENSE-war1.txt).     }
{  This is an altered version, not the original.                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Map.CustomGame.Types;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types;

type
  /// <summary>
  ///   WarCustomGameOptions: what the player asks of a custom game. A race that is neutral is drawn. The gold and the
  ///   lumber replace those of the level for the two players. The seed (the command line of the original) is not
  ///   ported
  /// </summary>
  TWarCustomGameOptions = record
    Enabled: Boolean;
    PlayerRace: TWarRace;
    EnemyRace: TWarRace;
    HasGold: Boolean;
    Gold: Integer;
    HasWood: Boolean;
    Wood: Integer;
    HasSeed: Boolean;
    Seed: UInt64;
    StartConfigurationIndex: Integer;
    /// <summary>
    ///   True: the units of the player in its position are zero units, the type 0 in (0, 0), as in the C, whose
    ///   wres_loadCustomStartEntities lost them when it read the units of the enemy (the golden frames of the C need
    ///   it). False (the default): the player starts with the units of its position, as the level has them (issue 289)
    /// </summary>
    ZeroPlayerUnitsAsInC: Boolean;
  end;

  /// <summary>
  ///   What wmap_createCustomMap leaves on the level and on the map: the options with the races and the position that
  ///   were drawn, the level info with the units the two players start with (the gold mines first, then the units of
  ///   the position, with the types of their races), and where the camera starts
  /// </summary>
  TWarCustomGame = record
    Options: TWarCustomGameOptions;
    Info: TWarLevelInfo;
    HasCameraStart: Boolean;
    CameraCenterX: Integer;
    CameraCenterY: Integer;
  end;

implementation

end.
