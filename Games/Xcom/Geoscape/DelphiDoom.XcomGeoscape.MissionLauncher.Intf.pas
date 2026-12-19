{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the way from the geoscape to the        }
{  battle (what ConfirmLandingState::btnYesClick hands to the                  }
{  BattlescapeGenerator) Derived from OpenXcom (the OpenXcom Developers),      }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md for the license }
{  of this unit                                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.MissionLauncher.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  DelphiDoom.XcomSave.Craft, DelphiDoom.XcomSave.Ufo, DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomSave.AlienBase,
  DelphiDoom.XcomSave.Base,
  DelphiDoom.XcomGeoscape.MissionLauncher.Types;

type
  /// <summary>
  ///   Starts the battle of a mission: the Battlescape (another library) creates the battle game, runs its generator
  ///   and pushes the briefing. The geoscape only knows this interface; the tests give a fake
  /// </summary>
  IXcomMissionLauncher = interface
    ['{3C71D9A4-5E20-4B86-9F13-176000000205}']
    /// <summary>
    ///   Called by "Yes" of ConfirmLandingState, after the confirmation was popped. A launcher that cannot start the
    ///   battle (not ported) does nothing
    /// </summary>
    procedure BeginMission(const ARequest: TXcomMissionRequest);
  end;

implementation

end.
