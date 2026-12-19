{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - what the popups ask of the geoscape     }
{  (GeoscapeState::timerReset, getGlobe, popup) Derived from OpenXcom (the     }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.Control.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft,
  DelphiDoom.XcomSave.Ufo, DelphiDoom.XcomSave.Target, DelphiDoom.XcomSave.Waypoint,
  DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomGeoscape.Globe,
  DelphiDoom.XcomGeoscape.BaseNavigator.Intf, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomGeoscape.MissionLauncher.Intf,
  DelphiDoom.XcomGeoscape.GeoscapeScreens.Intf;

type
  /// <summary>
  ///   What a popup of the geoscape does to the geoscape that opened it. The popups never see the geoscape state:
  ///   the state gives this object, the tests give a fake
  /// </summary>
  IXcomGeoscapeControl = interface
    ['{3C71D9A4-5E20-4B86-9F13-176000000201}']
    /// <summary>GeoscapeState::timerReset: the speed of the time goes back to 5 seconds</summary>
    procedure TimerReset;
    /// <summary>The globe of the geoscape (not owned)</summary>
    function Globe: TXcomGlobe;
    /// <summary>GeoscapeState::popup: the state is shown at the next think and the time stops; it is owned by the game then</summary>
    procedure Popup(AState: TXcomState);
    /// <summary>The basescape of a base (BasescapeState with the globe)</summary>
    procedure OpenBase(ABase: TXcomBase);
    /// <summary>A screen of the basescape for a base (ManufactureState, ResearchState...), through the navigator</summary>
    procedure OpenBaseScreen(AScreen: TXcomBaseScreen; ABase: TXcomBase);
    /// <summary>PlaceLiftState: the screen where the access lift of a new base is placed (the base is not owned)</summary>
    procedure PlaceLift(ABase: TXcomBase; AFirst: Boolean);
    /// <summary>The way the screens over the globe lead to one another</summary>
    function Screens: IXcomGeoscapeScreens;
    /// <summary>The palette of the geoscape (the popups of messages take it, as the C++ passes _palette)</summary>
    function Palette: PXcomColors;
  end;

implementation

end.
