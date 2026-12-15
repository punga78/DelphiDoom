{******************************************************************************}
{                                                                              }
{  DelphiDoom: the host of the tests of the globe with a screen and the        }
{  options of the test (issue 212)                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.OptionsHost;

interface

uses
  DelphiDoom.XcomEngine.Options, DelphiDoom.Tests.XcomGeoscape.GlobeDetail;

type
  /// <summary>The host with a screen and the options of the test</summary>
  TXcomOptionsHost = class(TXcomScreenHost)
  strict private
    FOptions: TXcomOptions;
  public
    /// <summary>The options of the test</summary>
    function Options: TXcomOptions; override;
    /// <summary>Not owned</summary>
    property TheOptions: TXcomOptions read FOptions write FOptions;
  end;

implementation

function TXcomOptionsHost.Options: TXcomOptions;
begin
  Result := FOptions;
end;

end.
