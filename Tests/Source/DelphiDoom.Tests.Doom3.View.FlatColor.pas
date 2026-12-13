{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewFlatColor                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.FlatColor;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.FlatColor;

type
  /// <summary>The color of a material without image</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewFlatColor = class
  public
    [Test]
    procedure DovrebbeDareSempreLoStessoColoreAlloStessoNome;
    [Test]
    procedure DovrebbeDareColoriDiversiEMaiScuri;
  end;

implementation

procedure TTestD3ViewFlatColor.DovrebbeDareSempreLoStessoColoreAlloStessoNome;
var
  LFirst: TD3ViewColor;
  LSecond: TD3ViewColor;
begin
  LFirst := TD3ViewFlatColor.ForName('textures/A/b');
  LSecond := TD3ViewFlatColor.ForName('textures/a/B');
  Assert.AreEqual(Integer(LFirst.Red), Integer(LSecond.Red));
  Assert.AreEqual(Integer(LFirst.Green), Integer(LSecond.Green));
  Assert.AreEqual(Integer(LFirst.Blue), Integer(LSecond.Blue));
end;

procedure TTestD3ViewFlatColor.DovrebbeDareColoriDiversiEMaiScuri;
var
  LFirst: TD3ViewColor;
  LSecond: TD3ViewColor;
begin
  LFirst := TD3ViewFlatColor.ForName('textures/a/one');
  LSecond := TD3ViewFlatColor.ForName('textures/a/two');
  Assert.IsTrue((LFirst.Red <> LSecond.Red) or (LFirst.Green <> LSecond.Green) or (LFirst.Blue <> LSecond.Blue));
  Assert.IsTrue((LFirst.Red >= 80) and (LFirst.Green >= 80) and (LFirst.Blue >= 80));
  Assert.AreEqual(255, Integer(LFirst.Alpha));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewFlatColor);

end.
