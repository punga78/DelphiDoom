{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewCommandLine                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.CommandLine;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.CommandLine;

type
  /// <summary>The command line of the viewer</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewCommandLine = class
  public
    [Test]
    procedure DovrebbeLeggereLaMappaELeCartelle;
    [Test]
    procedure DovrebbeRifiutareSenzaMappaOConOpzioniSconosciute;
    [Test]
    procedure DovrebbeIgnorareViewMapDopoIComandi;
  end;

implementation

procedure TTestD3ViewCommandLine.DovrebbeLeggereLaMappaELeCartelle;
var
  LOptions: TD3ViewOptions;
begin
  LOptions := Default(TD3ViewOptions);
  LOptions.BasePath := 'c:\default';
  Assert.IsTrue(TD3ViewCommandLine.TryParse(['-viewmap', '+set', 'fs_basepath', 'c:\a b', '+set', 'fs_game', 'mod',
    '+set', 'r_mode', '3', '+map', 'game/x'], LOptions));
  Assert.AreEqual('c:\a b', LOptions.BasePath);
  Assert.AreEqual('mod', LOptions.Game);
  Assert.AreEqual('game/x', LOptions.MapName);
end;

procedure TTestD3ViewCommandLine.DovrebbeRifiutareSenzaMappaOConOpzioniSconosciute;
var
  LOptions: TD3ViewOptions;
begin
  LOptions := Default(TD3ViewOptions);
  Assert.IsFalse(TD3ViewCommandLine.TryParse(['-viewmap'], LOptions));
  Assert.IsFalse(TD3ViewCommandLine.TryParse(['-viewmap', '-headless', '+map', 'a'], LOptions));
  Assert.IsFalse(TD3ViewCommandLine.TryParse(['+map', 'a'], LOptions));
end;

procedure TTestD3ViewCommandLine.DovrebbeIgnorareViewMapDopoIComandi;
begin
  Assert.IsTrue(TD3ViewCommandLine.IsRequested(['-VIEWMAP', '+map', 'a']));
  Assert.IsFalse(TD3ViewCommandLine.IsRequested(['-headless', '+map', '-viewmap']));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewCommandLine);

end.
