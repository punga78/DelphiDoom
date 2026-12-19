{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - what the popups ask of the geoscape     }
{  (GeoscapeState::timerReset, getGlobe, popup) Derived from OpenXcom (the     }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.GeoscapeScreens.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft,
  DelphiDoom.XcomSave.Ufo, DelphiDoom.XcomSave.Target, DelphiDoom.XcomSave.Waypoint,
  DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomGeoscape.Globe,
  DelphiDoom.XcomGeoscape.BaseNavigator.Intf, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomGeoscape.MissionLauncher.Intf;

type
  /// <summary>
  ///   The screens over the globe and how they lead to one another (what each state of the geoscape pushes next).
  ///   The Make functions give a state that is not shown yet (the geoscape queues it as a popup); the Open procedures
  ///   push it. The object lives as long as the geoscape, which owns it
  /// </summary>
  IXcomGeoscapeScreens = interface
    ['{3C71D9A4-5E20-4B86-9F13-176000000203}']
    /// <summary>InterceptState (ABase nil: all the crafts; ATarget nil: the target is chosen afterwards)</summary>
    procedure OpenIntercept(ABase: TXcomBase; ATarget: TXcomTarget);
    /// <summary>Opens the screen where the destination of the craft is selected.</summary>
    procedure OpenSelectDestination(ACraft: TXcomCraft);
    /// <summary>Opens the screen that confirms the destination of the craft.</summary>
    procedure OpenConfirmDestination(ACraft: TXcomCraft; ATarget: TXcomTarget);
    /// <summary>MultipleTargetsState: takes the list (not the targets)</summary>
    procedure OpenMultipleTargets(const ATargets: TList<TXcomTarget>; ACraft: TXcomCraft);
    /// <summary>MultipleTargetsState::popupTarget: the screen of one target (for a craft that is being sent: the confirmation)</summary>
    procedure OpenTarget(ATarget: TXcomTarget; ACraft: TXcomCraft);
    /// <summary>Opens the information screen of the target.</summary>
    procedure OpenTargetInfo(ATarget: TXcomTarget);
    /// <summary>Creates the screen that tells that a UFO was detected.</summary>
    function MakeUfoDetected(AUfo: TXcomUfo; ADetected, AHyperwave: Boolean): TXcomState;
    /// <summary>Creates the screen that tells that a mission site was detected.</summary>
    function MakeMissionDetected(ASite: TXcomMissionSite): TXcomState;
    /// <summary>GeoscapeCraftState: it owns the waypoint</summary>
    function MakeGeoscapeCraft(ACraft: TXcomCraft; AWaypoint: TXcomWaypoint): TXcomState;
    /// <summary>Creates the screen of a craft that is patrolling.</summary>
    function MakeCraftPatrol(ACraft: TXcomCraft): TXcomState;
  end;

implementation

end.
