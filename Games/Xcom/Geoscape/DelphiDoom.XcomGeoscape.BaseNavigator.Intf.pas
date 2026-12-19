{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - where the buttons of the basescape go   }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.BaseNavigator.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.BaseFacility;

type
  /// <summary>
  ///   The screens that the basescape opens for a base. bsPsiTraining without a base is PsiTrainingState (the bases
  ///   with laboratories, at the end of the month); bsStatistics has no base and replaces every state of the game
  ///   (Game::setState(StatisticsState), after the game is lost or won)
  /// </summary>
  TXcomBaseScreen = (bsNewBase, bsBaseInfo, bsSoldiers, bsCrafts, bsFacilities, bsResearch, bsManufacture,
    bsTransfer, bsPurchase, bsSell, bsPsiTraining, bsAlienContainment, bsCraftInfo, bsDismantle, bsStatistics);

  /// <summary>
  ///   Opens the screens of the buttons and of the facilities of the basescape (btnSoldiersClick, viewRightClick...). The
  ///   basescape does not know them: the program that composes the game gives the object that creates and pushes
  ///   each one; a screen that is not ported does nothing
  /// </summary>
  IXcomBasescapeNavigator = interface
    ['{B1C46E09-7A25-4D83-9F41-0E58D3A72B96}']
    /// <param name="AFacility">The facility that was clicked (dismantle, craft info), nil otherwise</param>
    /// <param name="AParent">The state that opens the screen (the basescape; nil when it is not one): screens that change
    /// what it shows ask it to refresh (State::init) and use its base view</param>
    /// <summary>Opens a basescape screen for the base and, when needed, the facility.</summary>
    procedure Open(AScreen: TXcomBaseScreen; ABase: TXcomBase; AFacility: TXcomBaseFacility;
      AParent: TXcomState = nil);
  end;

implementation

end.
