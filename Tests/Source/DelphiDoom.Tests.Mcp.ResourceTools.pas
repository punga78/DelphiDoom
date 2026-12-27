{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - strumenti delle risorse (fetta 3)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.ResourceTools;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DUnitX.TestFramework,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.ToolRegistry.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpResourceTools = class
  strict private
    FBase: string;
    FRoot: string;
    FReadOnly: string;
    FTools: IMcpToolRegistry;
    function Call(const ATool, AArguments: string): TJSONObject;
    function CallError(const ATool, AArguments: string): string;
    function OpenWad(const AName: string): IWadSource;
    function LumpNames(const AName: string): string;
    function LumpData(const AName, ALump: string): TBytes;
    procedure WriteFile(const AName: string; const ABytes: TBytes);
    function ReadFile(const AName: string): TBytes;
    function SpritePicture: TBytes;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeElencareGliStrumentiNuovi;
    [Test]
    procedure DovrebbeImportareUnoSpriteEDarloIndietroUguale;
    [Test]
    procedure DovrebbeImportareUnFlatTraIMarcatoriDeiFlat;
    [Test]
    procedure DovrebbeEsportareDaUnWadDiSolaLettura;
    [Test]
    procedure DovrebbeRifiutareDiScrivereFuoriDallAreaDiLavoro;
    [Test]
    procedure DovrebbeRifiutareDiScrivereNellaCartellaDiSolaLettura;
    [Test]
    procedure DovrebbeRifiutareUnNomeDiSpriteSbagliato;
    [Test]
    procedure DovrebbeCreareLaPaletteEUsarla;
    [Test]
    procedure DovrebbeImportareUnSuonoEDarloIndietroUguale;
    [Test]
    procedure DovrebbeImportareUnaMusicaMidiComeMus;
    [Test]
    procedure DovrebbeCompilareLoScriptNelBehaviorDellaMappa;
    [Test]
    procedure DovrebbeNonScrivereNullaSeLoScriptHaErrori;
    [Test]
    procedure DovrebbeNonScrivereLUscitaSeLaMappaManca;
    [Test]
    procedure DovrebbeRifiutareUnGiocoDDScriptFuoriDallElenco;
    [Test]
    procedure DovrebbeRifiutareUnaMappaPerDDScript;
    [Test]
    procedure DovrebbeDareIByteDelGolden;
  end;

implementation

uses
  System.IOUtils,
  System.Generics.Collections,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Factory,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Factory,
  DelphiDoom.Mcp.LumpData,
  DelphiDoom.Mcp.PaletteColors,
  DelphiDoom.Tests.Mcp.ResourceData;

const
  SPRITE_WIDTH = 6;
  SPRITE_HEIGHT = 5;
  // FNV-1a of the lumps that the calls of DovrebbeDareIByteDelGolden write, one after the other
  RESOURCES_GOLDEN = Cardinal($92E700C7);

{ TTestMcpResourceTools }

procedure TTestMcpResourceTools.Setup;
var
  LOptions: TMcpOptions;
  LBuilder: IWadBuilder;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-res-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'work');
  FReadOnly := TPath.Combine(FBase, 'iwad');
  TDirectory.CreateDirectory(FRoot);
  TDirectory.CreateDirectory(FReadOnly);
  LOptions := Default(TMcpOptions);
  LOptions.WorkspaceRoot := FRoot;
  LOptions.ReadOnlyRoots := [FReadOnly];
  FTools := TMcpFactory.CreateTools(TMcpFactory.CreateWorkspace(LOptions), TMcpFactory.CreateWadLibrary);
  // an IWAD of the test in the read-only folder: a flat between F_START and F_END
  LBuilder := TWadFactory.CreateBuilder(TWadKind.IWad);
  LBuilder.AddLump('F_START', nil);
  LBuilder.AddLump('FLOOR', TBytes.Create(1));
  LBuilder.AddLump('F_END', nil);
  LBuilder.SaveToFile(TPath.Combine(FReadOnly, 'test.wad'));
end;

procedure TTestMcpResourceTools.TearDown;
begin
  FTools := nil;
  TDirectory.Delete(FBase, True);
end;

