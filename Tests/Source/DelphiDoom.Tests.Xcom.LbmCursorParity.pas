{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom formats library - TXcomLbmReader on      }
{  TXcomLbmByteReader against a copy of the reader with its own cursor         }
{  (issue #259): the same pictures and the same exceptions with the same       }
{  messages                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the copied reader is derived from OpenXcom, GPL v3 or later: see           }
{  Games\Xcom\Formats\README.md)                                               }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.Xcom.LbmCursorParity;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Xcom.Intf;

type
  [TestFixture]
  [Category('xcom')]
  TTestXcomLbmCursorParity = class
  strict private
    FOld: IXcomLbmReader;
    FNew: IXcomLbmReader;
    class function Describe(const AReader: IXcomLbmReader; const ABytes: TBytes): string; static;
    class function Corpus: TArray<TBytes>; static;
    procedure Compare(const ABytes: TBytes);
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeLeggereIlCorpusComePrima;
    [Test]
    procedure DovrebbeRifiutareOgniTroncamentoConLoStessoMessaggio;
    [Test]
    procedure DovrebbeTrattareIByteAlterati;
  end;

implementation

uses
  System.Classes, System.IOUtils, System.Math, DelphiDoom.Xcom.Types, DelphiDoom.Xcom.Palette,
  DelphiDoom.Xcom.Image, DelphiDoom.Xcom.Factory, DelphiDoom.Tests.Shared.Fnv;

const
  CHUNK_HEADER_BYTES = 8;
  FORM_HEADER_BYTES = 12;
  BMHD_BYTES = 20;

type
  /// <summary>TXcomLbmReader before issue #259, copied as it was</summary>
  TOldLbmReader = class(TInterfacedObject, IXcomLbmReader)
    strict private
      type
        TLbmCursor = record
          Bytes: TBytes;
          Position: Integer;
          function Remaining: Integer;
          function ReadByte: Byte;
          function ReadWord: Integer;
          function ReadCardinal: Cardinal;
          function ReadId: AnsiString;
        end;
    strict private
      class procedure DecodeRow(var ACursor: TLbmCursor; var ARow: TBytes; ACount, ACompression: Integer); static;
  public
    function Read(const ABytes: TBytes): TXcomLbmPicture;
  end;

{ TOldLbmReader.TLbmCursor }

function TOldLbmReader.TLbmCursor.Remaining: Integer;
begin
  Result := Length(Bytes) - Position;
end;

function TOldLbmReader.TLbmCursor.ReadByte: Byte;
begin
  if Remaining < 1 then
    raise EXcomDataException.CreateFmt(SXcomLbmTooShort, [Position]);
  Result := Bytes[Position];
  Inc(Position);
end;

function TOldLbmReader.TLbmCursor.ReadWord: Integer;
begin
  Result := ReadByte shl 8;
  Result := Result or ReadByte;
end;

function TOldLbmReader.TLbmCursor.ReadCardinal: Cardinal;
begin
  Result := Cardinal(ReadWord) shl 16;
  Result := Result or Cardinal(ReadWord);
end;

function TOldLbmReader.TLbmCursor.ReadId: AnsiString;
var
  LIndex: Integer;
begin
  SetLength(Result, 4);
  for LIndex := 1 to 4 do
    Result[LIndex] := AnsiChar(ReadByte);
end;

type
  TLbmHeader = record
    Width: Integer;
    Height: Integer;
    Planes: Integer;
    Masking: Integer;
    Compression: Integer;
    Transparent: Integer;
  end;

class procedure TOldLbmReader.DecodeRow(var ACursor: TLbmCursor; var ARow: TBytes; ACount, ACompression: Integer);
var
  LFilled: Integer;
  LControl: Integer;
  LLength: Integer;
  LValue: Byte;
begin
  if ACompression = 0 then
  begin
    if ACursor.Remaining < ACount then
      raise EXcomDataException.CreateFmt(SXcomLbmTooShort, [ACursor.Position]);
    Move(ACursor.Bytes[ACursor.Position], ARow[0], ACount);
    Inc(ACursor.Position, ACount);
    Exit;
  end;
  LFilled := 0;
  while LFilled < ACount do
  begin
    LControl := ACursor.ReadByte;
    if LControl < 128 then
    begin
      LLength := LControl + 1;
      while LLength > 0 do
      begin
        LValue := ACursor.ReadByte;
        if LFilled < ACount then
          ARow[LFilled] := LValue;
        Inc(LFilled);
        Dec(LLength);
      end;
    end
    else if LControl > 128 then
    begin
      LLength := 257 - LControl;
      LValue := ACursor.ReadByte;
      while LLength > 0 do
      begin
        if LFilled < ACount then
          ARow[LFilled] := LValue;
        Inc(LFilled);
        Dec(LLength);
      end;
    end;
  end;
end;

{ TOldLbmReader }

function TOldLbmReader.Read(const ABytes: TBytes): TXcomLbmPicture;
var
  LCursor: TLbmCursor;
  LId: AnsiString;
  LType: AnsiString;
  LSize: Cardinal;
  LNext: Integer;
  LIsPbm: Boolean;
  LHeader: TLbmHeader;
  LHasHeader: Boolean;
  LColorCount: Integer;
  LColorMap: TBytes;
  LHasMap: Boolean;
  LWidth: Integer;
  LStride: Integer;
  LPlaneCount: Integer;
  LRow: TBytes;
  LY, LX, LPlane, LPaletteCount: Integer;
  LValue: Integer;
  LIndex: Integer;
  LSource: Integer;
begin
  LCursor.Bytes := ABytes;
  LCursor.Position := 0;
  LId := LCursor.ReadId;
  LCursor.ReadCardinal;
  LType := LCursor.ReadId;
  if LId <> 'FORM' then
    raise EXcomDataException.Create(SXcomLbmNotIff);
  LIsPbm := LType = 'PBM ';
  if not LIsPbm and (LType <> 'ILBM') then
    raise EXcomDataException.Create(SXcomLbmNotIff);
  FillChar(LHeader, SizeOf(LHeader), 0);
  LHasHeader := False;
  LHasMap := False;
  LColorCount := 0;
  repeat
    LId := LCursor.ReadId;
    LSize := LCursor.ReadCardinal;
    if LId = 'BODY' then
      Break;
    if LSize > Cardinal(LCursor.Remaining) then
      raise EXcomDataException.CreateFmt(SXcomLbmTooShort, [LCursor.Position]);
    LNext := LCursor.Position + Integer(LSize) + Integer(LSize and 1);
    if LId = 'BMHD' then
    begin
      if LSize < BMHD_BYTES then
        raise EXcomDataException.CreateFmt(SXcomLbmTooShort, [LCursor.Position]);
      LHeader.Width := LCursor.ReadWord;
      LHeader.Height := LCursor.ReadWord;
      LCursor.ReadWord;
      LCursor.ReadWord;
      LHeader.Planes := LCursor.ReadByte;
      LHeader.Masking := LCursor.ReadByte;
      LHeader.Compression := LCursor.ReadByte;
      LCursor.ReadByte;
      LHeader.Transparent := LCursor.ReadWord;
      LHasHeader := True;
    end
    else if LId = 'CMAP' then
    begin
      LColorCount := LSize div 3;
      if LColorCount > XCOM_PALETTE_COLORS then
        raise EXcomDataException.CreateFmt(SXcomLbmTooManyColors, [LColorCount]);
      SetLength(LColorMap, LColorCount * 3);
      if LColorCount > 0 then
        Move(LCursor.Bytes[LCursor.Position], LColorMap[0], LColorCount * 3);
      LHasMap := True;
    end;
    LCursor.Position := Min(LNext, Length(ABytes));
  until False;
  if not LHasHeader then
    raise EXcomDataException.Create(SXcomLbmNoHeader);
  if (LHeader.Planes < 1) or (LHeader.Planes > 8) or (LIsPbm and (LHeader.Planes <> 8)) or
    (LIsPbm and (LHeader.Masking = 1)) or (LHeader.Compression > 1) or (LHeader.Width = 0) or
    (LHeader.Height = 0) then
    raise EXcomDataException.CreateFmt(SXcomLbmUnsupported, [LHeader.Planes, LHeader.Masking, LHeader.Compression]);
  LWidth := (LHeader.Width + 15) and not 15;
  Result.Image := TXcomImage.Create(LWidth, LHeader.Height);
  if LIsPbm then
  begin
    LStride := LWidth;
    LPlaneCount := 1;
  end
  else
  begin
    LStride := ((LHeader.Width + 15) div 16) * 2;
    LPlaneCount := LHeader.Planes;
    if LHeader.Masking = 1 then
      Inc(LPlaneCount);
  end;
  SetLength(LRow, LStride);
  for LY := 0 to LHeader.Height - 1 do
  begin
    if LIsPbm then
    begin
      DecodeRow(LCursor, LRow, LStride, LHeader.Compression);
      Move(LRow[0], Result.Image.Pixels[LY * LWidth], LWidth);
    end
    else
      for LPlane := 0 to LPlaneCount - 1 do
      begin
        DecodeRow(LCursor, LRow, LStride, LHeader.Compression);
        // SDL_image takes the mask plane as one more bit plane (and the bit 8 of a 9th plane is lost)
        if LPlane < 8 then
          for LX := 0 to LWidth - 1 do
          begin
            LValue := (LRow[LX shr 3] shr (7 - (LX and 7))) and 1;
            Result.Image.Pixels[LY * LWidth + LX] :=
              Result.Image.Pixels[LY * LWidth + LX] or Byte(LValue shl LPlane);
          end;
      end;
  end;
  if LHasMap then
    LPaletteCount := 1 shl LHeader.Planes
  else
    LPaletteCount := XCOM_PALETTE_COLORS;
  Result.Image.Palette := TXcomPalette.Create(LPaletteCount);
  for LIndex := 0 to LPaletteCount - 1 do
  begin
    Result.Image.Palette.Colors[LIndex].Alpha := 255;
    // an ILBM that has fewer colors than 2^planes repeats them; a PBM leaves the rest black
    if (LIndex < LColorCount) or (not LIsPbm and (LColorCount > 0)) then
    begin
      LSource := LIndex mod LColorCount;
      Result.Image.Palette.Colors[LIndex].Red := LColorMap[LSource * 3];
      Result.Image.Palette.Colors[LIndex].Green := LColorMap[LSource * 3 + 1];
      Result.Image.Palette.Colors[LIndex].Blue := LColorMap[LSource * 3 + 2];
    end;
  end;
  Result.Image.HasPalette := True;
  Result.HasColorKey := LHeader.Masking = 2;
  if Result.HasColorKey then
    Result.ColorKey := LHeader.Transparent
  else
    Result.ColorKey := 0;
end;

{ TTestXcomLbmCursorParity }

procedure TTestXcomLbmCursorParity.Setup;
begin
  FOld := TOldLbmReader.Create;
  FNew := TXcomFactory.CreateLbmReader;
end;

class function TTestXcomLbmCursorParity.Describe(const AReader: IXcomLbmReader; const ABytes: TBytes): string;
var
  LPicture: TXcomLbmPicture;
  LIndex: Integer;
  LColor: TXcomColor;
begin
  try
    LPicture := AReader.Read(ABytes);
  except
    on E: Exception do
      Exit(E.ClassName + ': ' + E.Message);
  end;
  Result := Format('%d %d %d %d %d %d', [LPicture.Image.Width, LPicture.Image.Height,
    Ord(LPicture.HasColorKey), LPicture.ColorKey, LPicture.Image.Palette.Count,
    Int64(TTestFnv.Hash64(LPicture.Image.Pixels))]);
  for LIndex := 0 to LPicture.Image.Palette.Count - 1 do
  begin
    LColor := LPicture.Image.Palette.Colors[LIndex];
    Result := Result + IntToHex(LColor.Red, 2) + IntToHex(LColor.Green, 2) + IntToHex(LColor.Blue, 2);
  end;
end;

class function TTestXcomLbmCursorParity.Corpus: TArray<TBytes>;
var
  LLines: TStringList;
  LIndex: Integer;
  LByte: Integer;
  LHex: string;
begin
  LLines := TStringList.Create;
  try
    LLines.LoadFromFile(TPath.GetFullPath(ExtractFilePath(ParamStr(0)) + '..\..\..\..\Tests\Data\Xcom\lbm.corpus.txt'));
    SetLength(Result, LLines.Count);
    for LIndex := 0 to LLines.Count - 1 do
    begin
      LHex := Copy(LLines[LIndex], 1, Pos(' ', LLines[LIndex]) - 1);
      SetLength(Result[LIndex], Length(LHex) div 2);
      for LByte := 0 to High(Result[LIndex]) do
        Result[LIndex][LByte] := StrToInt('$' + Copy(LHex, LByte * 2 + 1, 2));
    end;
  finally
    LLines.Free;
  end;
end;

procedure TTestXcomLbmCursorParity.Compare(const ABytes: TBytes);
var
  LExpected: string;
  LActual: string;
begin
  LExpected := Describe(FOld, ABytes);
  LActual := Describe(FNew, ABytes);
  if LExpected <> LActual then
    Assert.AreEqual(LExpected, LActual);
end;

procedure TTestXcomLbmCursorParity.DovrebbeLeggereIlCorpusComePrima;
var
  LBytes: TBytes;
  LCorpus: TArray<TBytes>;
begin
  LCorpus := Corpus;
  Assert.IsTrue(Length(LCorpus) >= 600);
  for LBytes in LCorpus do
    Compare(LBytes);
end;

procedure TTestXcomLbmCursorParity.DovrebbeRifiutareOgniTroncamentoConLoStessoMessaggio;
var
  LCorpus: TArray<TBytes>;
  LIndex: Integer;
  LLength: Integer;
begin
  LCorpus := Corpus;
  // every length of one file in six
  LIndex := 0;
  while LIndex < Length(LCorpus) do
  begin
    for LLength := 0 to Length(LCorpus[LIndex]) do
      Compare(Copy(LCorpus[LIndex], 0, LLength));
    Inc(LIndex, 6);
  end;
end;

procedure TTestXcomLbmCursorParity.DovrebbeTrattareIByteAlterati;
var
  LCorpus: TArray<TBytes>;
  LBytes: TBytes;
  LRound: Integer;
  LChange: Integer;
  LPosition: Integer;
begin
  LCorpus := Corpus;
  RandSeed := 259;
  for LRound := 1 to 20000 do
  begin
    LBytes := Copy(LCorpus[Random(Length(LCorpus))]);
    for LChange := 0 to Random(3) do
      if Length(LBytes) > 0 then
      begin
        LPosition := Random(Length(LBytes));
        // the sizes of the picture stay small: a huge one is the same for the two readers and only costs time
        if (LPosition < FORM_HEADER_BYTES + CHUNK_HEADER_BYTES) or
          (LPosition >= FORM_HEADER_BYTES + CHUNK_HEADER_BYTES + 4) then
          LBytes[LPosition] := Random(256);
      end;
    if Random(4) = 0 then
      SetLength(LBytes, Random(Length(LBytes) + 1));
    Compare(LBytes);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomLbmCursorParity);

end.
