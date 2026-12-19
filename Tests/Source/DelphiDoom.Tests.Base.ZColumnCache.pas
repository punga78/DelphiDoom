{******************************************************************************}
{                                                                              }
{  DelphiDoom: characterization of R_CreateZColumnCache (issue #283)           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.ZColumnCache;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Math, DUnitX.TestFramework;

type
  /// <summary>
  ///   Documents the second loop of R_CreateZColumnCache (IdTech1\Base\r_zbuffer.pas). The engine unit cannot be
  ///   linked in a test project (it needs the renderer): the z buffer is a small model and the two loops are
  ///   copied as they are, so the test proves what the loop bounds do, not the call from the lightmap drawers.
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseZColumnCache = class
  strict private
    const
      MaxRow = 15;
    type
      TZItem = record
        Start: Integer;
        Stop: Integer;
        Depth: Cardinal;
        Identifier: Integer;
      end;
      PZItem = ^TZItem;
      TZItems = TArray<TZItem>;
      TCache = array[0..MaxRow] of PZItem;
    var
      FStub: TZItem;
      FColumn: TZItems;
      FSpans: array[0..MaxRow] of TZItems;
    /// <summary>The body of R_CreateZColumnCache; ASpanFirst and ASpanLast are the bounds of its second loop</summary>
    procedure CreateCache(const ADepthMin: Cardinal; const AX, AYl, AYh, ASpanFirst, ASpanLast: Integer;
      var ACache: TCache);
    /// <summary>R_ZBufferAt: the reference that looks at one pixel (no cache)</summary>
    function ZBufferAt(const AX, AY: Integer): PZItem;
    procedure AddSpan(const ARow, AStart, AStop: Integer; const ADepth: Cardinal;
      const AIdentifier: Integer);
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeIgnorareGliSpanSeLaColonnaHaPiuDiUnaRiga;
    [Test]
    procedure DovrebbeLeggereGliSpanSeLaColonnaHaUnaRigaSola;
    [Test]
    procedure DovrebbeDareUnRisultatoDiversoDaZBufferAtQuandoCeUnoSpan;
    [Test]
    procedure LaProposta_DovrebbeDareLoStessoRisultatoDiZBufferAt;
    [Test]
    procedure DovrebbeUsareLeColonneAnchePrimaDelSecondoCiclo;
  end;

implementation

procedure TTestBaseZColumnCache.Setup;
var
  LRow: Integer;
begin
  FStub := Default(TZItem);
  FColumn := nil;
  for LRow := 0 to MaxRow do
    FSpans[LRow] := nil;
end;

procedure TTestBaseZColumnCache.AddSpan(const ARow, AStart, AStop: Integer; const ADepth: Cardinal;
  const AIdentifier: Integer);
var
  LItem: TZItem;
begin
  LItem.Start := AStart;
  LItem.Stop := AStop;
  LItem.Depth := ADepth;
  LItem.Identifier := AIdentifier;
  SetLength(FSpans[ARow], Length(FSpans[ARow]) + 1);
  FSpans[ARow][High(FSpans[ARow])] := LItem;
end;

procedure TTestBaseZColumnCache.CreateCache(const ADepthMin: Cardinal; const AX, AYl, AYh, ASpanFirst,
  ASpanLast: Integer; var ACache: TCache);
var
  LI: Integer;
  LIndex: Integer;
  LItem: PZItem;
begin
  for LI := AYl to AYh do
    ACache[LI] := @FStub;

  for LIndex := 0 to High(FColumn) do
  begin
    LItem := @FColumn[LIndex];
    if LItem.Depth >= ADepthMin then
      if (AYl <= LItem.Stop) and (AYh >= LItem.Start) then
        for LI := Max(AYl, LItem.Start) to Min(AYh, LItem.Stop) do
          if ACache[LI].Depth < LItem.Depth then
            ACache[LI] := LItem;
  end;

  for LI := ASpanFirst to ASpanLast do
    for LIndex := 0 to High(FSpans[LI]) do
    begin
      LItem := @FSpans[LI][LIndex];
      if LItem.Depth >= ADepthMin then
        if (AX >= LItem.Start) and (AX <= LItem.Stop) then
          if ACache[LI].Depth < LItem.Depth then
            ACache[LI] := LItem;
    end;
end;

function TTestBaseZColumnCache.ZBufferAt(const AX, AY: Integer): PZItem;
var
  LIndex: Integer;
  LMaxDepth: Cardinal;
begin
  Result := @FStub;
  LMaxDepth := 0;
  for LIndex := 0 to High(FColumn) do
    if (AY >= FColumn[LIndex].Start) and (AY <= FColumn[LIndex].Stop) and (FColumn[LIndex].Depth > LMaxDepth) then
    begin
      Result := @FColumn[LIndex];
      LMaxDepth := FColumn[LIndex].Depth;
    end;
  for LIndex := 0 to High(FSpans[AY]) do
    if (AX >= FSpans[AY][LIndex].Start) and (AX <= FSpans[AY][LIndex].Stop) and
      (FSpans[AY][LIndex].Depth > LMaxDepth) then
    begin
      Result := @FSpans[AY][LIndex];
      LMaxDepth := FSpans[AY][LIndex].Depth;
    end;
end;

procedure TTestBaseZColumnCache.DovrebbeIgnorareGliSpanSeLaColonnaHaPiuDiUnaRiga;
var
  LCache: TCache;
begin
  AddSpan(5, 0, 10, 100, 7);
  // second loop as it is: for i := yh to yl, with yl = 2 and yh = 8 it does not run
  CreateCache(0, 3, 2, 8, 8, 2, LCache);
  Assert.AreEqual(0, LCache[5].Identifier);
end;

procedure TTestBaseZColumnCache.DovrebbeLeggereGliSpanSeLaColonnaHaUnaRigaSola;
var
  LCache: TCache;
begin
  AddSpan(5, 0, 10, 100, 7);
  // yl = yh = 5: "for i := 5 to 5" runs once
  CreateCache(0, 3, 5, 5, 5, 5, LCache);
  Assert.AreEqual(7, LCache[5].Identifier);
end;

procedure TTestBaseZColumnCache.DovrebbeDareUnRisultatoDiversoDaZBufferAtQuandoCeUnoSpan;
var
  LCache: TCache;
begin
  AddSpan(5, 0, 10, 100, 7);
  CreateCache(0, 3, 2, 8, 8, 2, LCache);
  Assert.AreEqual(7, ZBufferAt(3, 5).Identifier);
  Assert.AreNotEqual(ZBufferAt(3, 5).Identifier, LCache[5].Identifier);
end;

procedure TTestBaseZColumnCache.LaProposta_DovrebbeDareLoStessoRisultatoDiZBufferAt;
var
  LCache: TCache;
  LRow: Integer;
begin
  SetLength(FColumn, 1);
  FColumn[0].Start := 3;
  FColumn[0].Stop := 6;
  FColumn[0].Depth := 50;
  FColumn[0].Identifier := 1;
  AddSpan(5, 0, 10, 100, 7);
  AddSpan(4, 0, 10, 40, 8);
  AddSpan(9, 0, 10, 10, 9);
  CreateCache(0, 3, 2, 8, 2, 8, LCache);
  for LRow := 2 to 8 do
    Assert.AreEqual(ZBufferAt(3, LRow).Identifier, LCache[LRow].Identifier, Format('row %d', [LRow]));
end;

procedure TTestBaseZColumnCache.DovrebbeUsareLeColonneAnchePrimaDelSecondoCiclo;
var
  LCache: TCache;
begin
  SetLength(FColumn, 1);
  FColumn[0].Start := 3;
  FColumn[0].Stop := 6;
  FColumn[0].Depth := 50;
  FColumn[0].Identifier := 1;
  CreateCache(0, 3, 2, 8, 8, 2, LCache);
  Assert.AreEqual(0, LCache[2].Identifier);
  Assert.AreEqual(1, LCache[4].Identifier);
  Assert.AreEqual(0, LCache[7].Identifier);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestBaseZColumnCache);

end.
