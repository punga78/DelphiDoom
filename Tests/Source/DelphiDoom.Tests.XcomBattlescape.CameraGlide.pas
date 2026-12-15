{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the glide of the camera (issue 208): a jump of    }
{  the camera becomes a scroll that ends where the camera is                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.CameraGlide;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomBattlescape.CameraGlide;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomCameraGlide = class
  strict private
    FGlide: TXcomCameraGlide;
    function LeftX(AMilliseconds: Cardinal): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaSaltiNonDovrebbeMuoversi;
    [Test]
    procedure UnSaltoDovrebbePartireDalVecchioPostoEFinireInZero;
    [Test]
    procedure LaStradaRimastaDovrebbeScendereSenzaRisalire;
    [Test]
    procedure DueSaltiDovrebberoSommarsi;
    [Test]
    procedure SaltiVicinidovrebberoDareLaDurataChePassaTraLoro;
    [Test]
    procedure UnSaltoTroppoLungoNonDovrebbeScorrere;
    [Test]
    procedure IlGiroDeiMillisecondiNonDovrebbeContare;
    [Test]
    procedure ResetDovrebbeRiportareLaVistaSullaCamera;
  end;

implementation

procedure TTestXcomCameraGlide.Setup;
begin
  FGlide := TXcomCameraGlide.Create;
end;

procedure TTestXcomCameraGlide.TearDown;
begin
  FGlide.Free;
end;

function TTestXcomCameraGlide.LeftX(AMilliseconds: Cardinal): Integer;
var
  LDeltaY: Integer;
begin
  FGlide.BeginFrame(AMilliseconds);
  FGlide.Remaining(Result, LDeltaY);
end;

procedure TTestXcomCameraGlide.SenzaSaltiNonDovrebbeMuoversi;
begin
  Assert.AreEqual(0, LeftX(1000));
  Assert.IsFalse(FGlide.Active);
end;

procedure TTestXcomCameraGlide.UnSaltoDovrebbePartireDalVecchioPostoEFinireInZero;
begin
  LeftX(1000);
  FGlide.Jump(100, -40);
  Assert.AreEqual(100, LeftX(1010));
  Assert.IsTrue(FGlide.Active);
  Assert.AreEqual(0, LeftX(1010 + TXcomCameraGlide.DEFAULT_DURATION));
  Assert.IsFalse(FGlide.Active);
end;

procedure TTestXcomCameraGlide.LaStradaRimastaDovrebbeScendereSenzaRisalire;
var
  LPrevious: Integer;
  LNow: Integer;
  LTime: Cardinal;
begin
  LeftX(1000);
  FGlide.Jump(100, 0);
  LPrevious := LeftX(1010);
  for LTime := 1011 to 1010 + TXcomCameraGlide.DEFAULT_DURATION + 20 do
  begin
    LNow := LeftX(LTime);
    Assert.IsTrue(LNow <= LPrevious);
    Assert.IsTrue(LNow >= 0);
    LPrevious := LNow;
  end;
  Assert.AreEqual(0, LPrevious);
end;

procedure TTestXcomCameraGlide.DueSaltiDovrebberoSommarsi;
begin
  LeftX(1000);
  FGlide.Jump(100, 0);
  LeftX(1010);
  // half of the way is walked: 50 left, then another jump of 30
  FGlide.Jump(30, 0);
  Assert.AreEqual(80, LeftX(1010 + TXcomCameraGlide.DEFAULT_DURATION div 2));
end;

procedure TTestXcomCameraGlide.SaltiVicinidovrebberoDareLaDurataChePassaTraLoro;
begin
  LeftX(1000);
  FGlide.Jump(100, 0);
  LeftX(1010);
  FGlide.Jump(100, 0);
  // 200 ms later the second jump starts: it lasts 200 ms (between MIN and MAX), no longer the default 150
  LeftX(1210);
  Assert.IsTrue(LeftX(1210 + 100) > 0);
  Assert.AreEqual(0, LeftX(1210 + 200));
end;

procedure TTestXcomCameraGlide.UnSaltoTroppoLungoNonDovrebbeScorrere;
begin
  LeftX(1000);
  FGlide.Jump(TXcomCameraGlide.MAX_DISTANCE + 1, 0);
  Assert.AreEqual(0, LeftX(1010));
  Assert.IsFalse(FGlide.Active);
end;

procedure TTestXcomCameraGlide.IlGiroDeiMillisecondiNonDovrebbeContare;
begin
  LeftX($FFFFFFF0);
  FGlide.Jump(100, 0);
  Assert.AreEqual(100, LeftX($FFFFFFF0));
  Assert.IsTrue(LeftX(20) < 100);
  Assert.AreEqual(0, LeftX(TXcomCameraGlide.DEFAULT_DURATION + 20));
end;

procedure TTestXcomCameraGlide.ResetDovrebbeRiportareLaVistaSullaCamera;
begin
  LeftX(1000);
  FGlide.Jump(100, 0);
  LeftX(1010);
  FGlide.Reset;
  Assert.AreEqual(0, LeftX(1020));
  Assert.IsFalse(FGlide.Active);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomCameraGlide);

end.
