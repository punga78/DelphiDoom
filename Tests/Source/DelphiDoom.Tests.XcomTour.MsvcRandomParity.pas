{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom libraries - the rand() of the C runtime  }
{  of Windows of TMsvcRandom (Framework\Matematica\MathCore) against copies of }
{  the two generators that Battle and Geoscape had before (issue #259): the    }
{  same numbers                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomTour.MsvcRandomParity;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomTour')]
  TTestXcomMsvcRandomParity = class
  public
    [Test]
    procedure DovrebbeDareGliStessiNumeriDelVecchioGeneratoreDelGloboConSemeUno;
    [Test]
    procedure DovrebbeDareGliStessiNumeriDelVecchioGeneratoreDiBattagliaConOgniSeme;
    [Test]
    procedure DovrebbeRipartireDalNuovoSemeCometteSrand;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.MsvcRandom, DelphiDoom.XcomBattle.LegacyRandom;

type
  /// <summary>TXcomCRandom (Geoscape) before issue #259, copied as it was</summary>
  TOldCRandom = record
  strict private
    FSeed: Cardinal;
  public
    constructor Create(ASeed: Cardinal);
    function Next: Integer;
  end;

constructor TOldCRandom.Create(ASeed: Cardinal);
begin
  FSeed := ASeed;
end;

function TOldCRandom.Next: Integer;
begin
  FSeed := Cardinal((UInt64(FSeed) * 214013 + 2531011) and $FFFFFFFF);
  Result := (FSeed shr 16) and $7FFF;
end;

/// <summary>TXcomLegacyRandom.Next before issue #259, on a state that the caller keeps</summary>
function OldLegacyNext(var AState: Cardinal): Integer;
begin
  AState := Cardinal((UInt64(AState) * 214013 + 2531011) and $FFFFFFFF);
  Result := (AState shr 16) and $7FFF;
end;

procedure TTestXcomMsvcRandomParity.DovrebbeDareGliStessiNumeriDelVecchioGeneratoreDelGloboConSemeUno;
var
  LOld: TOldCRandom;
  LNew: TMsvcRandom;
  LIndex: Integer;
begin
  LOld := TOldCRandom.Create(1);
  LNew := TMsvcRandom.Create(1);
  // the 3600 values of the noise of the shadow, and a long way beyond
  for LIndex := 0 to 200000 do
    Assert.AreEqual(LOld.Next, LNew.Next, 'rand() number ' + IntToStr(LIndex));
  // the first values of the C runtime of Windows after srand(1)
  LNew := TMsvcRandom.Create(1);
  Assert.AreEqual(41, LNew.Next);
  Assert.AreEqual(18467, LNew.Next);
  Assert.AreEqual(6334, LNew.Next);
end;

procedure TTestXcomMsvcRandomParity.DovrebbeDareGliStessiNumeriDelVecchioGeneratoreDiBattagliaConOgniSeme;
const
  SEEDS: array[0..9] of Cardinal = (0, 1, 2, 12345, $7FFFFFFF, $80000000, $FFFFFFFE, $FFFFFFFF, $DEADBEEF,
    $0000FFFF);
var
  LSeedIndex: Integer;
  LSeed: Cardinal;
  LState: Cardinal;
  LNew: TXcomLegacyRandom;
  LCount: Integer;
  LStep: Integer;
begin
  // the seeds of the table and 300 more, that are the low ticks of a clock
  for LSeedIndex := 0 to High(SEEDS) + 300 do
  begin
    if LSeedIndex <= High(SEEDS) then
      LSeed := SEEDS[LSeedIndex]
    else
      LSeed := Cardinal(UInt64(LSeedIndex) * 2654435761);
    LState := LSeed;
    LNew := TXcomLegacyRandom.Create(LSeed);
    try
      LCount := 0;
      for LStep := 0 to 999 do
      begin
        Assert.AreEqual(OldLegacyNext(LState), LNew.Next, 'seed ' + IntToStr(LSeed) + ' number ' + IntToStr(LStep));
        Inc(LCount);
      end;
      Assert.AreEqual(1000, LCount);
    finally
      LNew.Free;
    end;
  end;
end;

procedure TTestXcomMsvcRandomParity.DovrebbeRipartireDalNuovoSemeCometteSrand;
var
  LGenerator: TXcomLegacyRandom;
  LState: Cardinal;
  LIndex: Integer;
begin
  LGenerator := TXcomLegacyRandom.Create(7);
  try
    for LIndex := 1 to 50 do
      LGenerator.Next;
    LGenerator.Seed(99);
    LState := 99;
    for LIndex := 1 to 100 do
      Assert.AreEqual(OldLegacyNext(LState), LGenerator.Next);
  finally
    LGenerator.Free;
  end;
end;

end.
