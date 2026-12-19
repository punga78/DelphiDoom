{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - statistics the port adds to those of the C        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Map.PortUnitStats;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types;

type
  /// <summary>
  ///   The statistics of the unit types that the tables of the remake (unitStats of war_units.c, generated in
  ///   DelphiDoom.War.Map.UnitData and DelphiDoom.War.Model.StatData: they stay equal to the C) do not have, but that the
  ///   levels of DATA.WAR use. The C stops on an assert of wu_getUnitStats for them (issue 253): the five wounded of the
  ///   level 123, human mission 4. The values are the port's, not the original's (there is no oracle for them): a wounded
  ///   has 60 hit points (the maximum that War1gus gives the unit "Wounded", scripts\units.lua; the 5 it starts with there
  ///   is the rescue rule, TWarRescue), no armor, sees as far as the peasants and the other units that cannot fight (2),
  ///   and has neither damage nor speed nor cost, like Grizelda and Garona.
  /// </summary>
  TWarPortUnitStats = class sealed
  public
    /// <summary>The port statistics of a unit type; False if it has none</summary>
    class function TryGet(AUnitType: Integer; out AStats: TWarUnitStats): Boolean; static;
  end;

implementation

const
  PORT_UNIT_STATS: array[0..0] of TWarUnitStats = (
    (UnitType: WAR_UNIT_WOUNDED; Range: 1; Sight: 2; Armor: 0; Hp: 60; Mana: -1; MinDamage: -1; RndDamage: -1;
     Decay: -1)
  );

{ TWarPortUnitStats }

class function TWarPortUnitStats.TryGet(AUnitType: Integer; out AStats: TWarUnitStats): Boolean;
var
  LIndex: Integer;
begin
  for LIndex := Low(PORT_UNIT_STATS) to High(PORT_UNIT_STATS) do
    if PORT_UNIT_STATS[LIndex].UnitType = AUnitType then
    begin
      AStats := PORT_UNIT_STATS[LIndex];
      Exit(True);
    end;
  AStats := Default(TWarUnitStats);
  Result := False;
end;

end.
