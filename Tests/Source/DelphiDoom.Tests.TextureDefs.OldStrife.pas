{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texture definitions library - parity with the old  }
{  reader of the TEXTURE1 of the Strife teaser (r_data.R_InitTexturesOld)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TextureDefs.OldStrife;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DUnitX.TestFramework,
  DelphiDoom.TextureDefs.Intf, DelphiDoom.TextureDefs.Types, DelphiDoom.Tests.TextureDefs.Fakes;

type
  /// <summary>
  ///   R_InitTexturesOld is gone: the engine reads the lumps of the teaser with a loader that has
  ///   the layout of Doom for TEXTURE1..3 and the one of Strife for TEXTURE0. These tests compare
  ///   that loader with the reading code of the old routine, adapted to the test (lumps as TBytes, the
  ///   W_* calls replaced by the fake, a guard on TEXTURE2/3 when they are missing), on synthetic lumps
  /// </summary>
  [TestFixture]
  [Category('texturedefs')]
  TTestTextureDefsOldStrife = class(TObject)
  strict private
    FSource: TFakeLumpSource;
    FSourceIntf: ITextureDefsLumpSource;
    function TeaserLoader: ITextureDefsLoader;
    function DumpLibrary(const ALoader: ITextureDefsLoader; AIncludePk3: Boolean): string;
    function DumpOld(AIncludePk3: Boolean): string;
    function Lump(const AName: string): TBytes;
    procedure SetAllLumps;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeLeggereTexture1ComeIlVecchioCodice;
    [Test]
    procedure DovrebbeLeggereTexture2E3ComeIlVecchioCodice;
    [Test]
    procedure DovrebbeLeggereTexture0DiStrifeComeIlVecchioCodice;
    [Test]
    procedure NonDovrebbeBastareIlLettoreDiStrifePerLaTexture1DelTeaser;
  end;

implementation

uses
  DelphiDoom.TextureDefs.Factory;

type
  // ---- records copied from r_defs, the branch of STRIFE ----------------------------------------------------------------
  TOldPatch = record
    originx: smallint;
    originy: smallint;
    patch: smallint;
  end;
  POldPatch = ^TOldPatch;

  TOldPatch2 = record
    originx: smallint;
    originy: smallint;
    patch: smallint;
    stepdir: smallint;
    colormap: smallint;
  end;
  POldPatch2 = ^TOldPatch2;

  TOldChar8 = array[0..7] of AnsiChar;

  TOldTexture = record
    name: TOldChar8;
    masked: integer;
    width: smallint;
    height: smallint;
    patchcount: smallint;
    patches: array[0..0] of TOldPatch;
  end;
  POldTexture = ^TOldTexture;

  TOldTexture2 = packed record
    name: TOldChar8;
    masked: integer;
    width: smallint;
    height: smallint;
    columndirectory: LongWord;
    patchcount: smallint;
    patches: array[0..0] of TOldPatch2;
  end;
  POldTexture2 = ^TOldTexture2;

  TOldIntegerArray = array[0..$FFFF] of integer;
  POldIntegerArray = ^TOldIntegerArray;

// ---- builders of the lumps ----------------------------------------------------------------------------------------------

procedure AddBytes(AStream: TMemoryStream; const AValue; ASize: Integer);
begin
  AStream.WriteBuffer(AValue, ASize);
end;

procedure AddWord(AStream: TMemoryStream; AValue: Integer);
var
  LValue: SmallInt;
begin
  LValue := AValue;
  AddBytes(AStream, LValue, SizeOf(LValue));
end;

procedure AddLong(AStream: TMemoryStream; AValue: Integer);
begin
  AddBytes(AStream, AValue, SizeOf(AValue));
end;

// eight bytes: the characters of AName and then zeros
procedure AddName(AStream: TMemoryStream; const AName: AnsiString);
var
  LName: TOldChar8;
  LIndex: Integer;
begin
  for LIndex := 0 to 7 do
    if LIndex < Length(AName) then
      LName[LIndex] := AName[LIndex + 1]
    else
      LName[LIndex] := #0;
  AddBytes(AStream, LName, SizeOf(LName));
end;

function StreamBytes(AStream: TMemoryStream): TBytes;
begin
  SetLength(Result, AStream.Size);
  Move(AStream.Memory^, Result[0], AStream.Size);
end;

// a texture of the layout of Doom: APatches holds originx, originy, patch for every patch
function StandardTexture(const AName: AnsiString; AWidth, AHeight: Integer; const APatches: array of Integer): TBytes;
var
  LStream: TMemoryStream;
  LIndex: Integer;
begin
  LStream := TMemoryStream.Create;
  try
    AddName(LStream, AName);
    AddLong(LStream, 1);
    AddWord(LStream, AWidth);
    AddWord(LStream, AHeight);
    AddLong(LStream, $12345678);
    AddWord(LStream, Length(APatches) div 3);
    for LIndex := 0 to Length(APatches) div 3 - 1 do
    begin
      AddWord(LStream, APatches[LIndex * 3]);
      AddWord(LStream, APatches[LIndex * 3 + 1]);
      AddWord(LStream, APatches[LIndex * 3 + 2]);
      AddWord(LStream, 1);
      AddWord(LStream, 7);
    end;
    Result := StreamBytes(LStream);
  finally
    LStream.Free;
  end;
end;

// count, offsets, then the textures
function TextureLump(const ATextures: array of TBytes): TBytes;
var
  LStream: TMemoryStream;
  LIndex: Integer;
  LOffset: Integer;
begin
  LStream := TMemoryStream.Create;
  try
    AddLong(LStream, Length(ATextures));
    LOffset := 4 + 4 * Length(ATextures);
    for LIndex := 0 to High(ATextures) do
    begin
      AddLong(LStream, LOffset);
      Inc(LOffset, Length(ATextures[LIndex]));
    end;
    for LIndex := 0 to High(ATextures) do
      AddBytes(LStream, ATextures[LIndex][0], Length(ATextures[LIndex]));
    Result := StreamBytes(LStream);
  finally
    LStream.Free;
  end;
end;

{ TTestTextureDefsOldStrife }

procedure TTestTextureDefsOldStrife.Setup;
begin
  FSource := TFakeLumpSource.Create;
  FSourceIntf := FSource;
end;

procedure TTestTextureDefsOldStrife.TearDown;
begin
  FSourceIntf := nil;
  FSource := nil;
end;

procedure TTestTextureDefsOldStrife.SetAllLumps;
var
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  try
    // PNAMES: lower case, spaces, eight characters, bytes after the first zero
    AddLong(LStream, 4);
    AddName(LStream, 'wall00_1');
    AddName(LStream, ' door2 ');
    AddName(LStream, 'ABCDEFGH');
    AddName(LStream, 'w1'#0'junk');
    FSource.SetLump('PNAMES', StreamBytes(LStream));

    // TEXTURE0 as R_InitPK3Textures writes it for Strife: count, then the entries with one patch
    LStream.Clear;
    AddLong(LStream, 2);
    AddName(LStream, 'pk3wall');
    AddLong(LStream, 0);
    AddWord(LStream, 64);
    AddWord(LStream, 128);
    AddWord(LStream, 1);
    AddWord(LStream, 0);
    AddWord(LStream, 0);
    AddWord(LStream, 0);
    AddName(LStream, 'PK3DOOR2');
    AddLong(LStream, 0);
    AddWord(LStream, 128);
    AddWord(LStream, 72);
    AddWord(LStream, 1);
    AddWord(LStream, 0);
    AddWord(LStream, 0);
    AddWord(LStream, 1);
    FSource.SetLump('TEXTURE0', StreamBytes(LStream));
  finally
    LStream.Free;
  end;

  FSource.SetLump('TEXTURE1', TextureLump([
    StandardTexture('bigwall1', 128, 128, [0, 0, 0, 64, -8, 1, -4, 16, 2]),
    StandardTexture('s', 8, 200, [1, 2, 3])]));
end;

function TTestTextureDefsOldStrife.TeaserLoader: ITextureDefsLoader;
begin
  Result := TTextureDefsFactory.CreateLoader(FSourceIntf, TTextureDefsFormat.Standard, TTextureDefsFormat.Strife);
end;

function TTestTextureDefsOldStrife.Lump(const AName: string): TBytes;
begin
  Assert.IsTrue(FSourceIntf.TryReadLump(AName, Result), AName);
end;

function TTestTextureDefsOldStrife.DumpLibrary(const ALoader: ITextureDefsLoader; AIncludePk3: Boolean): string;
var
  LSet: TTextureDefsSet;
  LTexture: TTextureDefsTexture;
  LPatch: Integer;
  LName: string;
  LText: TStringBuilder;
begin
  LSet := ALoader.Load(AIncludePk3);
  LText := TStringBuilder.Create;
  try
    for LName in LSet.PatchNames do
      LText.Append('pname ').Append(LName).AppendLine;
    for LTexture in LSet.Textures do
    begin
      // as _SetTextureName of R_InitTextures: at most 8 characters, upper case
      LText.AppendFormat('%s %dx%d %d', [UpperCase(Copy(LTexture.Name, 1, 8)), LTexture.Width, LTexture.Height,
        Length(LTexture.Patches)]);
      if LTexture.Origin <> TTextureDefsOrigin.Pk3 then
        for LPatch := 0 to High(LTexture.Patches) do
          LText.AppendFormat(' (%d,%d,%d)', [LTexture.Patches[LPatch].OriginX, LTexture.Patches[LPatch].OriginY,
            LTexture.Patches[LPatch].PatchIndex]);
      LText.AppendLine;
    end;
    Result := LText.ToString;
  finally
    LText.Free;
  end;
end;

// The reading code of R_InitTexturesOld (adapted copy), with the lumps taken from the fake and the text written
// where the old code filled textures[]
function TTestTextureDefsOldStrife.DumpOld(AIncludePk3: Boolean): string;
var
  LMtexture2: POldTexture2;
  LMtexture: POldTexture;
  LMpatch2: POldPatch2;
  LMaptex: POldIntegerArray;
  LMaptex1: TBytes;
  LMaptex2: TBytes;
  LMaptex3: TBytes;
  LMaptex0: TBytes;
  LNames: TBytes;
  LName: TOldChar8;
  LUpper: AnsiString;
  LPname: string;
  LIndex: integer;
  LSecond: integer;
  LNummappatches: integer;
  LOffset: integer;
  LMaxoff: integer;
  LNumtextures: integer;
  LNumtextures1: integer;
  LNumtextures2: integer;
  LNumtextures3: integer;
  LDirectory: integer;
  LText: TStringBuilder;

  function TextureName(const ASource: TOldChar8): string;
  var
    LThird: integer;
  begin
    LUpper := '';
    LThird := 0;
    while LThird < 8 do
    begin
      if ASource[LThird] = #0 then
        break;
      LUpper := LUpper + UpCase(ASource[LThird]);
      inc(LThird);
    end;
    result := string(LUpper);
  end;

begin
  LText := TStringBuilder.Create;
  try
    LNames := Lump('PNAMES');
    LNummappatches := PInteger(@LNames[0])^;
    for LIndex := 0 to LNummappatches - 1 do
    begin
      LSecond := 0;
      while LSecond < 8 do
      begin
        LName[LSecond] := UpCase(AnsiChar(LNames[4 + LIndex * 8 + LSecond]));
        if LName[LSecond] = #0 then
        begin
          inc(LSecond);
          break;
        end;
        inc(LSecond);
      end;
      while LSecond < 8 do
      begin
        LName[LSecond] := #0;
        inc(LSecond);
      end;
      LPname := Trim(TextureName(LName));
      LText.Append('pname ').Append(LPname).AppendLine;
    end;

    LMaptex1 := Lump('TEXTURE1');
    LMaptex := @LMaptex1[0];
    LNumtextures1 := LMaptex[0];
    LMaxoff := Length(LMaptex1);
    LDirectory := 1;

    LNumtextures2 := 0;
    if FSourceIntf.TryReadLump('TEXTURE2', LMaptex2) then
      LNumtextures2 := PInteger(@LMaptex2[0])^;
    LNumtextures3 := 0;
    if FSourceIntf.TryReadLump('TEXTURE3', LMaptex3) then
      LNumtextures3 := PInteger(@LMaptex3[0])^;

    LNumtextures := LNumtextures1 + LNumtextures2 + LNumtextures3;

    for LIndex := 0 to LNumtextures - 1 do
    begin
      if LIndex = LNumtextures1 then
        if LNumtextures2 > 0 then
        begin
          LMaptex := @LMaptex2[0];
          LMaxoff := Length(LMaptex2);
          LDirectory := 1;
        end;
      if LIndex = LNumtextures1 + LNumtextures2 then
        if LNumtextures3 > 0 then
        begin
          LMaptex := @LMaptex3[0];
          LMaxoff := Length(LMaptex3);
          LDirectory := 1;
        end;

      LOffset := LMaptex[LDirectory];
      Assert.IsTrue(LOffset <= LMaxoff, 'bad texture directory');

      LMtexture2 := POldTexture2(NativeInt(LMaptex) + LOffset);
      LText.AppendFormat('%s %dx%d %d', [TextureName(LMtexture2.name), LMtexture2.width, LMtexture2.height,
        LMtexture2.patchcount]);

      LMpatch2 := @LMtexture2.patches[0];
      for LSecond := 0 to LMtexture2.patchcount - 1 do
      begin
        LText.AppendFormat(' (%d,%d,%d)', [LMpatch2.originx, LMpatch2.originy, LMpatch2.patch]);
        inc(LMpatch2);
      end;
      LText.AppendLine;
      inc(LDirectory);
    end;

    if AIncludePk3 then
    begin
      // TEXTURE0 was read with the records of Strife (maptexture_t), one after the other
      LMaptex0 := Lump('TEXTURE0');
      LMtexture := POldTexture(NativeInt(@LMaptex0[0]) + SizeOf(integer));
      for LIndex := 0 to PInteger(@LMaptex0[0])^ - 1 do
      begin
        LText.AppendFormat('%s %dx%d %d', [TextureName(LMtexture.name), LMtexture.width, LMtexture.height, 1]);
        LText.AppendLine;
        inc(LMtexture);
      end;
    end;
    Result := LText.ToString;
  finally
    LText.Free;
  end;
end;

procedure TTestTextureDefsOldStrife.DovrebbeLeggereTexture1ComeIlVecchioCodice;
begin
  SetAllLumps;

  Assert.AreEqual(DumpOld(False), DumpLibrary(TeaserLoader, False));
end;

procedure TTestTextureDefsOldStrife.DovrebbeLeggereTexture2E3ComeIlVecchioCodice;
begin
  SetAllLumps;
  FSource.SetLump('TEXTURE2', TextureLump([StandardTexture('second', 64, 64, [0, 0, 2])]));
  FSource.SetLump('TEXTURE3', TextureLump([StandardTexture('third', 32, 16, [3, -3, 1, 0, 0, 0])]));

  Assert.AreEqual(DumpOld(False), DumpLibrary(TeaserLoader, False));
end;

procedure TTestTextureDefsOldStrife.DovrebbeLeggereTexture0DiStrifeComeIlVecchioCodice;
begin
  SetAllLumps;

  Assert.AreEqual(DumpOld(True), DumpLibrary(TeaserLoader, True));
end;

procedure TTestTextureDefsOldStrife.NonDovrebbeBastareIlLettoreDiStrifePerLaTexture1DelTeaser;
var
  LDump: string;
begin
  SetAllLumps;

  try
    LDump := DumpLibrary(TTextureDefsFactory.CreateLoader(FSourceIntf, TTextureDefsFormat.Strife), False);
  except
    on ETextureDefsException do
      LDump := '';
  end;

  Assert.AreNotEqual(DumpOld(False), LDump);
end;

end.
