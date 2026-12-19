{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - where the buttons of the geoscape go    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.Navigator.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  DelphiDoom.XcomGeoscape.Globe, DelphiDoom.XcomSave.Base, DelphiDoom.XcomGeoscape.BaseNavigator.Intf;

type
  /// <summary>
  ///   The screens that the geoscape opens (btnInterceptClick, btnBasesClick...). The geoscape does not know them: the
  ///   program that composes the game gives the object that creates and pushes each one. A screen that is not
  ///   ported does nothing
  /// </summary>
  IXcomGeoscapeNavigator = interface
    ['{2D8B6F40-1E93-4A57-B0C8-A7E35D1F9264}']
    /// <summary>The globe is given because the bases screen can send the player to choose the site of a new base</summary>
    procedure OpenBases(AGlobe: TXcomGlobe);
    /// <summary>Opens the graphs screen.</summary>
    procedure OpenGraphs;
    /// <summary>Opens the Ufopaedia.</summary>
    procedure OpenUfopaedia;
    /// <summary>Opens the options screen.</summary>
    procedure OpenOptions;
    /// <summary>Opens the funding screen.</summary>
    procedure OpenFunding;
    /// <summary>The basescape of a base (BasescapeState(base, globe)), from the popups of the events</summary>
    procedure OpenBase(ABase: TXcomBase; AGlobe: TXcomGlobe);
    /// <summary>A screen of a base that a popup opens (ManufactureState(base), ResearchState(base)...)</summary>
    procedure OpenBaseScreen(AScreen: TXcomBaseScreen; ABase: TXcomBase);
    /// <summary>PlaceLiftState(base, globe, first): where the access lift of a new base goes</summary>
    procedure OpenPlaceLift(ABase: TXcomBase; AGlobe: TXcomGlobe; AFirst: Boolean);
  end;

implementation

end.
