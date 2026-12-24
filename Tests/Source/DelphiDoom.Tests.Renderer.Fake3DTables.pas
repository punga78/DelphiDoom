{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the renderer library - the tables of the fake 3D view  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Renderer.Fake3DTables;

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  /// <summary>
  ///   TRendererFake3DAnglesExact and TRendererFake3DTables (issue #40). At 32 bit each result is compared with
  ///   the old code of r_fake3d.pas computed by the FPU (copied here); the fingerprint of the results is a
  ///   constant and at 64 bit, where the renderer calls the classes, the same fingerprint must come out
  /// </summary>
  [TestFixture]
  [Category('renderer')]
  TTestRendererFake3DTables = class(TObject)
  public
    [Test]
    procedure DovrebbeDareGliAngoliDellaVistaComeLaFpu;
    [Test]
    procedure DovrebbeDareLeRigheDellaVistaComeLaFpu;
    [Test]
    procedure DovrebbeDareGliSpigoliDellaVistaComeLaFpu;
  end;

implementation

uses
  System.Math, DelphiDoom.Renderer.Intf, DelphiDoom.Renderer.Fake3DAngles,
  DelphiDoom.Renderer.Fake3DAnglesExact, DelphiDoom.Renderer.Fake3DTables,
  DelphiDoom.Tests.MathCore.Fingerprint;

const
  MIN_LOOK = 16 * -110;
  MAX_LOOK = 16 * 90;
  FRACUNIT = 65536;
  LOOK_DIRECTIONS: array[0..13] of Integer = (-1760, -1500, -1000, -500, -97, -16, -1, 1, 3, 16, 100, 500, 1000, 1440);
  WIDTHS: array[0..5] of Integer = (320, 640, 800, 1024, 1280, 1920);
  HEIGHTS: array[0..7] of Integer = (200, 240, 320, 400, 480, 600, 768, 1080);

var
  GCosines: TArray<Double>;

function CosineOf(ALookDirection: Integer): Double;
begin
  if Length(GCosines) = 0 then
    GCosines := TRendererFake3DAnglesExact.Cosines(MIN_LOOK, MAX_LOOK);
  Result := GCosines[ALookDirection - MIN_LOOK];
end;

{$IFDEF CPUX86}
// the expressions of R_ComputeFake3DTables of r_fake3d.pas, with the same types
procedure LegacyRows(AL: Integer; AC: Double; AViewheight: Integer; var AYlookup: TArray<Integer>);
var
  LBuffer: array of Double;
  LBuffer2: array of Double;
  LC1, LC2: Double;
  LC1frac: Double;
  LInvc2: Double;
  LR: Double;
  LI: Integer;
begin
  SetLength(LBuffer, AViewheight);
  SetLength(LBuffer2, AViewheight);
  SetLength(AYlookup, AViewheight);
  LC1 := 2 * (AC - 1);
  LC2 := 2 - AC;
  LInvc2 := 1 / LC2;
  LC1frac := LC1 / AViewheight;
  LBuffer[0] := 0;
  for LI := 1 to AViewheight - 1 do
    LBuffer[LI] := LBuffer[LI - 1] + LI * LC1frac;
  for LI := 0 to AViewheight - 1 do
    LBuffer2[LI] := LBuffer[LI] + LI * LC2;
  LR := Sqrt(3);
  if AL >= 0 then
    for LI := 0 to AViewheight - 1 do
      AYlookup[LI] := Round(LInvc2 * (LI + LR * (LBuffer2[LI] - LI)));
  if AL < 0 then
    for LI := 0 to AViewheight - 1 do
      AYlookup[LI] := Round(LInvc2 * (LI - LR * (LBuffer2[LI] - LI)));
end;

procedure LegacyEdges(AL, AMaxbuffer: Integer; AAspect: Double; AViewwidth, AViewheight, AViewheightdiff,
  AViewheightrest: Integer; var ALefttop, ARighttop, ALeftbottom, ARightbottom: Integer;
  var ALeft, ARight, AFracstep: TArray<Integer>);
var
  LR: Double;
  LLeftstep, LRightstep: Double;
  LCorrection: Double;
  LI, LJ: Integer;
begin
  if AL >= 0 then
  begin
    ALefttop := 0;
    ARighttop := AViewwidth - 1;
    LR := AViewwidth / AAspect;
    ALeftbottom := Round(AViewwidth - LR);
    ARightbottom := AViewwidth - ALeftbottom - 1;
    LLeftstep := ALeftbottom - ALefttop;
    LRightstep := ARightbottom - ARighttop;
    LR := FRACUNIT / AViewwidth;
    for LI := 0 to AViewheightdiff do
    begin
      LCorrection := AL / AMaxbuffer * Sin(LI / (AViewheight + AViewheightrest)) * AViewheight / 10;
      ALeft[LI] := Round(ALefttop + LLeftstep * LI / AViewheightdiff - LCorrection);
      if ALeft[LI] < 0 then
        ALeft[LI] := 0;
      ARight[LI] := Round(ARighttop + LRightstep * LI / AViewheightdiff + LCorrection);
      if ARight[LI] >= AViewwidth then
        ARight[LI] := AViewwidth - 1;
      AFracstep[LI] := Round((ARight[LI] - ALeft[LI]) * LR);
    end;
  end
  else
  begin
    LR := AViewwidth / AAspect;
    ALefttop := Round(AViewwidth - LR);
    ARighttop := AViewwidth - ALefttop - 1;
    ALeftbottom := 0;
    ARightbottom := AViewwidth - 1;
    LLeftstep := ALeftbottom - ALefttop;
    LRightstep := ARightbottom - ARighttop;
    LR := FRACUNIT / AViewwidth;
    for LI := 0 to AViewheightdiff - 1 do
    begin
      LJ := LI + AViewheightrest;
      ALeft[LJ] := Round(ALefttop + LLeftstep * LI / AViewheightdiff);
      if ALeft[LJ] < 0 then
        ALeft[LJ] := 0;
      ARight[LJ] := Round(ARighttop + LRightstep * LI / AViewheightdiff);
      if ARight[LJ] >= AViewwidth then
        ARight[LJ] := AViewwidth - 1;
      AFracstep[LJ] := Round((ARight[LJ] - ALeft[LJ]) * LR);
    end;
  end;
end;
{$ENDIF}

// what R_ComputeFake3DTables does with the rows between the two floating point parts
procedure ClampRows(AL, AViewHeight: Integer; var ARows: TArray<Integer>; out AViewHeightDiff, AViewHeightRest: Integer);
var
  LIndex, LDelta: Integer;
begin
  if AL < 0 then
  begin
    LDelta := AViewHeight - ARows[AViewHeight - 1] + 1;
    for LIndex := 0 to AViewHeight - 1 do
      ARows[LIndex] := ARows[LIndex] + LDelta;
  end;
  for LIndex := 0 to AViewHeight - 1 do
    if ARows[LIndex] < 0 then
      ARows[LIndex] := 0
    else if ARows[LIndex] >= AViewHeight then
      ARows[LIndex] := AViewHeight - 1;
  AViewHeightDiff := ARows[AViewHeight - 1] - ARows[0] + 1;
  if AViewHeightDiff >= AViewHeight then
    AViewHeightDiff := AViewHeight - 1;
  AViewHeightRest := AViewHeight - AViewHeightDiff;
end;

{ TTestRendererFake3DTables }

procedure TTestRendererFake3DTables.DovrebbeDareGliAngoliDellaVistaComeLaFpu;
var
  LFingerprint: TFingerprint;
  LExact: TArray<Double>;
  LIndex: Integer;
{$IFDEF CPUX86}
  LNative: TArray<Double>;
  LAngles: IRendererFake3DAngles;
  LDifferent: Integer;
{$ENDIF}
begin
  LExact := TRendererFake3DAnglesExact.Cosines(MIN_LOOK, MAX_LOOK);
  Assert.AreEqual<Integer>(MAX_LOOK - MIN_LOOK + 1, Length(LExact));
  LFingerprint := TFingerprint.Create;
  try
{$IFDEF CPUX86}
    LAngles := TRendererFake3DAngles.Create;
    LNative := LAngles.Cosines(MIN_LOOK, MAX_LOOK);
    LDifferent := 0;
    for LIndex := 0 to High(LExact) do
    begin
      if PUInt64(@LExact[LIndex])^ <> PUInt64(@LNative[LIndex])^ then
        Inc(LDifferent);
      Assert.AreEqual(LNative[LIndex], LExact[LIndex], 1E-15, Format('index %d', [LIndex]));
    end;
    // fcos is not correctly rounded: the last bit of a Double may differ, rarely
    Assert.IsTrue(LDifferent <= 10, Format('%d Doubles differ from the FPU', [LDifferent]));
{$ENDIF}
    for LIndex := 0 to High(LExact) do
      LFingerprint.AddDouble(LExact[LIndex]);
    Assert.AreEqual('45195B3E18602277/3201', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestRendererFake3DTables.DovrebbeDareLeRigheDellaVistaComeLaFpu;
var
  LFingerprint: TFingerprint;
  LDirection, LHeight, LIndex: Integer;
  LRows: TArray<Integer>;
{$IFDEF CPUX86}
  LLegacy: TArray<Integer>;
{$ENDIF}
begin
  LFingerprint := TFingerprint.Create;
  try
    for LDirection in LOOK_DIRECTIONS do
      for LHeight in HEIGHTS do
      begin
        SetLength(LRows, LHeight);
        TRendererFake3DTables.RowLookup(LDirection, CosineOf(LDirection), LHeight, @LRows[0]);
{$IFDEF CPUX86}
        LegacyRows(LDirection, CosineOf(LDirection), LHeight, LLegacy);
        for LIndex := 0 to LHeight - 1 do
          Assert.AreEqual(LLegacy[LIndex], LRows[LIndex], Format('look %d height %d row %d', [LDirection, LHeight, LIndex]));
{$ENDIF}
        for LIndex := 0 to LHeight - 1 do
          LFingerprint.AddInteger(LRows[LIndex]);
      end;
    Assert.AreEqual('9DDD949E9D4C90BE/57232', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

procedure TTestRendererFake3DTables.DovrebbeDareGliSpigoliDellaVistaComeLaFpu;
var
  LFingerprint: TFingerprint;
  LDirection, LHeight, LWidth, LIndex: Integer;
  LRows, LLeft, LRight, LStep: TArray<Integer>;
  LViewHeightDiff, LViewHeightRest: Integer;
  LAspect: Double;
  LLeftTop, LRightTop, LLeftBottom, LRightBottom: Integer;
{$IFDEF CPUX86}
  LLeftL, LRightL, LStepL: TArray<Integer>;
  LLeftTopL, LRightTopL, LLeftBottomL, LRightBottomL: Integer;
{$ENDIF}
begin
  LFingerprint := TFingerprint.Create;
  try
    for LDirection in LOOK_DIRECTIONS do
      for LHeight in HEIGHTS do
        for LWidth in WIDTHS do
        begin
          if (LHeight * 2 > LWidth * 2) and (LWidth < 640) then
            Continue;
          SetLength(LRows, LHeight);
          TRendererFake3DTables.RowLookup(LDirection, CosineOf(LDirection), LHeight, @LRows[0]);
          ClampRows(LDirection, LHeight, LRows, LViewHeightDiff, LViewHeightRest);
          LAspect := TRendererFake3DTables.Aspect(CosineOf(LDirection));
          SetLength(LLeft, LHeight);
          SetLength(LRight, LHeight);
          SetLength(LStep, LHeight);
          TRendererFake3DTables.RowEdges(LDirection, MAX_LOOK, LAspect, LWidth, LHeight, LViewHeightDiff,
            LViewHeightRest, LLeftTop, LRightTop, LLeftBottom, LRightBottom, @LLeft[0], @LRight[0], @LStep[0]);
{$IFDEF CPUX86}
          SetLength(LLeftL, LHeight);
          SetLength(LRightL, LHeight);
          SetLength(LStepL, LHeight);
          LegacyEdges(LDirection, MAX_LOOK, 2 - CosineOf(LDirection), LWidth, LHeight, LViewHeightDiff,
            LViewHeightRest, LLeftTopL, LRightTopL, LLeftBottomL, LRightBottomL, LLeftL, LRightL, LStepL);
          Assert.AreEqual(LLeftTopL, LLeftTop);
          Assert.AreEqual(LRightTopL, LRightTop);
          Assert.AreEqual(LLeftBottomL, LLeftBottom);
          Assert.AreEqual(LRightBottomL, LRightBottom);
{$ENDIF}
          LFingerprint.AddInteger(LLeftTop);
          LFingerprint.AddInteger(LRightBottom);
          for LIndex := 0 to LHeight - 1 do
          begin
            if ((LDirection >= 0) and (LIndex <= LViewHeightDiff)) or
              ((LDirection < 0) and (LIndex >= LViewHeightRest) and (LIndex < LViewHeightRest + LViewHeightDiff)) then
            begin
{$IFDEF CPUX86}
              Assert.AreEqual(LLeftL[LIndex], LLeft[LIndex], Format('left %d %d %d %d', [LDirection, LHeight, LWidth, LIndex]));
              Assert.AreEqual(LRightL[LIndex], LRight[LIndex], Format('right %d %d %d %d', [LDirection, LHeight, LWidth, LIndex]));
              Assert.AreEqual(LStepL[LIndex], LStep[LIndex], Format('step %d %d %d %d', [LDirection, LHeight, LWidth, LIndex]));
{$ENDIF}
              LFingerprint.AddInteger(LLeft[LIndex]);
              LFingerprint.AddInteger(LRight[LIndex]);
              LFingerprint.AddInteger(LStep[LIndex]);
            end;
          end;
        end;
    Assert.AreEqual('E50E500930E6516C/841156', LFingerprint.ToHex);
  finally
    LFingerprint.Free;
  end;
end;

end.
