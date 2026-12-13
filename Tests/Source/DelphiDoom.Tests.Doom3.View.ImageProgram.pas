{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewImageProgram                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.ImageProgram;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.View.ImageProgram;

type
  /// <summary>The first image of an image program</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewImageProgram = class
  public
    [Test]
    procedure DovrebbeLasciareUnNomeSemplice;
    [Test]
    procedure DovrebbePrendereLaPrimaImmagineDiUnProgramma;
  end;

implementation

procedure TTestD3ViewImageProgram.DovrebbeLasciareUnNomeSemplice;
begin
  Assert.AreEqual('textures/a/b', TD3ViewImageProgram.FirstImage(' textures/a/b '));
  Assert.AreEqual('', TD3ViewImageProgram.FirstImage(''));
end;

procedure TTestD3ViewImageProgram.DovrebbePrendereLaPrimaImmagineDiUnProgramma;
begin
  Assert.AreEqual('textures/a', TD3ViewImageProgram.FirstImage('addnormals( textures/a, heightmap( b, 4 ) )'));
  Assert.AreEqual('x', TD3ViewImageProgram.FirstImage('add( makeintensity( x ), y )'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewImageProgram);

end.