function TTestMcpResourceTools.Call(const ATool, AArguments: string): TJSONObject;
var
  LArguments: TJSONObject;
begin
  LArguments := TJSONObject.ParseJSONValue(AArguments) as TJSONObject;
  try
    Result := TJSONObject.ParseJSONValue(FTools.Find(ATool).Execute(LArguments)) as TJSONObject;
  finally
    LArguments.Free;
  end;
end;

function TTestMcpResourceTools.CallError(const ATool, AArguments: string): string;
begin
  Result := '';
  try
    Call(ATool, AArguments).Free;
  except
    on E: Exception do
      Result := E.Message;
  end;
end;

function TTestMcpResourceTools.OpenWad(const AName: string): IWadSource;
var
  LPath: string;
begin
  LPath := TPath.Combine(FRoot, AName);
  Result := TWadFactory.OpenBytes(LPath, TFile.ReadAllBytes(LPath));
end;

function TTestMcpResourceTools.LumpNames(const AName: string): string;
var
  LSource: IWadSource;
  LIndex: Integer;
begin
  LSource := OpenWad(AName);
  Result := '';
  for LIndex := 0 to LSource.Count - 1 do
    Result := Result + LSource.Entries[LIndex].Name + ' ';
  Result := Trim(Result);
end;

function TTestMcpResourceTools.LumpData(const AName, ALump: string): TBytes;
var
  LSource: IWadSource;
  LIndex: Integer;
begin
  LSource := OpenWad(AName);
  for LIndex := LSource.Count - 1 downto 0 do
    if SameText(LSource.Entries[LIndex].Name, ALump) then
      Exit(LSource.ReadEntry(LIndex));
  Result := nil;
  Assert.Fail('manca il lump ' + ALump);
end;

procedure TTestMcpResourceTools.WriteFile(const AName: string; const ABytes: TBytes);
begin
  TFile.WriteAllBytes(TPath.Combine(FRoot, AName), ABytes);
end;

function TTestMcpResourceTools.ReadFile(const AName: string): TBytes;
begin
  Result := TFile.ReadAllBytes(TPath.Combine(FRoot, AName));
end;

function TTestMcpResourceTools.SpritePicture: TBytes;
var
  LPalette: TBytes;
  LIndices: TArray<Integer>;
  LPixel: Integer;
begin
  LPalette := TMcpTestResources.DoomPalette;
  LIndices := TMcpTestResources.UniqueIndices(LPalette, SPRITE_WIDTH * SPRITE_HEIGHT);
  SetLength(Result, 4 * SPRITE_WIDTH * SPRITE_HEIGHT);
  for LPixel := 0 to SPRITE_WIDTH * SPRITE_HEIGHT - 1 do
    if LPixel mod 4 = 1 then
      FillChar(Result[4 * LPixel], 4, 0)
    else
    begin
      Result[4 * LPixel] := LPalette[3 * LIndices[LPixel] + 2];
      Result[4 * LPixel + 1] := LPalette[3 * LIndices[LPixel] + 1];
      Result[4 * LPixel + 2] := LPalette[3 * LIndices[LPixel]];
      Result[4 * LPixel + 3] := $FF;
    end;
end;

procedure TTestMcpResourceTools.DovrebbeElencareGliStrumentiNuovi;
var
  LName: string;
begin
  for LName in ['image_import', 'image_export', 'palette_create', 'sound_import', 'sound_export', 'music_import',
    'script_compile'] do
  begin
    Assert.IsNotNull(FTools.Find(LName), LName);
    Assert.IsNotNull(TJSONObject.ParseJSONValue(FTools.Find(LName).GetInputSchema), 'schema ' + LName);
  end;
end;

procedure TTestMcpResourceTools.DovrebbeImportareUnoSpriteEDarloIndietroUguale;
var
  LPicture: TBytes;
  LResult: TJSONObject;
  LWidth: Integer;
  LHeight: Integer;
  LPixels: TBytes;
