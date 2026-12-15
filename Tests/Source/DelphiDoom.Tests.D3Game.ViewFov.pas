{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the fields of view           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ViewFov;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.ViewFov;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3ViewFov = class
  public
    [Test]
    procedure InQuattroTerziDovrebbeTenereIlCampoOrizzontaleDato;
    [Test]
    procedure InQuattroTerziIlCampoVerticaleDovrebbeSeguireLaProporzione;
    [Test]
    procedure InSedicinoniDovrebbeAllargareIlCampoOrizzontale;
    [Test]
    procedure InSedicidecimiDovrebbeStareTraQuattroTerziESedicinoni;
    [Test]
    procedure UnaProporzioneSconosciutaDovrebbeValereQuattroTerzi;
    [Test]
    procedure IlCampoOrizzontaleNonDovrebbeMaiRestringersi;
  end;

implementation

{ TTestD3ViewFov }

procedure TTestD3ViewFov.InQuattroTerziDovrebbeTenereIlCampoOrizzontaleDato;
var
  LFovX: Single;
  LFovY: Single;
begin
  Assert.IsTrue(TD3ViewFov.Calc(90, 0, LFovX, LFovY));
  Assert.AreEqual(Single(90), LFovX);
end;

procedure TTestD3ViewFov.InQuattroTerziIlCampoVerticaleDovrebbeSeguireLaProporzione;
var
  LFovX: Single;
  LFovY: Single;
begin
  // 90 gradi su 640x480: atan(480 / 640) * 2 = 73.74 gradi
  Assert.IsTrue(TD3ViewFov.Calc(90, 0, LFovX, LFovY));
  Assert.AreEqual(73.7398, LFovY, 0.001);
end;

procedure TTestD3ViewFov.InSedicinoniDovrebbeAllargareIlCampoOrizzontale;
var
  LFovX: Single;
  LFovY: Single;
begin
  Assert.IsTrue(TD3ViewFov.Calc(90, 1, LFovX, LFovY));
  // atan(16 / 12) * 2 con 12 = 9 / tan(36.87 gradi)
  Assert.AreEqual(106.2602, LFovX, 0.001);
  Assert.AreEqual(73.7398, LFovY, 0.001);
end;

procedure TTestD3ViewFov.InSedicidecimiDovrebbeStareTraQuattroTerziESedicinoni;
var
  LFovX: Single;
  LFovY: Single;
  LWideX: Single;
  LWideY: Single;
begin
  Assert.IsTrue(TD3ViewFov.Calc(90, 2, LFovX, LFovY));
  Assert.IsTrue(TD3ViewFov.Calc(90, 1, LWideX, LWideY));
  Assert.IsTrue(LFovX > 90);
  Assert.IsTrue(LFovX < LWideX);
end;

procedure TTestD3ViewFov.UnaProporzioneSconosciutaDovrebbeValereQuattroTerzi;
var
  LFovX: Single;
  LFovY: Single;
begin
  Assert.IsTrue(TD3ViewFov.Calc(75, 7, LFovX, LFovY));
  Assert.AreEqual(Single(75), LFovX);
end;

procedure TTestD3ViewFov.IlCampoOrizzontaleNonDovrebbeMaiRestringersi;
var
  LBase: Integer;
  LRatio: Integer;
  LFovX: Single;
  LFovY: Single;
begin
  for LRatio := 0 to 2 do
    for LBase := 20 to 175 do
      if TD3ViewFov.Calc(LBase, LRatio, LFovX, LFovY) then
        Assert.IsTrue(LFovX >= LBase, 'base ' + IntToStr(LBase) + ' rapporto ' + IntToStr(LRatio));
end;

end.
