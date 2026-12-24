{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the renderer library - the sorting of the sprites      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Renderer.SpriteSorters;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Renderer.Types, DelphiDoom.Renderer.Intf;

type
  [TestFixture]
  [Category('renderer')]
  TTestRendererSpriteSorters = class(TObject)
  private
    FSelection: IRendererSpriteSorter;
    FQuick: IRendererSpriteSorter;
    FMerge: IRendererSpriteSorter;
    FRadix: IRendererSpriteSorter;
    FPolicy: IRendererSpriteSortPolicy;
    function RandomItems(ACount, AMaxKey: Integer): TArray<TRendererSortItem>;
    procedure CheckSame(const AOld, ANew: TArray<TRendererSortItem>);
    procedure CheckOrdered(const AItems: TArray<TRendererSortItem>);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeOrdinareConLaSelezione;
    [Test]
    procedure DovrebbeOrdinareConIlQuickSort;
    [Test]
    procedure DovrebbeOrdinareConIlMergeSort;
    [Test]
    procedure DovrebbeOrdinareConIlRadixSort;
    [Test]
    procedure DovrebbeUsareLaScalaCorrettaPerOgniOrdinatore;
    [Test]
    procedure DovrebbeScegliereLOrdinatorePerIlNumeroDiSprite;
    [Test]
    procedure DovrebbeFallireSeMancaUnOrdinatore;
    [Test]
    procedure DovrebbeFareComeIlVecchioSelectionSort;
    [Test]
    procedure DovrebbeFareComeIlVecchioQuickSort;
    [Test]
    procedure DovrebbeFareComeIlVecchioMergeSort;
    /// <summary>
    ///   Parity: the old radix sort, copied here as it was, in the case of two passes (keys
    ///   below 2^22) and of three, with many equal keys (the order of equal ones matters)
    /// </summary>
    [Test]
    procedure DovrebbeFareComeIlVecchioRadixSort;
  end;

implementation

uses
  DelphiDoom.Renderer.Factory, DelphiDoom.Renderer.SpriteSortPolicy;

// the old radix sort counted with wrapping numbers
{$Q-}
{$R-}

{ TTestRendererSpriteSorters }

procedure TTestRendererSpriteSorters.Setup;
begin
  FSelection := TRendererFactory.CreateSelectionSorter;
  FQuick := TRendererFactory.CreateQuickSorter;
  FMerge := TRendererFactory.CreateMergeSorter;
  FRadix := TRendererFactory.CreateRadixSorter;
  FPolicy := TRendererFactory.CreateSpriteSortPolicy;
end;

procedure TTestRendererSpriteSorters.TearDown;
begin
  FPolicy := nil;
  FRadix := nil;
  FMerge := nil;
  FQuick := nil;
  FSelection := nil;
end;

function TTestRendererSpriteSorters.RandomItems(ACount, AMaxKey: Integer): TArray<TRendererSortItem>;
var
  LIndex: Integer;
begin
  SetLength(Result, ACount);
  for LIndex := 0 to ACount - 1 do
  begin
    Result[LIndex].Key := Random(AMaxKey);
    // the number of the sprite: it tells which of the equal ones came first
    Result[LIndex].Item := Pointer(LIndex + 1);
  end;
end;

procedure TTestRendererSpriteSorters.CheckSame(const AOld, ANew: TArray<TRendererSortItem>);
var
  LIndex: Integer;
begin
  Assert.AreEqual<Integer>(Length(AOld), Length(ANew));
  for LIndex := 0 to High(AOld) do
  begin
    Assert.AreEqual(AOld[LIndex].Key, ANew[LIndex].Key);
    Assert.AreEqual<NativeInt>(NativeInt(AOld[LIndex].Item), NativeInt(ANew[LIndex].Item));
  end;
end;

procedure TTestRendererSpriteSorters.CheckOrdered(const AItems: TArray<TRendererSortItem>);
var
  LIndex: Integer;
begin
  for LIndex := 1 to High(AItems) do
    Assert.IsTrue(AItems[LIndex - 1].Key <= AItems[LIndex].Key);
end;

procedure TTestRendererSpriteSorters.DovrebbeOrdinareConLaSelezione;
var
  LItems: TArray<TRendererSortItem>;
begin
  RandSeed := 1;
  LItems := RandomItems(30, 100);
  FSelection.Sort(@LItems[0], Length(LItems));
  CheckOrdered(LItems);
end;

procedure TTestRendererSpriteSorters.DovrebbeOrdinareConIlQuickSort;
var
  LItems: TArray<TRendererSortItem>;
begin
  RandSeed := 2;
  LItems := RandomItems(400, 1000);
  FQuick.Sort(@LItems[0], Length(LItems));
  CheckOrdered(LItems);
end;

procedure TTestRendererSpriteSorters.DovrebbeOrdinareConIlMergeSort;
var
  LItems: TArray<TRendererSortItem>;
begin
  RandSeed := 3;
  LItems := RandomItems(900, 1000);
  FMerge.Sort(@LItems[0], Length(LItems));
  CheckOrdered(LItems);
end;

procedure TTestRendererSpriteSorters.DovrebbeOrdinareConIlRadixSort;
var
  LItems: TArray<TRendererSortItem>;
begin
  RandSeed := 4;
  LItems := RandomItems(3000, MaxInt);
  FRadix.Sort(@LItems[0], Length(LItems));
  CheckOrdered(LItems);
end;

procedure TTestRendererSpriteSorters.DovrebbeUsareLaScalaCorrettaPerOgniOrdinatore;
begin
  // the merge sort of the old code ignored the "dropped" adjustment
  Assert.IsTrue(FSelection.UsesDroppedAdjustment);
  Assert.IsTrue(FQuick.UsesDroppedAdjustment);
  Assert.IsFalse(FMerge.UsesDroppedAdjustment);
  Assert.IsTrue(FRadix.UsesDroppedAdjustment);
end;

procedure TTestRendererSpriteSorters.DovrebbeScegliereLOrdinatorePerIlNumeroDiSprite;
begin
  Assert.IsTrue(FPolicy.Select(0) = FPolicy.Select(32));
  Assert.IsFalse(FPolicy.Select(32) = FPolicy.Select(33));
  Assert.IsTrue(FPolicy.Select(33) = FPolicy.Select(512));
  Assert.IsFalse(FPolicy.Select(512) = FPolicy.Select(513));
  Assert.IsTrue(FPolicy.Select(513) = FPolicy.Select(1024));
  Assert.IsFalse(FPolicy.Select(1024) = FPolicy.Select(1025));
  // the four are different sorters
  Assert.IsFalse(FPolicy.Select(10) = FPolicy.Select(100));
  Assert.IsFalse(FPolicy.Select(100) = FPolicy.Select(600));
  Assert.IsFalse(FPolicy.Select(600) = FPolicy.Select(2000));
  Assert.IsFalse(FPolicy.Select(10).UsesDroppedAdjustment = FPolicy.Select(600).UsesDroppedAdjustment);
end;

procedure TTestRendererSpriteSorters.DovrebbeFallireSeMancaUnOrdinatore;
begin
  Assert.WillRaise(
    procedure
    begin
      TRendererSpriteSortPolicy.Create(FSelection, FQuick, nil, FRadix);
    end, EArgumentNilException);
end;

procedure TTestRendererSpriteSorters.DovrebbeFareComeIlVecchioSelectionSort;
var
  LRound: Integer;
  LNew, LOld: TArray<TRendererSortItem>;
  LI, LJ: Integer;
  LT: TRendererSortItem;
begin
  RandSeed := 10;
  for LRound := 1 to 200 do
  begin
    LNew := RandomItems(2 + Random(40), 1 + Random(30));
    LOld := Copy(LNew);
    // the old procedure
    for LI := 0 to Length(LOld) - 2 do
      for LJ := Length(LOld) - 1 downto LI + 1 do
        if LOld[LI].Key > LOld[LJ].Key then
        begin
          LT := LOld[LI];
          LOld[LI] := LOld[LJ];
          LOld[LJ] := LT;
        end;
    FSelection.Sort(@LNew[0], Length(LNew));
    CheckSame(LOld, LNew);
  end;
end;

procedure TTestRendererSpriteSorters.DovrebbeFareComeIlVecchioQuickSort;
var
  LRound: Integer;
  LNew, LOld: TArray<TRendererSortItem>;

  procedure QSortOld(AL, AR: Integer);
  var
    LI, LJ: Integer;
    LT: TRendererSortItem;
    LScale: Integer;
  begin
    repeat
      LI := AL;
      LJ := AR;
      LScale := LOld[(AL + AR) shr 1].Key;
      repeat
        while LOld[LI].Key < LScale do
          Inc(LI);
        while LOld[LJ].Key > LScale do
          Dec(LJ);
        if LI <= LJ then
        begin
          LT := LOld[LI];
          LOld[LI] := LOld[LJ];
          LOld[LJ] := LT;
          Inc(LI);
          Dec(LJ);
        end;
      until LI > LJ;
      if AL < LJ then
        QSortOld(AL, LJ);
      AL := LI;
    until LI >= AR;
  end;

begin
  RandSeed := 11;
  for LRound := 1 to 200 do
  begin
    LNew := RandomItems(2 + Random(700), 1 + Random(200));
    LOld := Copy(LNew);
    QSortOld(0, Length(LOld) - 1);
    FQuick.Sort(@LNew[0], Length(LNew));
    CheckSame(LOld, LNew);
  end;
end;

procedure TTestRendererSpriteSorters.DovrebbeFareComeIlVecchioMergeSort;
var
  LRound: Integer;
  LNew, LOld: TArray<TRendererSortItem>;
  LTemp: TArray<TRendererSortItem>;

  procedure InsertionOld(AFirst, ALast: Integer);
  var
    LI, LJ: Integer;
    LT: TRendererSortItem;
  begin
    for LI := AFirst + 1 to ALast do
    begin
      LT := LOld[LI];
      LJ := LI;
      while (LJ > AFirst) and (LT.Key < LOld[LJ - 1].Key) do
      begin
        LOld[LJ] := LOld[LJ - 1];
        Dec(LJ);
      end;
      LOld[LJ] := LT;
    end;
  end;

  procedure MergeOld(AFirst, ALast: Integer);
  const
    MIN_LIST_SIZE = 16;
  var
    LMid, LI, LJ, LToInx, LFirstCount: Integer;
  begin
    LMid := (AFirst + ALast) div 2;
    if AFirst < LMid then
    begin
      if LMid - AFirst <= MIN_LIST_SIZE then
        InsertionOld(AFirst, LMid)
      else
        MergeOld(AFirst, LMid);
    end;
    if (LMid + 1) < ALast then
    begin
      if (ALast - LMid - 1) <= MIN_LIST_SIZE then
        InsertionOld(Succ(LMid), ALast)
      else
        MergeOld(Succ(LMid), ALast);
    end;
    LFirstCount := LMid - AFirst + 1;
    Move(LOld[AFirst], LTemp[0], LFirstCount * SizeOf(TRendererSortItem));
    LI := 0;
    LJ := LMid + 1;
    LToInx := AFirst;
    while (LI < LFirstCount) and (LJ <= ALast) do
    begin
      if LTemp[LI].Key <= LOld[LJ].Key then
      begin
        LOld[LToInx] := LTemp[LI];
        Inc(LI);
      end
      else
      begin
        LOld[LToInx] := LOld[LJ];
        Inc(LJ);
      end;
      Inc(LToInx);
    end;
    if LI < LFirstCount then
      Move(LTemp[LI], LOld[LToInx], (LFirstCount - LI) * SizeOf(TRendererSortItem));
  end;

begin
  RandSeed := 12;
  for LRound := 1 to 100 do
  begin
    LNew := RandomItems(2 + Random(1500), 1 + Random(300));
    LOld := Copy(LNew);
    SetLength(LTemp, Length(LOld) div 2 + 1);
    MergeOld(0, Length(LOld) - 1);
    FMerge.Sort(@LNew[0], Length(LNew));
    CheckSame(LOld, LNew);
  end;
end;

procedure TTestRendererSpriteSorters.DovrebbeFareComeIlVecchioRadixSort;
const
  RADIX_BASE = 2048;
  RADIX_MASK = RADIX_BASE - 1;
var
  LRound: Integer;
  LNew, LOld, LBuf1, LBuf2: TArray<TRendererSortItem>;
  LIndexBuf: array[0..5 * RADIX_BASE div 2 - 1] of Integer;
  LI, LJ, LN1, LN2, LN3, LTot, LCount: Integer;
  LIdx1, LIdx2, LIdx3: PIntegerArray;
  LPi: PInteger;
  LScale: Cardinal;
  LMaxKey: Integer;
begin
  RandSeed := 13;
  for LRound := 1 to 60 do
  begin
    // alternate the keys that need two passes and the ones that need three
    if LRound mod 2 = 0 then
      LMaxKey := 1 + Random(1 shl 22)
    else
      LMaxKey := MaxInt;
    if LRound mod 3 = 0 then
      LMaxKey := 1 + Random(50);
    LNew := RandomItems(2 + Random(3000), LMaxKey);
    LOld := Copy(LNew);
    LCount := Length(LOld);
    SetLength(LBuf1, LCount);
    SetLength(LBuf2, LCount);

    // the old procedure
    LIdx1 := @LIndexBuf;
    LIdx2 := @LIdx1[RADIX_BASE];
    LIdx3 := @LIdx2[RADIX_BASE];
    FillChar(LIdx1^, 5 * RADIX_BASE * SizeOf(Integer) div 2, 0);
    for LI := 0 to LCount - 1 do
    begin
      LScale := Cardinal(LOld[LI].Key);
      Inc(LIdx1[LScale and RADIX_MASK]);
      Inc(LIdx2[(LScale shr 11) and RADIX_MASK]);
      Inc(LIdx3[LScale shr 22]);
    end;
    if LIdx3[0] = LCount then
    begin
      LN1 := 0;
      LN2 := 0;
      for LJ := 0 to RADIX_BASE - 1 do
      begin
        LPi := @LIdx1[LJ];
        LTot := LPi^ + LN1;
        LPi^ := LN1 - 1;
        LN1 := LTot;
        Inc(LPi, RADIX_BASE);
        LTot := LPi^ + LN2;
        LPi^ := LN2 - 1;
        LN2 := LTot;
      end;
      for LI := 0 to LCount - 1 do
      begin
        LPi := @LIdx1[Cardinal(LOld[LI].Key) and RADIX_MASK];
        Inc(LPi^);
        LBuf1[LPi^] := LOld[LI];
      end;
      for LI := 0 to LCount - 1 do
      begin
        LPi := @LIdx2[(Cardinal(LBuf1[LI].Key) shr 11) and RADIX_MASK];
        Inc(LPi^);
        LOld[LPi^] := LBuf1[LI];
      end;
    end
    else
    begin
      LN1 := 0;
      LN2 := 0;
      LN3 := 0;
      for LJ := 0 to RADIX_BASE div 2 - 1 do
      begin
        LPi := @LIdx1[LJ];
        LTot := LPi^ + LN1;
        LPi^ := LN1 - 1;
        LN1 := LTot;
        Inc(LPi, RADIX_BASE);
        LTot := LPi^ + LN2;
        LPi^ := LN2 - 1;
        LN2 := LTot;
        Inc(LPi, RADIX_BASE);
        LTot := LPi^ + LN3;
        LPi^ := LN3 - 1;
        LN3 := LTot;
      end;
      for LJ := RADIX_BASE div 2 to RADIX_BASE - 1 do
      begin
        LPi := @LIdx1[LJ];
        LTot := LPi^ + LN1;
        LPi^ := LN1 - 1;
        LN1 := LTot;
        Inc(LPi, RADIX_BASE);
        LTot := LPi^ + LN2;
        LPi^ := LN2 - 1;
        LN2 := LTot;
      end;
      for LI := 0 to LCount - 1 do
      begin
        LPi := @LIdx1[Cardinal(LOld[LI].Key) and RADIX_MASK];
        Inc(LPi^);
        LBuf1[LPi^] := LOld[LI];
      end;
      for LI := 0 to LCount - 1 do
      begin
        LPi := @LIdx2[(Cardinal(LBuf1[LI].Key) shr 11) and RADIX_MASK];
        Inc(LPi^);
        LBuf2[LPi^] := LBuf1[LI];
      end;
      for LI := 0 to LCount - 1 do
      begin
        LPi := @LIdx3[Cardinal(LBuf2[LI].Key) shr 22];
        Inc(LPi^);
        LOld[LPi^] := LBuf2[LI];
      end;
    end;

    FRadix.Sort(@LNew[0], Length(LNew));
    CheckSame(LOld, LNew);
  end;
end;

end.
