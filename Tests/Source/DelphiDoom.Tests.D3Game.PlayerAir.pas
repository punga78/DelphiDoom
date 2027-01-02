{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the air of the player        }
{                                                                              }
{  Expected values worked out by hand from Player.cpp (idPlayer::UpdateAir,    }
{  Give): no C++ parity.                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerAir;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.AirCVar.Intf, DelphiDoom.D3Game.PlayerAir;

type
  /// <summary>The counts alone, with a pm_air of 10</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerAir = class
  strict private
    FAir: TD3PlayerAir;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCalareFuoriECrescereIlDoppioDentro;
    [Test]
    procedure DovrebbeDireQuandoSiEsceESiRientra;
    [Test]
    procedure DovrebbeFerireSenzaAriaOgniTantiSecondi;
    [Test]
    procedure LaBombolaDovrebbeDareUnaPercentuale;
    [Test]
    procedure SenzaCVarDovrebbeAvereMilleottocentoTic;
  end;

implementation

type
  TFakeAirCVar = class(TInterfacedObject, ID3AirCVar)
  public
    function GetAirTics: Integer;
  end;

const
  AIR_TICS = 10;
  DEFAULT_TICS = 1800;
  DAMAGE_DELAY = 3000;

function TFakeAirCVar.GetAirTics: Integer;
begin
  Result := AIR_TICS;
end;

{ TTestD3GamePlayerAir }

procedure TTestD3GamePlayerAir.Setup;
begin
  FAir := TD3PlayerAir.Create(TFakeAirCVar.Create);
end;

procedure TTestD3GamePlayerAir.TearDown;
begin
  FreeAndNil(FAir);
end;

procedure TTestD3GamePlayerAir.DovrebbeCalareFuoriECrescereIlDoppioDentro;
var
  LIndex: Integer;
begin
  Assert.AreEqual(AIR_TICS, FAir.Tics);
  for LIndex := 1 to 5 do
    FAir.Update(True);
  Assert.AreEqual(5, FAir.Tics);
  Assert.AreEqual(50, FAir.Percent);
  FAir.Update(False);
  Assert.AreEqual(7, FAir.Tics);
  for LIndex := 1 to 5 do
    FAir.Update(False);
  Assert.AreEqual(AIR_TICS, FAir.Tics, 'no more than pm_air');
  Assert.AreEqual(100, FAir.Percent);
end;

procedure TTestD3GamePlayerAir.DovrebbeDireQuandoSiEsceESiRientra;
begin
  Assert.AreEqual(Ord(acNone), Ord(FAir.Update(False)));
  Assert.AreEqual(Ord(acDecompress), Ord(FAir.Update(True)));
  Assert.IsTrue(FAir.Airless);
  Assert.AreEqual(Ord(acNone), Ord(FAir.Update(True)));
  Assert.AreEqual(Ord(acRecompress), Ord(FAir.Update(False)));
  Assert.IsFalse(FAir.Airless);
end;

procedure TTestD3GamePlayerAir.DovrebbeFerireSenzaAriaOgniTantiSecondi;
var
  LIndex: Integer;
begin
  for LIndex := 1 to AIR_TICS do
    FAir.Update(True);
  Assert.AreEqual(0, FAir.Tics);
  Assert.IsFalse(FAir.TakeDamage(10000, DAMAGE_DELAY), 'the last tic was there');
  FAir.Update(True);
  Assert.AreEqual(0, FAir.Tics);
  Assert.IsTrue(FAir.TakeDamage(10000, DAMAGE_DELAY));
  Assert.IsFalse(FAir.TakeDamage(13000, DAMAGE_DELAY), 'more than the delay, not as much');
  Assert.IsTrue(FAir.TakeDamage(13001, DAMAGE_DELAY));
  FAir.Update(False);
  Assert.IsFalse(FAir.TakeDamage(20000, DAMAGE_DELAY), 'inside');
end;

procedure TTestD3GamePlayerAir.LaBombolaDovrebbeDareUnaPercentuale;
var
  LIndex: Integer;
begin
  Assert.IsFalse(FAir.Give(50), 'all the air already');
  for LIndex := 1 to 8 do
    FAir.Update(True);
  Assert.IsTrue(FAir.Give(50));
  Assert.AreEqual(7, FAir.Tics);
  Assert.IsTrue(FAir.Give(50));
  Assert.AreEqual(AIR_TICS, FAir.Tics);
end;

procedure TTestD3GamePlayerAir.SenzaCVarDovrebbeAvereMilleottocentoTic;
var
  LAir: TD3PlayerAir;
begin
  LAir := TD3PlayerAir.Create(nil);
  try
    Assert.AreEqual(DEFAULT_TICS, LAir.Tics);
  finally
    LAir.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerAir);

end.
