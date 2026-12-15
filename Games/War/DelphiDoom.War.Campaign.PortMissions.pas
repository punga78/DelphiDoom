{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - rules of missions that the port adds              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Campaign.PortMissions;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Model.Rescue.Types, DelphiDoom.War.Model.MissionGoals.Types,
  DelphiDoom.War.Model.Rescue.Intf;

type
  /// <summary>
  ///   IWarPortMissions (issue 253). The campaign table of the C is not touched (its golden says maps 121-140 have no
  ///   rule); this is next to it. Read in War1gus (campaigns\*.sms, scripts\units.lua; the files are only read, no code is
  ///   copied).
  ///   Missions 3 to 12: lost with no unit left; won with no unit of the enemies left, except: human 4 (the rescue below),
  ///   human 7 (and no captive peasant left), orc 6 (only the human tower left; lost if it falls), orc 8 (Garona freed and
  ///   taken to (33, 61); lost if she dies).
  ///   Human 4: the units of the rescue player 4 get 5 hit points; at more than 20 a wounded becomes a footman and the
  ///   wounded Lothar becomes Lothar; defeat when Lothar has less than 1 hit point or the player has no unit; victory when
  ///   Lothar is near the start location (54, 2).
  ///   Port choices (there is no DOS oracle): rescue by touching (1 tile, War1gus relies on the rescue of Stratagus whose
  ///   range is not in Reference), a healed unit goes to the player, the tile distance of "near" (1), Lothar shown as a
  ///   wounded until healed (the type WAR_UNIT_WOUNDED, no new type), hit points kept on a change of type and cut to the
  ///   maximum, no gold (the War1gus hack is left out)
  /// </summary>
  TWarPortMissions = class(TInterfacedObject, IWarPortMissions)
  public
    /// <summary>Only the human mission 4</summary>
    function TryGetRescueRules(AMapType: Integer; out ARules: TWarRescueRules): Boolean;
    /// <summary>The campaign maps from the mission 3 on, but the human mission 4</summary>
    function TryGetGoalRules(AMapType: Integer; out ARules: TWarGoalRules): Boolean;
    /// <summary>The campaign maps alternate humans and orcs</summary>
    function TryGetPlayerRace(AMapType: Integer; out ARace: TWarRace): Boolean;
  end;

implementation

uses
  DelphiDoom.War.Campaign.Types;

const
  /// <summary>The campaign maps that have their own goal: human 7, orc 6, orc 8 (also the first without a C rule)</summary>
  MAP_HUMANS_03 = WAR_CAMPAIGN_HUMANS_01 + 4;
  MAP_ORCS_06 = WAR_CAMPAIGN_ORCS_01 + 10;
  MAP_HUMANS_07 = WAR_CAMPAIGN_HUMANS_01 + 12;
  MAP_ORCS_08 = WAR_CAMPAIGN_ORCS_01 + 14;
  CAPTIVE_PLAYER = 4;

{ TWarPortMissions }

function TWarPortMissions.TryGetRescueRules(AMapType: Integer; out ARules: TWarRescueRules): Boolean;
begin
  ARules := Default(TWarRescueRules);
  Result := AMapType = WAR_CAMPAIGN_HUMANS_04;
  if not Result then
    Exit;
  ARules.WoundedPlayer := CAPTIVE_PLAYER;
  ARules.RescuePlayer := 0;
  ARules.WoundedType := WAR_UNIT_WOUNDED;
  ARules.LotharType := WAR_UNIT_LOTHAR;
  ARules.HealedType := WAR_UNIT_FOOTMAN;
  ARules.StartHp := 5;
  ARules.HealedAboveHp := 20;
  ARules.RescueDistance := 1;
  ARules.ExitTileX := 54;
  ARules.ExitTileY := 2;
  ARules.ExitDistance := 1;
end;

function TWarPortMissions.TryGetGoalRules(AMapType: Integer; out ARules: TWarGoalRules): Boolean;
begin
  ARules := Default(TWarGoalRules);
  Result := (AMapType >= MAP_HUMANS_03) and (AMapType <= WAR_CAMPAIGN_ORCS_12) and (AMapType <> WAR_CAMPAIGN_HUMANS_04);
  if not Result then
    Exit;
  ARules.Kind := wgkNoOpponents;
  ARules.CaptivePlayer := CAPTIVE_PLAYER;
  case AMapType of
    MAP_HUMANS_07:
      begin
        ARules.Kind := wgkNoOpponentsNorCaptives;
        ARules.CaptiveType := WAR_UNIT_PEASANT;
        ARules.RescueDistance := 1;
      end;
    MAP_ORCS_06:
      begin
        ARules.Kind := wgkOnlyBuildingLeft;
        ARules.KeptType := WAR_UNIT_TOWER_HUMANS;
      end;
    MAP_ORCS_08:
      begin
        ARules.Kind := wgkEscort;
        ARules.CaptiveType := WAR_UNIT_GARONA;
        ARules.RescueDistance := 1;
        ARules.ExitTileX := 33;
        ARules.ExitTileY := 61;
        ARules.ExitDistance := 1;
      end;
  end;
end;

function TWarPortMissions.TryGetPlayerRace(AMapType: Integer; out ARace: TWarRace): Boolean;
begin
  ARace := wraNeutral;
  Result := (AMapType >= WAR_CAMPAIGN_HUMANS_01) and (AMapType <= WAR_CAMPAIGN_ORCS_12);
  if not Result then
    Exit;
  if (AMapType - WAR_CAMPAIGN_HUMANS_01) mod 2 = 0 then
    ARace := wraHumans
  else
    ARace := wraOrcs;
end;

end.
