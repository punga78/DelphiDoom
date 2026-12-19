{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - types of the rescue of the wounded                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.Rescue.Types;

{$I DelphiDoom.War.inc}

interface

type
  /// <summary>
  ///   The numbers of the rescue mission of the campaign (human mission 4, level 123; issue 253), which TWarRescue
  ///   follows. They are what War1gus does in campaigns\human\04_c.sms and nothing the original remake has: the C has no
  ///   rule for the map (see TWarPortMissions for which numbers are read in War1gus and which are the port's)
  /// </summary>
  TWarRescueRules = record
    /// <summary>The player that owns the wounded and Lothar at the start (the rescue player of the level: 4)</summary>
    WoundedPlayer: Byte;
    /// <summary>The player that rescues them and that wins or loses the mission (the human player: 0)</summary>
    RescuePlayer: Byte;
    /// <summary>The unit type of the wounded (WAR_UNIT_WOUNDED)</summary>
    WoundedType: Integer;
    /// <summary>The unit type of Lothar (WAR_UNIT_LOTHAR); he starts as a WoundedType and goes back to this when healed</summary>
    LotharType: Integer;
    /// <summary>The unit type a healed wounded becomes (WAR_UNIT_FOOTMAN)</summary>
    HealedType: Integer;
    /// <summary>The hit points that every unit of the wounded player gets at the start of the mission (5)</summary>
    StartHp: Integer;
    /// <summary>Healed above this many hit points (not at: 20 is still wounded) the unit changes type (20)</summary>
    HealedAboveHp: Integer;
    /// <summary>A unit of the rescue player this many tiles (or less) from a wounded unit rescues it (1: touching)</summary>
    RescueDistance: Integer;
    /// <summary>The tile where Lothar has to be taken (the start location of the map in War1gus)</summary>
    ExitTileX: Integer;
    ExitTileY: Integer;
    /// <summary>Lothar this many tiles (or less) from the exit tile wins the mission (1)</summary>
    ExitDistance: Integer;
  end;

implementation

end.
