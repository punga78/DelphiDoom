{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - types of the goals of the campaign missions       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.MissionGoals.Types;

{$I DelphiDoom.War.inc}

interface

type
  /// <summary>
  ///   What wins a mission the original remake gives no rule (issue 253). The player who plays is 0, the enemies are 1,
  ///   2 and 3 (the neutral player 4 has the gold mines, the corpses and the captives)
  /// </summary>
  TWarGoalKind = (
    /// <summary>No unit and no building of the enemies is left</summary>
    wgkNoOpponents,
    /// <summary>The same, and no captive of CaptiveType is still of the captive player (human mission 7)</summary>
    wgkNoOpponentsNorCaptives,
    /// <summary>The enemies keep only one building of KeptType (orc mission 6); lost if that building falls</summary>
    wgkOnlyBuildingLeft,
    /// <summary>The captive of CaptiveType is freed and taken to the exit (orc mission 8); lost if it dies</summary>
    wgkEscort);

  /// <summary>The goals of one mission</summary>
  TWarGoalRules = record
    Kind: TWarGoalKind;
    /// <summary>The player of the captives (the neutral player of the level: 4)</summary>
    CaptivePlayer: Byte;
    /// <summary>The unit type of the captives that count: the peasants, or Garona</summary>
    CaptiveType: Integer;
    /// <summary>The building the enemies have to keep (wgkOnlyBuildingLeft)</summary>
    KeptType: Integer;
    /// <summary>
    ///   A fighter or a worker of the player this many tiles (or less) from a unit of the captive player frees it; 0: nobody
    ///   is freed
    /// </summary>
    RescueDistance: Integer;
    /// <summary>Where the freed captive has to be taken (wgkEscort)</summary>
    ExitTileX: Integer;
    ExitTileY: Integer;
    ExitDistance: Integer;
  end;

implementation

end.
