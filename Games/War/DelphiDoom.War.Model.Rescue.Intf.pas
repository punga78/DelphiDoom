{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contract of the rules the port adds to missions   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.Rescue.Intf;

interface

uses
  DelphiDoom.War.Model.Rescue.Types;

type
  /// <summary>
  ///   The rules of missions that the original remake does not have and the port adds (the campaign table of the C stays as
  ///   it is, with its golden). A map that has none plays only the rule of the table
  /// </summary>
  IWarPortMissions = interface
    ['{5C8E2B71-3D94-4A06-B7F1-9E2D40A6C358}']
    /// <summary>The rescue rule of a map (a level info index, the map type of the original); False if it has none</summary>
    function TryGetRescueRules(AMapType: Integer; out ARules: TWarRescueRules): Boolean;
  end;

implementation

end.
