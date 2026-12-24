{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the lists of d_delphi                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.Lists;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  /// <summary>The byte, number, pair, float, pointer and text lists</summary>
  [TestFixture]
  [Category('common')]
  TTestCommonLists = class(TObject)
  public
    [Test]
    procedure DovrebbeGestireUnaListaDiByte;
    [Test]
    procedure DovrebbeGestireUnaListaDiNumeri;
    [Test]
    procedure DovrebbeOrdinareESommareINumeri;
    [Test]
    procedure DovrebbeGestireUnaListaDiCoppie;
    [Test]
    procedure DovrebbeTenereSoloGliUltimiElementiSeLimitata;
    [Test]
    procedure DovrebbeNonLimitareConUnLimiteNonPositivo;
    [Test]
    procedure DovrebbeGestireUnaListaDiReali;
    [Test]
    procedure DovrebbeGestireUnaListaDiPuntatori;
    [Test]
    procedure DovrebbeTrovareINumeriNellaListaConHash;
    [Test]
    procedure DovrebbeSapereCheLaListaConHashNonEPiuOrdinata;
    [Test]
    procedure DovrebbeGestireUnaListaDiTesti;
    [Test]
    procedure DovrebbeTroncareUnTestoA255Caratteri;
  end;

implementation

uses
  d_delphi;

const
  MANY = 300;

procedure TTestCommonLists.DovrebbeGestireUnaListaDiByte;
var
  LList: TDByteList;
  LIndex: Integer;
begin
  LList := TDByteList.Create;
  try
    Assert.AreEqual(-1, LList.IndexOf(1));
    for LIndex := 0 to MANY - 1 do
      Assert.AreEqual(LIndex, LList.Add(Byte(LIndex)));
    Assert.AreEqual(MANY, LList.Count);
    Assert.AreEqual(200, Integer(LList[200]));
    Assert.AreEqual(7, LList.IndexOf(7));
    Assert.AreEqual(0, Integer(LList[-1]));
    Assert.AreEqual(0, Integer(LList[MANY]));
    LList[0] := 99;
    Assert.AreEqual(99, Integer(LList.List[0]));
    Assert.IsFalse(LList.Delete(-1));
    Assert.IsFalse(LList.Delete(MANY));
    Assert.IsTrue(LList.Delete(0));
    Assert.AreEqual(MANY - 1, LList.Count);
    Assert.AreEqual(1, Integer(LList[0]));
    LList.FastClear;
    Assert.AreEqual(0, LList.Count);
    Assert.IsNotNull(Pointer(LList.List));
    LList.Clear;
    Assert.IsNull(Pointer(LList.List));
  finally
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeGestireUnaListaDiNumeri;
var
  LList, LOther: TDNumberList;
  LIndex: Integer;
begin
  LList := TDNumberList.Create;
  LOther := TDNumberList.Create;
  try
    for LIndex := 0 to MANY - 1 do
      LList.Add(LIndex * 10);
    Assert.AreEqual(MANY, LList.Count);
    Assert.AreEqual(20, LList.IndexOf(200));
    Assert.AreEqual(-1, LList.IndexOf(5));
    Assert.AreEqual(0, LList[-1]);
    Assert.AreEqual(0, LList[MANY]);
    LList[1] := -1;
    Assert.AreEqual(-1, LList.List[1]);
    LOther.Add(LList);
    Assert.AreEqual(MANY, LOther.Count);
    Assert.IsFalse(LList.Delete(-1));
    Assert.IsFalse(LList.Delete(MANY));
    Assert.IsTrue(LList.Delete(1));
    Assert.AreEqual(20, LList[1]);
    LList.FastClear;
    Assert.AreEqual(0, LList.Count);
    LList.Clear;
    Assert.IsNull(Pointer(LList.List));
  finally
    LOther.Free;
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeOrdinareESommareINumeri;
var
  LList: TDNumberList;
begin
  LList := TDNumberList.Create;
  try
    Assert.AreEqual(0, LList.Sum);
    LList.Sort;
    LList.Add(3);
    LList.Add(-1);
    LList.Add(2);
    LList.Sort;
    Assert.AreEqual(-1, LList[0]);
    Assert.AreEqual(3, LList[2]);
    Assert.AreEqual(4, LList.Sum);
  finally
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeGestireUnaListaDiCoppie;
var
  LList, LOther: T2DNumberList;
  LIndex: Integer;
  LPair: twointeger_t;
begin
  LList := T2DNumberList.Create;
  LOther := T2DNumberList.Create;
  try
    for LIndex := 0 to MANY - 1 do
      LList.Add(LIndex, -LIndex);
    Assert.AreEqual(MANY, LList.Count);
    Assert.AreEqual(5, LList.IndexOf(5, -5));
    Assert.AreEqual(-1, LList.IndexOf(5, 5));
    Assert.AreEqual(0, LList[-1].num1);
    Assert.AreEqual(0, LList[MANY].num2);
    LPair.num1 := 7;
    LPair.num2 := 8;
    LList[0] := LPair;
    Assert.AreEqual(8, LList.List[0].num2);
    Assert.AreEqual(MANY, LList.Add(LPair));
    LOther.Add(LList);
    Assert.AreEqual(MANY + 1, LOther.Count);
    Assert.IsFalse(LList.Delete(-1));
    Assert.IsFalse(LList.Delete(MANY + 1));
    Assert.IsTrue(LList.Delete(0));
    Assert.AreEqual(1, LList[0].num1);
    LList.FastClear;
    Assert.AreEqual(0, LList.Count);
    LList.Clear;
    Assert.IsNull(Pointer(LList.List));
  finally
    LOther.Free;
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeTenereSoloGliUltimiElementiSeLimitata;
var
  LList: TDLimitNumberList;
  LIndex: Integer;
begin
  LList := TDLimitNumberList.CreateLimited(3);
  try
    for LIndex := 1 to 5 do
      LList.Add(LIndex);
    Assert.AreEqual(3, LList.Count);
    Assert.AreEqual(3, LList[0]);
    Assert.AreEqual(5, LList[2]);
    Assert.AreEqual(2, LList.Add(6));
  finally
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeNonLimitareConUnLimiteNonPositivo;
var
  LList: TDLimitNumberList;
  LUnlimited: TDLimitNumberList;
begin
  LList := TDLimitNumberList.CreateLimited(0);
  LUnlimited := TDLimitNumberList.Create;
  try
    LList.Add(1);
    LList.Add(2);
    Assert.AreEqual(2, LList.Count);
    Assert.AreEqual(1, LList[0]);
    LUnlimited.Add(1);
    LUnlimited.Add(2);
    Assert.AreEqual(2, LUnlimited.Count);
  finally
    LUnlimited.Free;
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeGestireUnaListaDiReali;
var
  LList, LOther: TDFloatList;
begin
  LList := TDFloatList.Create;
  LOther := TDFloatList.Create;
  try
    Assert.AreEqual(0.0, Double(LList.Sum), 0.0001);
    LList.Add(2.5);
    LList.Add(-1);
    LList.Add(4);
    Assert.AreEqual(5.5, Double(LList.Sum), 0.0001);
    Assert.AreEqual(1, LList.IndexOf(-1));
    Assert.AreEqual(-1, LList.IndexOf(9));
    LList.Sort;
    Assert.AreEqual(-1.0, Double(LList[0]), 0.0001);
    Assert.AreEqual(4.0, Double(LList.List[2]), 0.0001);
    Assert.AreEqual(0.0, Double(LList[-1]), 0.0001);
    Assert.AreEqual(0.0, Double(LList[3]), 0.0001);
    LList[0] := 1;
    LOther.Add(LList);
    Assert.AreEqual(3, LOther.Count);
    Assert.IsFalse(LList.Delete(-1));
    Assert.IsFalse(LList.Delete(3));
    Assert.IsTrue(LList.Delete(0));
    Assert.AreEqual(2, LList.Count);
    Assert.AreEqual(2.5, Double(LList[0]), 0.0001);
    LList.Clear;
    Assert.AreEqual(0, LList.Count);
  finally
    LOther.Free;
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeGestireUnaListaDiPuntatori;
var
  LList, LOther: TDPointerList;
  LValues: array[0..MANY - 1] of Integer;
  LIndex: Integer;
begin
  LList := TDPointerList.Create;
  LOther := TDPointerList.Create;
  try
    for LIndex := 0 to MANY - 1 do
      LList.Add(@LValues[LIndex]);
    Assert.AreEqual(MANY, LList.Count);
    Assert.AreEqual(9, LList.IndexOf(@LValues[9]));
    Assert.AreEqual(-1, LList.IndexOf(Self));
    Assert.IsNull(LList[-1]);
    Assert.IsNull(LList[MANY]);
    LList[0] := nil;
    Assert.IsNull(LList.List[0]);
    LOther.Add(LList);
    Assert.AreEqual(MANY, LOther.Count);
    Assert.IsFalse(LList.Delete(-1));
    Assert.IsFalse(LList.Delete(MANY));
    Assert.IsTrue(LList.Delete(0));
    Assert.IsTrue(LList[0] = @LValues[1]);
    LList.FastClear;
    Assert.AreEqual(0, LList.Count);
    LList.Clear;
    Assert.IsNull(Pointer(LList.List));
  finally
    LOther.Free;
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeTrovareINumeriNellaListaConHash;
var
  LList: TDHashNumberList;
begin
  LList := TDHashNumberList.Create;
  try
    Assert.IsTrue(LList.sorted);
    Assert.AreEqual(-1, LList.IndexOf(3));
    // NLHASHSIZE + 1 cade nello stesso secchio di 1: la ricerca deve comunque trovarli entrambi
    LList.Add(1);
    LList.Add(5);
    LList.Add(NLHASHSIZE + 1);
    Assert.IsTrue(LList.sorted);
    Assert.AreEqual(0, LList.IndexOf(1));
    Assert.AreEqual(2, LList.IndexOf(NLHASHSIZE + 1));
    Assert.AreEqual(1, LList.IndexOf(5));
    Assert.AreEqual(-1, LList.IndexOf(3));
    Assert.AreEqual(-1, LList.IndexOf(100000));
    LList.Add(2);
    Assert.IsFalse(LList.sorted);
    Assert.AreEqual(0, LList.IndexOf(1));
    Assert.AreEqual(-1, LList.IndexOf(3));
    LList.Sort;
    Assert.IsTrue(LList.sorted);
    Assert.AreEqual(1, LList.IndexOf(2));
    LList.Sort;
    Assert.AreEqual(3, LList.IndexOf(NLHASHSIZE + 1));
  finally
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeSapereCheLaListaConHashNonEPiuOrdinata;
var
  LList: TDHashNumberList;
begin
  LList := TDHashNumberList.Create;
  try
    LList.Add(1);
    LList.Add(5);
    LList.Add(3);
    Assert.IsFalse(LList.sorted);
    LList.Sort;
    Assert.AreEqual(3, LList[1]);
    // anche una scrittura in mezzo alla lista la disordina
    LList[0] := 4;
    Assert.IsFalse(LList.sorted);
    LList.Sort;
    Assert.IsTrue(LList.sorted);
    LList[1] := 9;
    Assert.IsFalse(LList.sorted);
  finally
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeGestireUnaListaDiTesti;
var
  LList, LOther: TDTextList;
begin
  LList := TDTextList.Create;
  LOther := TDTextList.Create;
  try
    LList.Add('a');
    LList.Add('B');
    LList.Add('c');
    Assert.AreEqual(3, LList.Count);
    Assert.AreEqual(1, LList.IndexOf('B'));
    Assert.AreEqual(-1, LList.IndexOf('b'));
    Assert.AreEqual('', LList[-1]);
    Assert.AreEqual('', LList[3]);
    LList[0] := 'z';
    LOther.Add(LList);
    Assert.AreEqual('z', LOther[0]);
    Assert.IsFalse(LList.Delete(-1));
    Assert.IsFalse(LList.Delete(3));
    Assert.IsTrue(LList.Delete(1));
    Assert.AreEqual('c', LList[1]);
    Assert.AreEqual(2, LList.Count);
    LList.Clear;
    Assert.AreEqual(0, LList.Count);
  finally
    LOther.Free;
    LList.Free;
  end;
end;

procedure TTestCommonLists.DovrebbeTroncareUnTestoA255Caratteri;
var
  LList: TDTextList;
begin
  LList := TDTextList.Create;
  try
    LList.Add(StringOfChar('q', 300));
    Assert.AreEqual(255, Length(LList[0]));
  finally
    LList.Free;
  end;
end;

end.
