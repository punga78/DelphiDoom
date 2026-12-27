{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the mega textures                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.MegaTexture;

{$I DelphiDoom.D3Backend.inc}

// What the parity (TTestD3BackendMegaTextureParity) does not prove: the choices where the original has no defined
// behaviour (more than MAX_LEVELS levels, the colours past the table, a center out of range), the messages of the
// loader, the cvars, the file in memory and the contracts of the constructors.

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.MegaTextureSettings,
  DelphiDoom.Tests.D3Backend.FakeMegaTextureFiles;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendMegaTexture = class(TObject)
  strict private
    FLines: TStringList;
    FFiles: TTestD3FakeMegaTextureFiles;
    FFilesReference: IInterface;
    FSettings: TD3MegaTextureSettings;
    FSettingsReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAvereLIntestazioneDiDodiciByte;
    [Test]
    [TestCase('senza estensione', 'terrain,megaTextures/terrain.mega')]
    [TestCase('con estensione', 'terrain.tga,megaTextures/terrain.mega')]
    [TestCase('punto in una cartella', 'a.b/c,megaTextures/a.mega')]
    procedure DovrebbeDareIlNomeDelFile(const AFileBase, AExpected: string);
    [Test]
    procedure DovrebbeScrivereNelLogUnFileMancanteEUnaIntestazioneCattiva;
    [Test]
    procedure DovrebbeRifiutareUnaIntestazionePiuCortaDiDodiciByte;
    [Test]
    procedure DovrebbeRifiutarePiuDiDodiciLivelli;
    [Test]
    procedure DovrebbeAccettareDodiciLivelli;
    [Test]
    procedure DovrebbeRipartireDallInizioDellaTabellaDeiColori;
    [Test]
    procedure DovrebbeDareAOgniLivelloIlSuoColoreAncheGenerandoDopo;
    [Test]
    procedure DovrebbeNonSollevareConUnCentroFuoriScala;
    [Test]
    procedure DovrebbeLeggereMenoByteAllaFineDelFile;
    [Test]
    procedure DovrebbePartireConLeCvarDellOriginale;
    [Test]
    procedure DovrebbeNonSegnareModificataLaStessaEtichetta;
    [Test]
    procedure DovrebbeNonFareNullaSenzaVertici;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.GeneratedImage.Intf,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTexture.Intf,
  DelphiDoom.D3Backend.MegaTextureLoader.Intf,
  DelphiDoom.D3Backend.MegaTextureFile.Intf,
  DelphiDoom.D3Backend.MegaTextureMemoryFile,
  DelphiDoom.D3Backend.MegaTexture,
  DelphiDoom.D3Backend.MegaTextureLevel,
  DelphiDoom.D3Backend.MegaTextureLoader,
  DelphiDoom.D3Backend.FloatMask,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeGeneratedImage,
  DelphiDoom.Tests.D3Backend.FakeMegaTextureGl,
  DelphiDoom.Tests.D3Backend.FakeMegaTextureImages;

{ TTestD3BackendMegaTexture }

procedure TTestD3BackendMegaTexture.Setup;
begin
  FLines := TStringList.Create;
  FFiles := TTestD3FakeMegaTextureFiles.Create;
  FFilesReference := FFiles;
  FSettings := TD3MegaTextureSettings.Create;
  FSettingsReference := FSettings;
end;

procedure TTestD3BackendMegaTexture.TearDown;
begin
  FSettingsReference := nil;
  FFilesReference := nil;
  FLines.Free;
end;

procedure TTestD3BackendMegaTexture.DovrebbeAvereLIntestazioneDiDodiciByte;
begin
  Assert.AreEqual(D3_MEGA_HEADER_BYTES, Integer(SizeOf(TD3MegaTextureHeader)));
  Assert.AreEqual(65536, D3_MEGA_TILE_BYTES);
end;

procedure TTestD3BackendMegaTexture.DovrebbeDareIlNomeDelFile(const AFileBase, AExpected: string);
begin
  Assert.AreEqual(AExpected, string(TD3MegaTextureLoader.MegaFileName(AnsiString(AFileBase))));
end;

procedure TTestD3BackendMegaTexture.DovrebbeScrivereNelLogUnFileMancanteEUnaIntestazioneCattiva;
var
  LLoader: ID3MegaTextureLoader;
begin
  FFiles.Add('megaTextures/bad.mega', TTestD3FakeMegaTextureFiles.MakeFile(63, 4, 4, 0, 1));
  LLoader := TD3MegaTextureLoader.Create(FFiles, TTestD3FakeMegaTextureImages.Create(FLines),
    TTestD3FakeMegaTextureGl.Create(FLines), FSettings, TTestD3BackendLineLog.Create(FLines));
  Assert.IsNull(LLoader.Load('missing'));
  Assert.IsNull(LLoader.Load('bad'));
  Assert.AreEqual(2, FLines.Count);
  Assert.AreEqual('PRINTF idMegaTexture: failed to open megaTextures/missing.mega', FLines[0]);
  Assert.AreEqual('PRINTF idMegaTexture: bad header on megaTextures/bad.mega', FLines[1]);
end;

procedure TTestD3BackendMegaTexture.DovrebbeRifiutareUnaIntestazionePiuCortaDiDodiciByte;
var
  LHeader: TD3MegaTextureHeader;
  LData: TBytes;
begin
  // the original reads the rest of the header from memory it never set: here it is zero, and the header is bad
  LData := TTestD3FakeMegaTextureFiles.MakeFile(128, 4, 4, 0, 1);
  SetLength(LData, 8);
  Assert.IsFalse(TD3MegaTextureLoader.ReadHeader(TD3MegaTextureMemoryFile.Create(LData), LHeader));
  Assert.AreEqual(128, LHeader.TileSize);
  Assert.AreEqual(4, LHeader.TilesWide);
  Assert.AreEqual(0, LHeader.TilesHigh);
end;

procedure TTestD3BackendMegaTexture.DovrebbeRifiutarePiuDiDodiciLivelli;
var
  LLoader: ID3MegaTextureLoader;
begin
  // 4 x 2^12 tiles wide: 13 levels, past levels[MAX_LEVELS] of the original
  FFiles.Add('megaTextures/huge.mega', TTestD3FakeMegaTextureFiles.MakeFile(128, 16384, 1, 0, 1));
  LLoader := TD3MegaTextureLoader.Create(FFiles, TTestD3FakeMegaTextureImages.Create(FLines),
    TTestD3FakeMegaTextureGl.Create(FLines), FSettings, TTestD3BackendLineLog.Create(FLines));
  Assert.WillRaise(
    procedure
    begin
      LLoader.Load('huge');
    end, ED3BackendException);
end;

procedure TTestD3BackendMegaTexture.DovrebbeAccettareDodiciLivelli;
var
  LLoader: ID3MegaTextureLoader;
  LMega: ID3MegaTexture;
begin
  FFiles.Add('megaTextures/big.mega', TTestD3FakeMegaTextureFiles.MakeFile(128, 8192, 1, 0, 1));
  LLoader := TD3MegaTextureLoader.Create(FFiles, TTestD3FakeMegaTextureImages.Create(FLines),
    TTestD3FakeMegaTextureGl.Create(FLines), FSettings, TTestD3BackendLineLog.Create(FLines));
  LMega := LLoader.Load('big');
  Assert.AreEqual(D3_MEGA_MAX_LEVELS, LMega.NumLevels);
  Assert.AreEqual(4, LMega.LevelInfo(D3_MEGA_MAX_LEVELS - 1).TilesWide);
  Assert.AreEqual(1, LMega.LevelInfo(D3_MEGA_MAX_LEVELS - 1).TilesHigh);
end;

procedure TTestD3BackendMegaTexture.DovrebbeRipartireDallInizioDellaTabellaDeiColori;
var
  LColor: TD3MegaTextureColor;
begin
  LColor := TD3MegaTexture.LevelColor(0);
  Assert.AreEqual(255, Integer(LColor[0]));
  Assert.AreEqual(0, Integer(LColor[1]));
  LColor := TD3MegaTexture.LevelColor(6);
  Assert.AreEqual(255, Integer(LColor[0]));
  Assert.AreEqual(255, Integer(LColor[2]));
  // level 7 reads colors[8] in the original: the table wraps to its first colour
  LColor := TD3MegaTexture.LevelColor(7);
  Assert.AreEqual(0, Integer(LColor[0]));
  Assert.AreEqual(0, Integer(LColor[1]));
  Assert.AreEqual(0, Integer(LColor[2]));
  Assert.AreEqual(255, Integer(LColor[3]));
end;

procedure TTestD3BackendMegaTexture.DovrebbeDareAOgniLivelloIlSuoColoreAncheGenerandoDopo;
var
  LFirst, LSecond: TD3ImageGenerator;
  LPixels: TBytes;
  LImage: ID3GeneratedImage;
begin
  // the generators are made first and run later, as the images of the Delphi table are made when first bound
  LFirst := TD3MegaTexture.EmptyLevelImage(TD3MegaTexture.LevelColor(0));
  LSecond := TD3MegaTexture.EmptyLevelImage(TD3MegaTexture.LevelColor(1));
  LImage := TTestD3CapturedImage.Create(@LPixels);
  LFirst(LImage);
  Assert.AreEqual(D3_MEGA_MAX_LEVEL_WIDTH * D3_MEGA_MAX_LEVEL_WIDTH * 4, Integer(Length(LPixels)));
  Assert.AreEqual(255, Integer(LPixels[0]));
  Assert.AreEqual(0, Integer(LPixels[1]));
  LSecond(LImage);
  Assert.AreEqual(0, Integer(LPixels[0]));
  Assert.AreEqual(255, Integer(LPixels[1]));
  Assert.AreEqual(255, Integer(LPixels[Length(LPixels) - 1]));
end;

procedure TTestD3BackendMegaTexture.DovrebbeNonSollevareConUnCentroFuoriScala;
var
  LLoader: ID3MegaTextureLoader;
  LMega: ID3MegaTexture;
  LVertices: array[0..2] of TD3DrawVert;
  LMask: TD3FloatMask;
begin
  FFiles.Add('megaTextures/far.mega', TTestD3FakeMegaTextureFiles.MakeFile(128, 8, 8, 0, 1));
  LLoader := TD3MegaTextureLoader.Create(FFiles, TTestD3FakeMegaTextureImages.Create(FLines),
    TTestD3FakeMegaTextureGl.Create(FLines), FSettings, TTestD3BackendLineLog.Create(FLines));
  LMega := LLoader.Load('far');
  FillChar(LVertices, SizeOf(LVertices), 0);
  LVertices[1].Xyz[0] := 1;
  LVertices[1].St[0] := 1;
  LVertices[2].Xyz[1] := 1;
  LVertices[2].St[1] := 1;
  LMega.SetMappingForSurface(@LVertices[0], Length(LVertices));
  // a center of 1e30 has no int: the corner is the "integer indefinite" of the processor (its negation wraps as the
  // int of the original), every tile is off the map
  LMask := TD3FloatMask.Create;
  try
    LMega.BindForViewOrigin(TIdVec3.Create(1E30, -1E30, 0));
  finally
    LMask.Free;
  end;
  Assert.AreEqual(Single(-536870912), LMega.LevelInfo(0).Parms[0]);
  Assert.AreEqual(Single(-536870912), LMega.LevelInfo(0).Parms[1]);
end;

procedure TTestD3BackendMegaTexture.DovrebbeLeggereMenoByteAllaFineDelFile;
var
  LFile: ID3MegaTextureFile;
  LBuffer: array[0..7] of Byte;
begin
  LFile := TD3MegaTextureMemoryFile.Create(TBytes.Create(1, 2, 3, 4, 5));
  FillChar(LBuffer, SizeOf(LBuffer), 128);
  Assert.AreEqual(2, LFile.ReadAt(3, LBuffer, SizeOf(LBuffer)));
  Assert.AreEqual(4, Integer(LBuffer[0]));
  Assert.AreEqual(5, Integer(LBuffer[1]));
  Assert.AreEqual(128, Integer(LBuffer[2]));
  Assert.AreEqual(0, LFile.ReadAt(5, LBuffer, SizeOf(LBuffer)));
  Assert.AreEqual(0, LFile.ReadAt(99, LBuffer, SizeOf(LBuffer)));
  Assert.AreEqual(0, LFile.ReadAt(-1, LBuffer, SizeOf(LBuffer)));
end;

procedure TTestD3BackendMegaTexture.DovrebbePartireConLeCvarDellOriginale;
begin
  Assert.IsFalse(FSettings.ShowMegaTexture);
  Assert.IsFalse(FSettings.ShowMegaTextureLabels);
  Assert.IsTrue(FSettings.ShowMegaTextureLabelsModified);
  Assert.IsFalse(FSettings.SkipMegaTexture);
  Assert.AreEqual(3, FSettings.TerrainScale);
  FSettings.SetSkipMegaTexture(2);
  Assert.IsTrue(FSettings.SkipMegaTexture);
end;

procedure TTestD3BackendMegaTexture.DovrebbeNonSegnareModificataLaStessaEtichetta;
begin
  FSettings.ClearShowMegaTextureLabelsModified;
  FSettings.SetShowMegaTextureLabels(False);
  Assert.IsFalse(FSettings.ShowMegaTextureLabelsModified);
  FSettings.SetShowMegaTextureLabels(True);
  Assert.IsTrue(FSettings.ShowMegaTextureLabelsModified);
end;

procedure TTestD3BackendMegaTexture.DovrebbeNonFareNullaSenzaVertici;
var
  LLoader: ID3MegaTextureLoader;
  LMega: ID3MegaTexture;
  LMapping: TD3MegaTextureMapping;
begin
  FFiles.Add('megaTextures/none.mega', TTestD3FakeMegaTextureFiles.MakeFile(128, 1, 1, 0, 1));
  LLoader := TD3MegaTextureLoader.Create(FFiles, TTestD3FakeMegaTextureImages.Create(FLines),
    TTestD3FakeMegaTextureGl.Create(FLines), FSettings, TTestD3BackendLineLog.Create(FLines));
  LMega := LLoader.Load('none');
  LMega.SetMappingForSurface(nil, 3);
  LMapping := LMega.Mapping;
  Assert.AreEqual(Single(0), LMapping[0, 0]);
  Assert.AreEqual(Single(0), LMapping[1, 3]);
end;

procedure TTestD3BackendMegaTexture.DovrebbeRifiutareLeDipendenzeNil;
var
  LFile: ID3MegaTextureFile;
  LLog: ILog;
begin
  LFile := TD3MegaTextureMemoryFile.Create(nil);
  LLog := TTestD3BackendLineLog.Create(FLines);
  Assert.WillRaise(
    procedure
    begin
      TD3MegaTextureLoader.Create(nil, TTestD3FakeMegaTextureImages.Create(FLines),
        TTestD3FakeMegaTextureGl.Create(FLines), FSettings, LLog);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3MegaTextureLoader.Create(FFiles, TTestD3FakeMegaTextureImages.Create(FLines),
        TTestD3FakeMegaTextureGl.Create(FLines), FSettings, nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3MegaTextureLevel.Create(LFile, nil, FSettings, 1, 1, 1).Free;
    end, EArgumentNilException);
end;

end.
