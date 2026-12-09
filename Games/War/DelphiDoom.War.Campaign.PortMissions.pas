{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - rules of missions that the port adds              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Campaign.PortMissions;

interface

uses
  DelphiDoom.War.Model.Rescue.Types, DelphiDoom.War.Model.Rescue.Intf;

type
  /// <summary>
  ///   IWarPortMissions with the rescue of human mission 4 (issue 253). The campaign table of the C is not touched (its
  ///   golden says map 123 has no rule); this is next to it.
  ///   Read in War1gus (campaigns\human\04_c.sms, scripts\units.lua; the file is only read, no code is copied): the units of
  ///   the rescue player 4 get 5 hit points; at more than 20 a wounded becomes a footman and the wounded Lothar becomes
  ///   Lothar; defeat when Lothar has less than 1 hit point or the player has no unit; victory when Lothar is near the
  ///   start location (54, 2). Port choices (there is no DOS oracle): rescue by touching (1 tile, War1gus relies on the
  ///   rescue of Stratagus whose range is not in Reference), a healed unit goes to the player, the tile distance of
  ///   "near" (1), Lothar shown as a wounded until healed (the type WAR_UNIT_WOUNDED, no new type), hit points kept on a
  ///   change of type and cut to the maximum, no gold (the War1gus hack is left out)
  /// </summary>
  TWarPortMissions = class(TInterfacedObject, IWarPortMissions)
  public
    function TryGetRescueRules(AMapType: Integer; out ARules: TWarRescueRules): Boolean;
  end;

implementation

uses
  DelphiDoom.War.Campaign.Types, DelphiDoom.War.Level.Types;

{ TWarPortMissions }

function TWarPortMissions.TryGetRescueRules(AMapType: Integer; out ARules: TWarRescueRules): Boolean;
begin
  ARules := Default(TWarRescueRules);
  Result := AMapType = WAR_CAMPAIGN_HUMANS_04;
  if not Result then
    Exit;
  ARules.WoundedPlayer := 4;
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

end.