begin
  LPicture := SpritePicture;
  WriteFile('troo.png', TMcpTestResources.PngFromBgra(LPicture, SPRITE_WIDTH, SPRITE_HEIGHT));
  LResult := Call('image_import', '{"path":"res.wad","name":"trooa1","kind":"sprite","source":"troo.png"}');
  try
    Assert.AreEqual('TROOA1', LResult.GetValue<string>('name'));
    Assert.IsTrue(LResult.GetValue<Boolean>('markersAdded'));
    Assert.AreEqual(3, LResult.GetValue<Integer>('leftOffset'));
    Assert.AreEqual(5, LResult.GetValue<Integer>('topOffset'));
    Assert.AreEqual(0, LResult.GetValue<Integer>('approximatedPixels'));
  finally
    LResult.Free;
  end;
  Assert.AreEqual('SS_START TROOA1 SS_END', LumpNames('res.wad'));

  LResult := Call('image_export', '{"path":"res.wad","name":"TROOA1","output":"back.png"}');
  try
    Assert.AreEqual('patch', LResult.GetValue<string>('kind'));
    Assert.AreEqual(3, LResult.GetValue<Integer>('leftOffset'));
  finally
    LResult.Free;
  end;
  LPixels := TMcpTestResources.DecodePng(ReadFile('back.png'), LWidth, LHeight);
  Assert.AreEqual(Integer(Length(LPicture)), Integer(Length(LPixels)));
  Assert.IsTrue(CompareMem(@LPicture[0], @LPixels[0], Length(LPicture)), 'lo sprite non e'' lo stesso');
end;

procedure TTestMcpResourceTools.DovrebbeImportareUnFlatTraIMarcatoriDeiFlat;
var
  LFlat: TBytes;
  LIndex: Integer;
  LResult: TJSONObject;
begin
  SetLength(LFlat, 4096);
  for LIndex := 0 to High(LFlat) do
    LFlat[LIndex] := Byte(LIndex mod 251);
  WriteFile('grass.png', TMcpTestResources.PngFromIndices(LFlat, 64, 64, TMcpTestResources.DoomPalette));
  Call('image_import', '{"path":"res.wad","name":"GRASS1","kind":"flat","source":"grass.png"}').Free;
  Assert.AreEqual('FF_START GRASS1 FF_END', LumpNames('res.wad'));
  Assert.IsTrue(CompareMem(@LFlat[0], @LumpData('res.wad', 'GRASS1')[0], 4096), 'il flat non e'' lo stesso');
  LResult := Call('image_export', '{"path":"res.wad","name":"GRASS1","returnData":true}');
  try
    Assert.AreEqual('flat', LResult.GetValue<string>('kind'));
    Assert.AreEqual(64, LResult.GetValue<Integer>('width'));
    Assert.IsTrue(LResult.GetValue<string>('base64') <> '');
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpResourceTools.DovrebbeEsportareDaUnWadDiSolaLettura;
var
  LResult: TJSONObject;
begin
  // the flat of the IWAD is 1 byte: too short for a flat, the export is an error, and the IWAD is read only
  Assert.IsTrue(CallError('image_export', '{"path":"' + StringReplace(TPath.Combine(FReadOnly, 'test.wad'), '\',
    '\\', [rfReplaceAll]) + '","name":"FLOOR","returnData":true}').Contains('4096'));
  LResult := Call('wad_info', '{"path":"' + StringReplace(TPath.Combine(FReadOnly, 'test.wad'), '\', '\\',
    [rfReplaceAll]) + '"}');
  LResult.Free;
end;

procedure TTestMcpResourceTools.DovrebbeRifiutareDiScrivereFuoriDallAreaDiLavoro;
begin
  WriteFile('troo.png', TMcpTestResources.PngFromBgra(SpritePicture, SPRITE_WIDTH, SPRITE_HEIGHT));
  Assert.AreNotEqual('', CallError('image_import', '{"path":"..\\out.wad","name":"TROOA1","source":"troo.png"}'));
  Assert.IsFalse(TFile.Exists(TPath.Combine(FBase, 'out.wad')));
  Assert.AreNotEqual('', CallError('sound_export',
    '{"path":"res.wad","name":"DSX","output":"..\\x.wav"}'));
end;

procedure TTestMcpResourceTools.DovrebbeRifiutareDiScrivereNellaCartellaDiSolaLettura;
var
  LBefore: TBytes;
