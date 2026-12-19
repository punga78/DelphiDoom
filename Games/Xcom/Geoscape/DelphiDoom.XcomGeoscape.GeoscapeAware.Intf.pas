{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - what the popups ask of the geoscape     }
{  (GeoscapeState::timerReset, getGlobe, popup) Derived from OpenXcom (the     }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.GeoscapeAware.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft,
  DelphiDoom.XcomSave.Ufo, DelphiDoom.XcomSave.Target, DelphiDoom.XcomSave.Waypoint,
  DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomGeoscape.Globe,
  DelphiDoom.XcomGeoscape.BaseNavigator.Intf, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomGeoscape.MissionLauncher.Intf,
  DelphiDoom.XcomGeoscape.Control.Intf;

type
  /// <summary>
  ///   Receives the geoscape when it is created: the simulation that is given to a geoscape can implement this to
  ///   open popups on it
  /// </summary>
  IXcomGeoscapeAware = interface
    /// <summary>Gives the object the control of the geoscape.</summary>
    ['{3C71D9A4-5E20-4B86-9F13-176000000202}']
    procedure AttachGeoscape(const AControl: IXcomGeoscapeControl);
  end;

implementation

end.
