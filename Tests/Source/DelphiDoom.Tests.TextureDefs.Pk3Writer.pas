{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texture definitions library - PNAMES0 and TEXTURE0 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TextureDefs.Pk3Writer;

{$I DelphiDoom.Tests.inc}

// the alignment of Doom32.inc: the record of Strife of the reference is not packed
{$ALIGN 8}
// the engine has no range checks: the old code cuts the sizes and the index to 16 bit
{$R-}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.TextureDefs.Intf, DelphiDoom.TextureDefs.Types;

type
  [TestFixture]
  [Category('texturedefs')]
  TTestTextureDefsPk3Writer = class(TObject)
  private
    procedure CheckSameBytes(const AExpected, AActual: TBytes; const AMessage: string);
    procedure CheckLikeTheOldCode(AFormat: TTextureDefsFormat; const ANames: array of string;
      const ASizes: array of Integer);
  public
    [Test]
    procedure DovrebbeAvereIRecordDiPrimaDi32E24Byte;
    [Test]
    procedure DovrebbeScrivereGliStessiByteDelVecchioCodiceStandard;
    [Test]
    procedure DovrebbeScrivereGliStessiByteDelVecchioCodiceStrife;
    [Test]
    procedure DovrebbeTroncareLeDimensioniCome16BitDelVecchioCodice;
    [Test]
    procedure DovrebbeScrivereSoloIlConteggioSeNonCiSonoTexture;
    [Test]
    procedure DovrebbeEssereRilettoDalLettoreStandard;
    [Test]
    procedure DovrebbeEssereRilettoDalLettoreStrife;
  end;

implementation

uses
  System.Classes, DelphiDoom.TextureDefs.Factory;

// The types of r_defs.pas as they are declared there, one copy for the games and one for Strife
type
  TOldName = array[0..7] of AnsiChar;

  TOldPatchStandard = record
    originx: SmallInt;
    originy: SmallInt;
    patch: SmallInt;
    stepdir: SmallInt;
    colormap: SmallInt;
  end;

  TOldTextureStandard = packed record
    name: TOldName;
    masked: Integer;
    width: SmallInt;
    height: SmallInt;
    filler: LongWord;
    patchcount: SmallInt;
    patches: array[0..0] of TOldPatchStandard;
  end;

  TOldPatchStrife = record
    originx: SmallInt;
    originy: SmallInt;
    patch: SmallInt;
  end;

  TOldTextureStrife = record
    name: TOldName;
    masked: Integer;
    width: SmallInt;
    height: SmallInt;
    patchcount: SmallInt;
    patches: array[0..0] of TOldPatchStrife;
  end;

// TWadRoutines.stringtochar8 of w_wad.pas
function OldStringToChar8(const AText: string): TOldName;
var
  LIndex: Integer;
  LLength: Integer;
begin
  LLength := Length(AText);
  LIndex := 1;
  while LIndex <= LLength do
  begin
    Result[LIndex - 1] := AnsiChar(AText[LIndex]);
    Inc(LIndex);
  end;

  for LIndex := LLength to 7 do
    Result[LIndex] := #0;
end;

// The writing of R_InitPK3Textures of r_pk3textures.pas before issue #266: the same steps, ASizes
// holds width and height of each texture
procedure OldWrite(AStrife: Boolean; const ANames: array of string; const ASizes: array of Integer;
  out APatchNames, ATextures: TBytes);
var
  LPatchNames: TMemoryStream;
  LTextureList: TMemoryStream;
  LStandard: TOldTextureStandard;
  LStrife: TOldTextureStrife;
  LName8: TOldName;
  LPatchCount: Integer;
  LIndex: Integer;
begin
  LPatchNames := TMemoryStream.Create;
  LTextureList := TMemoryStream.Create;
  try
    LPatchCount := 0;
    LPatchNames.Write(LPatchCount, SizeOf(Integer));
    LTextureList.Write(LPatchCount, SizeOf(Integer));

    for LIndex := 0 to High(ANames) do
    begin
      LName8 := OldStringToChar8(ANames[LIndex]);
      LPatchNames.Write(LName8, 8);

      if AStrife then
      begin
        FillChar(LStrife, SizeOf(TOldTextureStrife), 0);
        LStrife.name := LName8;
        LStrife.width := ASizes[2 * LIndex];
        LStrife.height := ASizes[2 * LIndex + 1];
        LStrife.patchcount := 1;
        LStrife.patches[0].patch := LPatchCount;
        LTextureList.Write(LStrife, SizeOf(TOldTextureStrife));
      end
      else
      begin
        FillChar(LStandard, SizeOf(TOldTextureStandard), 0);
        LStandard.name := LName8;
        LStandard.width := ASizes[2 * LIndex];
        LStandard.height := ASizes[2 * LIndex + 1];
        LStandard.patchcount := 1;
        LStandard.patches[0].patch := LPatchCount;
        LTextureList.Write(LStandard, SizeOf(TOldTextureStandard));
      end;

      Inc(LPatchCount);
    end;

    LPatchNames.Seek(0, soBeginning);
    LPatchNames.Write(LPatchCount, SizeOf(Integer));
    LTextureList.Seek(0, soBeginning);
    LTextureList.Write(LPatchCount, SizeOf(Integer));

    SetLength(APatchNames, LPatchNames.Size);
    Move(LPatchNames.Memory^, APatchNames[0], LPatchNames.Size);
    SetLength(ATextures, LTextureList.Size);
    Move(LTextureList.Memory^, ATextures[0], LTextureList.Size);
  finally
    LPatchNames.Free;
    LTextureList.Free;
  end;
end;

// the entries as R_InitPK3Textures makes them now
function Entries(const ANames: array of string; const ASizes: array of Integer): TArray<TTextureDefsPk3Entry>;
var
  LName8: TOldName;
  LIndex: Integer;
begin
  SetLength(Result, Length(ANames));
  for LIndex := 0 to High(ANames) do
  begin
    LName8 := OldStringToChar8(ANames[LIndex]);
    Move(LName8, Result[LIndex].Name, SizeOf(LName8));
    Result[LIndex].Width := SmallInt(ASizes[2 * LIndex]);
    Result[LIndex].Height := SmallInt(ASizes[2 * LIndex + 1]);
  end;
end;

{ TTestTextureDefsPk3Writer }

procedure TTestTextureDefsPk3Writer.CheckSameBytes(const AExpected, AActual: TBytes; const AMessage: string);
var
  LIndex: Integer;
begin
  Assert.AreEqual<Integer>(Length(AExpected), Length(AActual), AMessage + ': lunghezza');
  for LIndex := 0 to High(AExpected) do
    if AExpected[LIndex] <> AActual[LIndex] then
      Assert.Fail(Format('%s: byte %d, atteso %d, letto %d',
        [AMessage, LIndex, AExpected[LIndex], AActual[LIndex]]));
end;

procedure TTestTextureDefsPk3Writer.CheckLikeTheOldCode(AFormat: TTextureDefsFormat;
  const ANames: array of string; const ASizes: array of Integer);
var
  LWriter: ITextureDefsPk3Writer;
  LPatchNames: TBytes;
  LTextures: TBytes;
  LEntries: TArray<TTextureDefsPk3Entry>;
begin
  OldWrite(AFormat = TTextureDefsFormat.Strife, ANames, ASizes, LPatchNames, LTextures);
  LWriter := TTextureDefsFactory.CreatePk3Writer(AFormat);
  LEntries := Entries(ANames, ASizes);
  CheckSameBytes(LPatchNames, LWriter.WritePatchNames(LEntries), 'PNAMES0');
  CheckSameBytes(LTextures, LWriter.WriteTextures(LEntries), 'TEXTURE0');
end;

procedure TTestTextureDefsPk3Writer.DovrebbeAvereIRecordDiPrimaDi32E24Byte;
begin
  Assert.AreEqual<Integer>(TEXTUREDEFS_HEADER_SIZE_STANDARD + TEXTUREDEFS_PATCH_SIZE_STANDARD,
    SizeOf(TOldTextureStandard));
  Assert.AreEqual<Integer>(32, SizeOf(TOldTextureStandard));
  Assert.AreEqual<Integer>(TEXTUREDEFS_HEADER_SIZE_STRIFE + TEXTUREDEFS_PATCH_SIZE_STRIFE,
    SizeOf(TOldTextureStrife));
  Assert.AreEqual<Integer>(24, SizeOf(TOldTextureStrife));
end;

procedure TTestTextureDefsPk3Writer.DovrebbeScrivereGliStessiByteDelVecchioCodiceStandard;
begin
  CheckLikeTheOldCode(TTextureDefsFormat.Standard, ['PK3A'], [64, 32]);
  CheckLikeTheOldCode(TTextureDefsFormat.Standard, ['A', 'ABCDEFGH', 'pk3c'], [8, 8, 256, 128, 1, 4096]);
end;

procedure TTestTextureDefsPk3Writer.DovrebbeScrivereGliStessiByteDelVecchioCodiceStrife;
begin
  CheckLikeTheOldCode(TTextureDefsFormat.Strife, ['PK3A'], [64, 32]);
  CheckLikeTheOldCode(TTextureDefsFormat.Strife, ['A', 'ABCDEFGH', 'pk3c'], [8, 8, 256, 128, 1, 4096]);
end;

procedure TTestTextureDefsPk3Writer.DovrebbeTroncareLeDimensioniCome16BitDelVecchioCodice;
begin
  CheckLikeTheOldCode(TTextureDefsFormat.Standard, ['BIG'], [40000, 65537]);
  CheckLikeTheOldCode(TTextureDefsFormat.Strife, ['BIG'], [40000, 65537]);
end;

procedure TTestTextureDefsPk3Writer.DovrebbeScrivereSoloIlConteggioSeNonCiSonoTexture;
var
  LWriter: ITextureDefsPk3Writer;
begin
  LWriter := TTextureDefsFactory.CreatePk3Writer(TTextureDefsFormat.Standard);
  CheckSameBytes(TBytes.Create(0, 0, 0, 0), LWriter.WritePatchNames(nil), 'PNAMES0');
  CheckSameBytes(TBytes.Create(0, 0, 0, 0), LWriter.WriteTextures(nil), 'TEXTURE0');
end;

procedure TTestTextureDefsPk3Writer.DovrebbeEssereRilettoDalLettoreStandard;
var
  LTextures: TArray<TTextureDefsTexture>;
begin
  LTextures := TTextureDefsFactory.CreatePk3Reader(TTextureDefsFormat.Standard).Read(
    TTextureDefsFactory.CreatePk3Writer(TTextureDefsFormat.Standard).WriteTextures(
      Entries(['PK3A', 'PK3B'], [64, 32, 256, 128])));
  Assert.AreEqual<Integer>(2, Length(LTextures));
  Assert.AreEqual('PK3B', LTextures[1].Name);
  Assert.AreEqual(256, Integer(LTextures[1].Width));
  Assert.AreEqual(128, Integer(LTextures[1].Height));
end;

procedure TTestTextureDefsPk3Writer.DovrebbeEssereRilettoDalLettoreStrife;
var
  LTextures: TArray<TTextureDefsTexture>;
begin
  LTextures := TTextureDefsFactory.CreatePk3Reader(TTextureDefsFormat.Strife).Read(
    TTextureDefsFactory.CreatePk3Writer(TTextureDefsFormat.Strife).WriteTextures(
      Entries(['PK3A', 'PK3B'], [64, 32, 256, 128])));
  Assert.AreEqual<Integer>(2, Length(LTextures));
  Assert.AreEqual('PK3B', LTextures[1].Name);
  Assert.AreEqual(256, Integer(LTextures[1].Width));
  Assert.AreEqual(128, Integer(LTextures[1].Height));
end;

end.
