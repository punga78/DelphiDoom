{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - what the popups ask of the geoscape     }
{  (GeoscapeState::timerReset, getGlobe, popup) Derived from OpenXcom (the     }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.MissionControl.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft,
  DelphiDoom.XcomSave.Ufo, DelphiDoom.XcomSave.Target, DelphiDoom.XcomSave.Waypoint,
  DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomGeoscape.Globe,
  DelphiDoom.XcomGeoscape.BaseNavigator.Intf, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomGeoscape.MissionLauncher.Intf;

type
  /// <summary>
  ///   The way into a battle as the screens over the globe find it (the confirmation of the last mission). A third
  ///   interface of the control: whoever gives the events to the geoscape gives it the launcher too
  /// </summary>
  IXcomMissionControl = interface
    /// <summary>Sets the launcher used to start the missions.</summary>
    ['{3C71D9A4-5E20-4B86-9F13-176000000206}']
    procedure SetMissionLauncher(const ALauncher: IXcomMissionLauncher);
    /// <summary>nil: no battle can be started</summary>
    function MissionLauncher: IXcomMissionLauncher;
  end;

implementation

end.
