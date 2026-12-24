{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the OPL library - TOplMsvcrtNoise on TMsvcRandom  }
{  against a copy of the generator it had before (issue #259): the same bits   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the units of Opl have no shared include file
unit DelphiDoom.Tests.Opl.NoiseParity;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('opl')]
  TTestOplNoiseParity = class
  public
    [Test]
    procedure DovrebbeDareGliStessiBitDelVecchioGeneratore;
    [Test]
    procedure DovrebbePartireDalSemeUno;
  end;

implementation

uses
  DelphiDoom.Opl.Intf, DelphiDoom.Opl.Noise;

type
  /// <summary>TOplMsvcrtNoise before issue #259, copied as it was</summary>
  TOldNoise = record
  strict private
    FSeed: Cardinal;
  public
    constructor Create(ASeed: Cardinal);
    function NextBit: Integer;
  end;

{$Q-}
{$R-}

constructor TOldNoise.Create(ASeed: Cardinal);
begin
  FSeed := ASeed;
end;

function TOldNoise.NextBit: Integer;
begin
  FSeed := FSeed * 214013 + 2531011;
  Result := Integer((FSeed shr 16) and $7FFF) and 1;
end;

{ TTestOplNoiseParity }

procedure TTestOplNoiseParity.DovrebbeDareGliStessiBitDelVecchioGeneratore;
const
  SPECIAL: array[0..5] of Cardinal = (0, 1, $7FFFFFFF, $80000000, $FFFFFFFE, $FFFFFFFF);
var
  LSeedIndex: Integer;
  LSeed: Cardinal;
  LIndex: Integer;
  LOld: TOldNoise;
  LNew: IOplNoiseSource;
  LDifferences: Integer;
begin
  LDifferences := 0;
  RandSeed := 259;
  for LSeedIndex := 0 to 299 do
  begin
    if LSeedIndex <= High(SPECIAL) then
      LSeed := SPECIAL[LSeedIndex]
    else
      LSeed := Cardinal(Random(MaxInt)) * 2 + Cardinal(Random(2));
    LOld := TOldNoise.Create(LSeed);
    LNew := TOplMsvcrtNoise.Create(LSeed);
    for LIndex := 1 to 2000 do
      if LOld.NextBit <> LNew.NextBit then
        Inc(LDifferences);
  end;
  Assert.AreEqual(0, LDifferences);
end;

procedure TTestOplNoiseParity.DovrebbePartireDalSemeUno;
var
  LOld: TOldNoise;
  LNew: IOplNoiseSource;
  LIndex: Integer;
  LDifferences: Integer;
begin
  LOld := TOldNoise.Create(1);
  LNew := TOplMsvcrtNoise.Create;
  LDifferences := 0;
  for LIndex := 1 to 100000 do
    if LOld.NextBit <> LNew.NextBit then
      Inc(LDifferences);
  Assert.AreEqual(0, LDifferences);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestOplNoiseParity);

end.
