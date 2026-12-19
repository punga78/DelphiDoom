{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom menu library - GoToMainMenuState of OpenXcom (the state    }
{  that sets the scale and opens the main menu) Derived from OpenXcom (the     }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMenu.GoToMainMenuState;

{$I DelphiDoom.XcomMenu.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.State;

type
  /// <summary>Resets the scale of the picture to the one of the geoscape and replaces itself with the main menu</summary>
  TXcomGoToMainMenuState = class(TXcomState)
  strict private
    FVersionText: string;
  public
    /// <summary>Creates the state that opens the main menu.</summary>
    constructor Create(AHost: TXcomStateHost; const AVersionText: string);
    procedure Init; override;
  end;

implementation

uses
  DelphiDoom.XcomEngine.Screen, DelphiDoom.XcomMenu.MainMenuState;

constructor TXcomGoToMainMenuState.Create(AHost: TXcomStateHost; const AVersionText: string);
begin
  inherited Create(AHost);
  FVersionText := AVersionText;
end;

procedure TXcomGoToMainMenuState.Init;
begin
  TXcomScreen.UpdateScale(Host.Options, Host.Options.GeoscapeScale, Host.Options.BaseXGeoscape,
    Host.Options.BaseYGeoscape, True);
  Host.Screen.ResetDisplay(False);
  Host.SetState(TXcomMainMenuState.Create(Host, FVersionText));
end;

end.
