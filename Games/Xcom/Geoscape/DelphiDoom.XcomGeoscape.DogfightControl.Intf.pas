{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - what the popups ask of the geoscape     }
{  (GeoscapeState::timerReset, getGlobe, popup) Derived from OpenXcom (the     }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.DogfightControl.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft,
  DelphiDoom.XcomSave.Ufo, DelphiDoom.XcomSave.Target, DelphiDoom.XcomSave.Waypoint,
  DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomGeoscape.Globe,
  DelphiDoom.XcomGeoscape.BaseNavigator.Intf, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomGeoscape.MissionLauncher.Intf;

type
  /// <summary>
  ///   What the events of the simulation ask of the geoscape about the dogfights (the geoscape owns them). A second
  ///   interface of the control, so that the popups and their fakes do not change
  /// </summary>
  IXcomDogfightControl = interface
    ['{3C71D9A4-5E20-4B86-9F13-176000000204}']
    /// <summary>A craft reached a UFO it can engage: the window opens (the time stops and the globe goes to the craft)</summary>
    procedure StartDogfight(ACraft: TXcomCraft; AUfo: TXcomUfo);
    /// <summary>The craft cannot engage yet (AReason: STR_UNABLE_TO_ENGAGE_DEPTH or _AIRBORNE): the window waits minimized</summary>
    procedure DogfightImpossible(ACraft: TXcomCraft; const AReason: string);
    /// <summary>The dogfights that are open or waiting to open</summary>
    function DogfightCount: Integer;
    /// <summary>A UFO is about to be removed from the game: the dogfights with it are dropped</summary>
    procedure UfoRemoving(AUfo: TXcomUfo);
  end;

implementation

end.
