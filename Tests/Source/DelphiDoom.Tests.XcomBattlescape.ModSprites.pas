{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the sprites of the battlescape read from the      }
{  files of a mod: the lookup of the sets, the left hand copy, the terrain     }
{  frames and the color fixes of the armors of TFTD and of UFO, with sets made }
{  in memory                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.ModSprites;

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Yaml.Intf,
  DelphiDoom.XcomMod.ModFiles.Intf, DelphiDoom.XcomBattlescape.Sprites.Intf;

type
  /// <summary>The value of every pixel of the frame with the index</summary>
  TFrameFill = reference to function(AIndex: Integer): Byte;

  /// <summary>The virtual files of a mod, with PCK and TAB files made from a fill value for each frame</summary>
  TFakeSpriteFiles = class(TInterfacedObject, IXcomModFiles)
  strict private
    FBytes: TDictionary<string, TBytes>;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds Folder/NAME.PCK and Folder/NAME.TAB with frames of AWidth x AHeight full of the fill value</summary>
    procedure AddSet(const AFolder, AName: string; AFrames, AWidth, AHeight: Integer; const AFill: TFrameFill);
    function FolderContents(const AVirtualFolder: string): TArray<string>;
    function LoadYaml(const AVirtualFile: string): IYamlNode;
    function LoadBytes(const AVirtualFile: string): TBytes;
  end;

  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomModSprites = class
  strict private
    FFiles: TFakeSpriteFiles;
    FFilesRef: IXcomModFiles;
    FSprites: IXcomBattleSprites;
    function Fixed(const AName: string; AFrames: Integer; const AFill: TFrameFill; AIndex, AX, AY: Integer): Byte;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeTrovareUnSetDellaCartellaUnits;
    [Test]
    procedure DovrebbeTrovareUnSetDellaCartellaUfograph;
    [Test]
    procedure DovrebbeTrovareUnSetDellaCartellaTerrain;
    [Test]
    procedure DovrebbeDareNilPerUnSetCheNonEsiste;
    [Test]
    procedure DovrebbeDareLoStessoSetSenzaDistinzioneDiMaiuscole;
    [Test]
    procedure DovrebbeUsareLeMisureDiBigobsEDiX1;
    [Test]
    procedure LaManoSinistraDovrebbeEssereUnaCopiaDellaDestra;
    [Test]
    procedure LaManoSinistraSenzaLaDestraDovrebbeDareNil;
    [Test]
    procedure DovrebbeDareUnFotogrammaDelTerreno;
    [Test]
    procedure IlTerrenoDovrebbeEssereLettoUnaVolta;
    [Test]
    procedure IlTorsoFemminileDiTftdDovrebbeAvereICapelliDelMaschio;
    [Test]
    procedure IlTorsoMaschileDiTftdNonDovrebbeCambiareICapelli;
    [Test]
    procedure IlVisoDiTftdDovrebbeDiventareRosa;
    [Test]
    procedure LaCadutaDiTftdDovrebbeCambiareICorpiEIVolti;
    [Test]
    procedure LArmaturaIonicaDiTftdDovrebbeRidipingereTuttiIFotogrammi;
    [Test]
    procedure LArmaturaIonicaDovrebbeRipararePochiPixelDelTorsoFemminile;
    [Test]
    procedure LeArmatureDiTftdSenzaIonNonDovrebberoRidipingereIlCorpo;
    [Test]
    procedure UnSetDiTftdMoltoCortoNonDovrebbeFallire;
    [Test]
    procedure LArmaturaPersonaleDiUfoDovrebbeAvereICapelliChiari;
    [Test]
    procedure LaCadutaDiUfoDovrebbeCambiareIlVisoNelleColonneDelCapo;
    [Test]
    procedure UnSetDiUfoMoltoCortoNonDovrebbeFallire;
  end;

implementation

uses
  DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.SurfaceSet, DelphiDoom.XcomBattlescape.ModSprites;

const
  SMissingVirtualFile = 'missing %s';

{ TFakeSpriteFiles }

constructor TFakeSpriteFiles.Create;
begin
  inherited Create;
  FBytes := TDictionary<string, TBytes>.Create;
end;

destructor TFakeSpriteFiles.Destroy;
begin
  FBytes.Free;
  inherited Destroy;
end;

procedure TFakeSpriteFiles.AddSet(const AFolder, AName: string; AFrames, AWidth, AHeight: Integer;
  const AFill: TFrameFill);
var
  LPck: TBytes;
  LTab: TBytes;
  LFrame: Integer;
  LPosition: Integer;
  LPixel: Integer;
begin
  SetLength(LPck, AFrames * (AWidth * AHeight + 2));
  SetLength(LTab, AFrames * 2);
  LPosition := 0;
  for LFrame := 0 to AFrames - 1 do
  begin
    // the offsets are not used by the decoder, only the first one that is not zero tells 16 bit from 32 bit
    LTab[LFrame * 2] := Byte(LFrame * 3 + 1);
    // no empty rows, then the pixels, then the end of the frame
    LPck[LPosition] := 0;
    Inc(LPosition);
    for LPixel := 1 to AWidth * AHeight do
    begin
      LPck[LPosition] := AFill(LFrame);
      Inc(LPosition);
    end;
    LPck[LPosition] := 255;
    Inc(LPosition);
  end;
  FBytes.AddOrSetValue(AFolder + '/' + AName + '.PCK', LPck);
  FBytes.AddOrSetValue(AFolder + '/' + AName + '.TAB', LTab);
end;

function TFakeSpriteFiles.FolderContents(const AVirtualFolder: string): TArray<string>;
begin
  Result := nil;
end;

function TFakeSpriteFiles.LoadYaml(const AVirtualFile: string): IYamlNode;
begin
  Result := nil;
end;

function TFakeSpriteFiles.LoadBytes(const AVirtualFile: string): TBytes;
begin
  if not FBytes.TryGetValue(AVirtualFile, Result) then
    raise Exception.CreateFmt(SMissingVirtualFile, [AVirtualFile]);
end;

{ TTestXcomModSprites }

procedure TTestXcomModSprites.Setup;
begin
  FFiles := TFakeSpriteFiles.Create;
  FFilesRef := FFiles;
end;

procedure TTestXcomModSprites.TearDown;
begin
  FSprites := nil;
  FFilesRef := nil;
end;

function TTestXcomModSprites.Fixed(const AName: string; AFrames: Integer; const AFill: TFrameFill; AIndex, AX,
  AY: Integer): Byte;
begin
  FFiles.AddSet('UNITS', ChangeFileExt(AName, ''), AFrames, 32, 40, AFill);
  FSprites := TXcomModSprites.Create(FFilesRef);
  Result := FSprites.SurfaceSet(AName).GetFrame(AIndex).GetPixel(AX, AY);
end;

procedure TTestXcomModSprites.DovrebbeTrovareUnSetDellaCartellaUnits;
begin
  FFiles.AddSet('UNITS', 'ONE', 3, 32, 40, function(AIndex: Integer): Byte begin Result := 10 + AIndex; end);
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.AreEqual(12, Integer(FSprites.SurfaceSet('ONE.PCK').GetFrame(2).GetPixel(5, 5)));
end;

procedure TTestXcomModSprites.DovrebbeTrovareUnSetDellaCartellaUfograph;
begin
  FFiles.AddSet('UFOGRAPH', 'CURSOR', 2, 32, 40, function(AIndex: Integer): Byte begin Result := 7; end);
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.IsNotNull(FSprites.SurfaceSet('CURSOR.PCK'));
end;

procedure TTestXcomModSprites.DovrebbeTrovareUnSetDellaCartellaTerrain;
begin
  FFiles.AddSet('TERRAIN', 'FLOOROB', 2, 32, 40, function(AIndex: Integer): Byte begin Result := 7; end);
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.IsNotNull(FSprites.SurfaceSet('FLOOROB.PCK'));
end;

procedure TTestXcomModSprites.DovrebbeDareNilPerUnSetCheNonEsiste;
begin
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.IsNull(FSprites.SurfaceSet('NOTHING.PCK'));
end;

procedure TTestXcomModSprites.DovrebbeDareLoStessoSetSenzaDistinzioneDiMaiuscole;
begin
  FFiles.AddSet('UNITS', 'ONE', 2, 32, 40, function(AIndex: Integer): Byte begin Result := 1; end);
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.IsNotNull(FSprites.SurfaceSet('ONE.PCK'));
  Assert.IsTrue(FSprites.SurfaceSet('one.pck') = FSprites.SurfaceSet('ONE.PCK'));
end;

procedure TTestXcomModSprites.DovrebbeUsareLeMisureDiBigobsEDiX1;
begin
  FFiles.AddSet('UNITS', 'BIGOBS', 2, 32, 48, function(AIndex: Integer): Byte begin Result := 1; end);
  FFiles.AddSet('UFOGRAPH', 'X1', 2, 128, 64, function(AIndex: Integer): Byte begin Result := 1; end);
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.AreEqual(48, FSprites.SurfaceSet('BIGOBS.PCK').GetFrame(0).Height);
  Assert.AreEqual(128, FSprites.SurfaceSet('X1.PCK').GetFrame(0).Width);
  Assert.AreEqual(64, FSprites.SurfaceSet('X1.PCK').GetFrame(0).Height);
end;

procedure TTestXcomModSprites.LaManoSinistraDovrebbeEssereUnaCopiaDellaDestra;
var
  LRight: TXcomSurfaceSet;
  LLeft: TXcomSurfaceSet;
begin
  FFiles.AddSet('UNITS', 'HANDOB', 2, 32, 40, function(AIndex: Integer): Byte begin Result := 9; end);
  FSprites := TXcomModSprites.Create(FFilesRef);
  LRight := FSprites.SurfaceSet('HANDOB.PCK');
  LLeft := FSprites.SurfaceSet('HANDOB2.PCK');
  Assert.IsNotNull(LLeft);
  Assert.IsTrue(LLeft <> LRight);
  Assert.IsTrue(LLeft.GetFrame(1) <> LRight.GetFrame(1));
  Assert.AreEqual(9, Integer(LLeft.GetFrame(1).GetPixel(3, 3)));
end;

procedure TTestXcomModSprites.LaManoSinistraSenzaLaDestraDovrebbeDareNil;
begin
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.IsNull(FSprites.SurfaceSet('HANDOB2.PCK'));
end;

procedure TTestXcomModSprites.DovrebbeDareUnFotogrammaDelTerreno;
begin
  FFiles.AddSet('TERRAIN', 'AVENGER', 3, 32, 40, function(AIndex: Integer): Byte begin Result := 30 + AIndex; end);
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.AreEqual(32, Integer(FSprites.TerrainFrame('avenger', 2).GetPixel(1, 1)));
end;

procedure TTestXcomModSprites.IlTerrenoDovrebbeEssereLettoUnaVolta;
begin
  FFiles.AddSet('TERRAIN', 'AVENGER', 3, 32, 40, function(AIndex: Integer): Byte begin Result := 30; end);
  FSprites := TXcomModSprites.Create(FFilesRef);
  Assert.IsTrue(FSprites.TerrainFrame('AVENGER', 1) = FSprites.TerrainFrame('AVENGER', 1));
end;

procedure TTestXcomModSprites.IlTorsoFemminileDiTftdDovrebbeAvereICapelliDelMaschio;
var
  LFill: TFrameFill;
begin
  LFill := function(AIndex: Integer): Byte begin Result := 20; end;
  // rows 6 to 17 of the female chest (frames 262 to 269): the hair 16..31 becomes 64..79
  Assert.AreEqual(64 + 4, Integer(Fixed('TDXCOM_1.PCK', 280, LFill, 263, 4, 10)));
  Assert.AreEqual(20, Integer(FSprites.SurfaceSet('TDXCOM_1.PCK').GetFrame(263).GetPixel(4, 5)));
  Assert.AreEqual(20, Integer(FSprites.SurfaceSet('TDXCOM_1.PCK').GetFrame(263).GetPixel(4, 18)));
end;

procedure TTestXcomModSprites.IlTorsoMaschileDiTftdNonDovrebbeCambiareICapelli;
begin
  // frames 270 to 277 are the male chest: only the face (160..175) changes
  Assert.AreEqual(20, Integer(Fixed('TDXCOM_1.PCK', 280, function(AIndex: Integer): Byte begin Result := 20; end,
    272, 4, 10)));
end;

procedure TTestXcomModSprites.IlVisoDiTftdDovrebbeDiventareRosa;
begin
  // the colors 160..175 of the chest become 224..239
  Assert.AreEqual(224 + 5, Integer(Fixed('TDXCOM_0.PCK', 280, function(AIndex: Integer): Byte begin Result := 165; end,
    272, 4, 10)));
end;

procedure TTestXcomModSprites.LaCadutaDiTftdDovrebbeCambiareICorpiEIVolti;
var
  LFill: TFrameFill;
begin
  LFill := function(AIndex: Integer): Byte begin Result := 151; end;
  // rows 0 to 16 of the fall frames: 151 becomes 224 + 7 + 2
  Assert.AreEqual(224 + 7 + 2, Integer(Fixed('TDXCOM_1.PCK', 280, LFill, 256, 4, 3)));
  Assert.AreEqual(151, Integer(FSprites.SurfaceSet('TDXCOM_1.PCK').GetFrame(256).GetPixel(4, 30)));
  // the other body colors 128..143 become 224..239
  Assert.AreEqual(224 + 2, Integer(Fixed('TDXCOM_0.PCK', 280, function(AIndex: Integer): Byte begin Result := 130; end,
    257, 4, 3)));
end;

procedure TTestXcomModSprites.LArmaturaIonicaDiTftdDovrebbeRidipingereTuttiIFotogrammi;
begin
  Assert.AreEqual(128 + 12, Integer(Fixed('TDXCOM_2.PCK', 280, function(AIndex: Integer): Byte begin Result := 153; end,
    10, 4, 3)));
  Assert.AreEqual(128 + 10, Integer(Fixed('TDXCOM_2.PCK', 280, function(AIndex: Integer): Byte begin Result := 151; end,
    10, 4, 3)));
  Assert.AreEqual(128 + 4, Integer(Fixed('TDXCOM_2.PCK', 280, function(AIndex: Integer): Byte begin Result := 148; end,
    10, 4, 3)));
  Assert.AreEqual(128 + 2, Integer(Fixed('TDXCOM_2.PCK', 280, function(AIndex: Integer): Byte begin Result := 147; end,
    10, 4, 3)));
  Assert.AreEqual(128 + 6, Integer(Fixed('TDXCOM_2.PCK', 280, function(AIndex: Integer): Byte begin Result := 22; end,
    10, 4, 3)));
end;

procedure TTestXcomModSprites.LArmaturaIonicaDovrebbeRipararePochiPixelDelTorsoFemminile;
var
  LFill: TFrameFill;
  LSet: TXcomSurfaceSet;
begin
  LFill := function(AIndex: Integer): Byte begin Result := 20; end;
  Fixed('TDXCOM_2.PCK', 280, LFill, 262, 0, 0);
  LSet := FSprites.SurfaceSet('TDXCOM_2.PCK');
  // the three pixels are put back to 16, 20 and 16 and then the palette of the ion armor moves them to 128..143;
  // the hair around them (68) is not in the range of that palette
  Assert.AreEqual(128, Integer(LSet.GetFrame(262).GetPixel(18, 14)));
  Assert.AreEqual(128 + 4, Integer(LSet.GetFrame(265).GetPixel(19, 12)));
  Assert.AreEqual(128, Integer(LSet.GetFrame(268).GetPixel(13, 14)));
  Assert.AreEqual(64 + 4, Integer(LSet.GetFrame(262).GetPixel(17, 14)));
end;

procedure TTestXcomModSprites.LeArmatureDiTftdSenzaIonNonDovrebberoRidipingereIlCorpo;
begin
  Assert.AreEqual(153, Integer(Fixed('TDXCOM_1.PCK', 280, function(AIndex: Integer): Byte begin Result := 153; end,
    10, 4, 3)));
end;

procedure TTestXcomModSprites.UnSetDiTftdMoltoCortoNonDovrebbeFallire;
begin
  // the frames of the chests are missing: only the palette of the ion armor is fixed
  Assert.AreEqual(128 + 12, Integer(Fixed('TDXCOM_2.PCK', 5, function(AIndex: Integer): Byte begin Result := 153; end,
    2, 4, 3)));
end;

procedure TTestXcomModSprites.LArmaturaPersonaleDiUfoDovrebbeAvereICapelliChiari;
var
  LFill: TFrameFill;
begin
  // the chest frames 32 to 39: rows 6 to 8 above the cutoff 101 and row 9 above 102 take the hair color of the man
  LFill := function(AIndex: Integer): Byte begin Result := 105; end;
  Assert.AreEqual(9 * 16 + (105 and 15) - 6, Integer(Fixed('XCOM_1.PCK', 270, LFill, 33, 4, 7)));
  Assert.AreEqual(9 * 16 + (105 and 15) - 6, Integer(FSprites.SurfaceSet('XCOM_1.PCK').GetFrame(33).GetPixel(4, 9)));
  Assert.AreEqual(105, Integer(FSprites.SurfaceSet('XCOM_1.PCK').GetFrame(33).GetPixel(4, 10)));
  Assert.AreEqual(105, Integer(FSprites.SurfaceSet('XCOM_1.PCK').GetFrame(33).GetPixel(4, 5)));
end;

procedure TTestXcomModSprites.LaCadutaDiUfoDovrebbeCambiareIlVisoNelleColonneDelCapo;
begin
  // the fall frames 264 to 266: rows 0 to 23 and columns 11 to 19 only
  Assert.AreEqual(9 * 16 + (105 and 15) - 6, Integer(Fixed('XCOM_1.PCK', 270, function(AIndex: Integer): Byte
    begin Result := 105; end, 264, 12, 5)));
  Assert.AreEqual(105, Integer(FSprites.SurfaceSet('XCOM_1.PCK').GetFrame(264).GetPixel(5, 5)));
  Assert.AreEqual(105, Integer(FSprites.SurfaceSet('XCOM_1.PCK').GetFrame(264).GetPixel(12, 30)));
end;

procedure TTestXcomModSprites.UnSetDiUfoMoltoCortoNonDovrebbeFallire;
begin
  Assert.AreEqual(105, Integer(Fixed('XCOM_1.PCK', 3, function(AIndex: Integer): Byte begin Result := 105; end,
    1, 4, 7)));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomModSprites);

end.