begin
  LBefore := TFile.ReadAllBytes(TPath.Combine(FReadOnly, 'test.wad'));
  WriteFile('troo.png', TMcpTestResources.PngFromBgra(SpritePicture, SPRITE_WIDTH, SPRITE_HEIGHT));
  Assert.AreNotEqual('', CallError('image_import', '{"path":"' + StringReplace(TPath.Combine(FReadOnly,
    'test.wad'), '\', '\\', [rfReplaceAll]) + '","name":"TROOA1","source":"troo.png"}'));
  Assert.AreEqual(TMcpTestResources.Fnv1a(LBefore),
    TMcpTestResources.Fnv1a(TFile.ReadAllBytes(TPath.Combine(FReadOnly, 'test.wad'))));
end;

procedure TTestMcpResourceTools.DovrebbeRifiutareUnNomeDiSpriteSbagliato;
begin
  WriteFile('troo.png', TMcpTestResources.PngFromBgra(SpritePicture, SPRITE_WIDTH, SPRITE_HEIGHT));
  Assert.Contains(CallError('image_import', '{"path":"res.wad","name":"TROOPER","kind":"sprite",' +
    '"source":"troo.png"}'), 'sprite');
  Assert.IsFalse(TFile.Exists(TPath.Combine(FRoot, 'res.wad')));
end;

procedure TTestMcpResourceTools.DovrebbeCreareLaPaletteEUsarla;
var
  LPalette: TBytes;
  LPlaypal: TBytes;
  LResult: TJSONObject;
  LGray: TBytes;
  LIndex: Integer;
begin
  // a gray ramp as base palette, from a palette PNG
  SetLength(LGray, 768);
  for LIndex := 0 to 255 do
  begin
    LGray[3 * LIndex] := LIndex;
    LGray[3 * LIndex + 1] := LIndex;
    LGray[3 * LIndex + 2] := LIndex;
  end;
  WriteFile('gray.png', TMcpTestResources.PngFromIndices(TBytes.Create(0), 1, 1, LGray));
  LResult := Call('palette_create', '{"path":"pal.wad","source":"gray.png"}');
  try
    Assert.AreEqual(14, LResult.GetValue<Integer>('palettes'));
  finally
    LResult.Free;
  end;
  Assert.AreEqual('PLAYPAL COLORMAP', LumpNames('pal.wad'));
  LPlaypal := LumpData('pal.wad', 'PLAYPAL');
  Assert.AreEqual(14 * 768, Integer(Length(LPlaypal)));
  Assert.IsTrue(CompareMem(@LGray[0], @LPlaypal[0], 768));
  Assert.AreEqual(34 * 256, Integer(Length(LumpData('pal.wad', 'COLORMAP'))));

  // with the gray palette a gray pixel keeps its value as index
  WriteFile('dot.png', TMcpTestResources.PngFromBgra(TBytes.Create(77, 77, 77, $FF), 1, 1));
  Call('image_import', '{"path":"pal.wad","name":"DOT","source":"dot.png","paletteWad":"pal.wad"}').Free;
  Assert.AreEqual(77, Integer(LumpData('pal.wad', 'DOT')[12 + 3]));

  LResult := Call('palette_create', '{"path":"hex.wad","palette":"hexen","profile":"hexen","colormap":false}');
  try
    Assert.AreEqual(28, LResult.GetValue<Integer>('palettes'));
  finally
    LResult.Free;
  end;
  LPalette := TMcpPaletteColors.FromGame('hexen');
  Assert.AreEqual('PLAYPAL', LumpNames('hex.wad'));
  Assert.IsTrue(CompareMem(@LPalette[0], @LumpData('hex.wad', 'PLAYPAL')[0], 768));
end;

procedure TTestMcpResourceTools.DovrebbeImportareUnSuonoEDarloIndietroUguale;
var
  LSamples: TArray<SmallInt>;
  LIndex: Integer;
  LWav: TBytes;
  LResult: TJSONObject;
begin
  SetLength(LSamples, 200);
  for LIndex := 0 to High(LSamples) do
    LSamples[LIndex] := SmallInt(((LIndex * 11) mod 256 - 128) * 256);
  LWav := TMcpTestResources.Wav16(LSamples, 1, 11025);
  LResult := Call('sound_import', '{"path":"res.wad","name":"DSBOOM","base64":"' +
    TMcpLumpData.Encode(LWav, 'base64') + '"}');
  try
    Assert.AreEqual(11025, LResult.GetValue<Integer>('sampleRate'));
    Assert.AreEqual(200, LResult.GetValue<Integer>('samples'));
    Assert.AreEqual(8 + 200 + 32, LResult.GetValue<Integer>('size'));
  finally
    LResult.Free;
  end;
  Call('sound_export', '{"path":"res.wad","name":"DSBOOM","output":"boom.wav"}').Free;
  Assert.AreEqual(TMcpTestResources.Fnv1a(LWav), TMcpTestResources.Fnv1a(ReadFile('boom.wav')));
end;

procedure TTestMcpResourceTools.DovrebbeImportareUnaMusicaMidiComeMus;
var
  LResult: TJSONObject;
  LLump: TBytes;
begin
  WriteFile('song.mid', TMcpTestResources.SimpleMidi);
  LResult := Call('music_import', '{"path":"res.wad","name":"D_RUNNIN","source":"song.mid"}');
  try
    Assert.AreEqual('midi', LResult.GetValue<string>('sourceFormat'));
    Assert.AreEqual('mus', LResult.GetValue<string>('format'));
  finally
    LResult.Free;
  end;
  LLump := LumpData('res.wad', 'D_RUNNIN');
  Assert.AreEqual('MUS'#$1A, TEncoding.ANSI.GetString(LLump, 0, 4));
  Assert.Contains(CallError('music_import', '{"path":"res.wad","name":"D_X","source":"song.mid",' +
    '"format":"wav"}'), 'mus or midi');
end;

procedure TTestMcpResourceTools.DovrebbeCompilareLoScriptNelBehaviorDellaMappa;
var
  LBuilder: IWadBuilder;
  LResult: TJSONObject;
begin
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.AddLump('MAP01', nil);
  LBuilder.AddLump('THINGS', nil);
  LBuilder.AddLump('LINEDEFS', nil);
  LBuilder.AddLump('BEHAVIOR', TBytes.Create(1, 2, 3));
  LBuilder.AddLump('OTHER', nil);
  LBuilder.SaveToFile(TPath.Combine(FRoot, 'hexen.wad'));
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'acs'));
  TFile.WriteAllText(TPath.Combine(FRoot, 'acs\defs.acs'), '#define START 1'#13#10);
  TFile.WriteAllText(TPath.Combine(FRoot, 'acs\map01.acs'), '#include "defs.acs"'#13#10 +
    'script START OPEN { delay(1); }'#13#10);
  LResult := Call('script_compile', '{"language":"acs","source":"acs/map01.acs","path":"hexen.wad","map":"map01",' +
    '"output":"map01.o"}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('compiled'));
    Assert.AreEqual(0, LResult.GetValue<Integer>('errorCount'));
    Assert.AreEqual(3, LResult.GetValue<TJSONObject>('wad').GetValue<Integer>('index'));
  finally
    LResult.Free;
  end;
  Assert.AreEqual('MAP01 THINGS LINEDEFS BEHAVIOR OTHER', LumpNames('hexen.wad'));
  Assert.AreEqual(TMcpTestResources.Fnv1a(ReadFile('map01.o')),
    TMcpTestResources.Fnv1a(LumpData('hexen.wad', 'BEHAVIOR')));
  Assert.AreEqual('ACS'#0, TEncoding.ANSI.GetString(ReadFile('map01.o'), 0, 4));
end;

procedure TTestMcpResourceTools.DovrebbeNonScrivereNullaSeLoScriptHaErrori;
var
  LResult: TJSONObject;
  LMessage: TJSONObject;
begin
  LResult := Call('script_compile', '{"language":"acs","text":"int m;\n\nscript 1 (void)\n{\n  m = + ;\n}\n",' +
    '"output":"bad.o"}');
  try
    Assert.IsFalse(LResult.GetValue<Boolean>('compiled'));
    Assert.AreEqual(1, LResult.GetValue<Integer>('errorCount'));
    LMessage := LResult.GetValue<TJSONArray>('messages').Items[0] as TJSONObject;
    Assert.AreEqual(5, LMessage.GetValue<Integer>('line'));
    Assert.AreEqual('error', LMessage.GetValue<string>('kind'));
  finally
    LResult.Free;
  end;
  Assert.IsFalse(TFile.Exists(TPath.Combine(FRoot, 'bad.o')));
end;

procedure TTestMcpResourceTools.DovrebbeNonScrivereLUscitaSeLaMappaManca;
var
  LBuilder: IWadBuilder;
begin
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.AddLump('OTHER', nil);
  LBuilder.SaveToFile(TPath.Combine(FRoot, 'nomap.wad'));
  // before the correction output was written and then the missing map was an error
  Assert.Contains(CallError('script_compile', '{"language":"acs","text":"script 1 (void) {}",' +
    '"output":"half.o","path":"nomap.wad","map":"MAP01"}'), 'no map');
  Assert.IsFalse(TFile.Exists(TPath.Combine(FRoot, 'half.o')), 'l''uscita e'' stata scritta');
end;

procedure TTestMcpResourceTools.DovrebbeRifiutareUnGiocoDDScriptFuoriDallElenco;
begin
  Assert.Contains(CallError('script_compile', '{"language":"ddscript","game":"..\\evil","text":"begin end."}'),
    'doom, heretic, hexen or strife');
  Assert.Contains(CallError('script_compile', '{"language":"ddscript","text":"begin end."}'), 'game');
  Assert.Contains(CallError('script_compile', '{"language":"acs","game":"doom","text":"script 1 (void) {}"}'),
    'no "game"');
  Assert.Contains(CallError('script_compile', '{"language":"lua","text":"x"}'), 'acs or ddscript');
end;

procedure TTestMcpResourceTools.DovrebbeRifiutareUnaMappaPerDDScript;
begin
  Assert.Contains(CallError('script_compile', '{"language":"ddscript","game":"doom","text":"begin end.",' +
    '"path":"x.wad","map":"MAP01"}'), 'BEHAVIOR');
  Assert.Contains(CallError('script_compile', '{"language":"acs","text":"script 1 (void) {}","map":"MAP01"}'),
    '"path"');
end;

procedure TTestMcpResourceTools.DovrebbeDareIByteDelGolden;
var
  LSamples: TArray<SmallInt>;
  LIndex: Integer;
  LAll: TBytes;
begin
  // the lumps that a sprite, a flat, a sound, a music and a script give: the same at 32 and 64 bit
  WriteFile('troo.png', TMcpTestResources.PngFromBgra(SpritePicture, SPRITE_WIDTH, SPRITE_HEIGHT));
  Call('image_import', '{"path":"g.wad","name":"TROOA1","kind":"sprite","source":"troo.png"}').Free;
  WriteFile('color.png', TMcpTestResources.PngFromBgra(TBytes.Create(10, 200, 30, $FF, 250, 5, 5, $FF,
    0, 0, 0, $FF, 128, 128, 128, $FF), 2, 2));
  Call('image_import', '{"path":"g.wad","name":"COLOR","source":"color.png","palette":"heretic"}').Free;
  SetLength(LSamples, 64);
  for LIndex := 0 to High(LSamples) do
    LSamples[LIndex] := SmallInt(LIndex * 997 - 30000);
  WriteFile('s.wav', TMcpTestResources.Wav16(LSamples, 2, 22050));
  Call('sound_import', '{"path":"g.wad","name":"DSX","source":"s.wav"}').Free;
  WriteFile('song.mid', TMcpTestResources.SimpleMidi);
  Call('music_import', '{"path":"g.wad","name":"D_X","source":"song.mid"}').Free;
  Call('script_compile', '{"language":"acs","text":"int m; script 1 OPEN { m = 3; delay(m); }","path":"g.wad",' +
    '"lump":"SCRIPTX"}').Free;
  LAll := LumpData('g.wad', 'TROOA1') + LumpData('g.wad', 'COLOR') + LumpData('g.wad', 'DSX') +
    LumpData('g.wad', 'D_X') + LumpData('g.wad', 'SCRIPTX');
  Assert.AreEqual(IntToHex(RESOURCES_GOLDEN, 8), IntToHex(TMcpTestResources.Fnv1a(LAll), 8));
end;

end.
