{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - RE_RegisterFont        }
{                                                                              }
{  The fontInfo_t written in the memory of the module from a .dat made for the }
{  test (the reading of the file is TGuiFontRegistry of IdTech4\Gui, with its  }
{  own parity on tr_font.c), the rules of tr_font.c around it (12 points for a }
{  size that is not positive, a copy for a font already read, six at most, the }
{  memory untouched without a file, R_DoneFreeType), the glyph handles of      }
{  RE_RegisterShaderNoMip through the host adapter, and the three fonts of     }
{  Team Arena in mp-pak0.pk3 of OpenArena                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.FontRegistrar;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3FontRegistrar = class
  public
    [Test]
    procedure DovrebbeScrivereIlFontNellaMemoriaDelModulo;
    [Test]
    procedure DovrebbeLeggereIl12SeLaGrandezzaNonEPositiva;
    [Test]
    procedure DovrebbeCopiareUnFontGiaLettoSenzaRegistrareDiNuovo;
    [Test]
    procedure SenzaFileNonDovrebbeToccareLaMemoria;
    [Test]
    procedure NonDovrebbeLeggerePiuDiSeiFont;
    [Test]
    procedure DovrebbeDimenticareIFontConClear;
    [Test]
    procedure LAdattatoreDovrebbeDareAiGlifiGliHandleDelModulo;
    [Test]
    [Category('OpenArena')]
    procedure DovrebbeLeggereIFontDiTeamArena;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Qvm.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.ClientRecordingRenderer, DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Gui.Font.Types,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Factory, DelphiDoom.Q3Render.Font.Assets,
  DelphiDoom.Q3Render.Font.Registrar, DelphiDoom.Q3Render.Host.Adapter, DelphiDoom.Q3Render.System,
  DelphiDoom.Tests.Q3Render.Support;

const
  FONT_ADDRESS = 4096;
  FILE_GLYPH_HANDLE = 999;

/// <summary>
///   A fontImage_N.dat of 20548 bytes: glyph i has height i, top 2 * i, s = i / 256, the handle 999 and the shader
///   name "fonts/test_N_i"; the glyph scale is 1 / N and the name in the file is "from the file"
/// </summary>
function DatBytes(APointSize: Integer): TBytes;
var
  LGlyph: TGuiGlyph;
  LIndex, LOffset: Integer;
  LScale: Single;
  LName: AnsiString;
begin
  SetLength(Result, GUI_FONT_FILE_SIZE);
  FillChar(Result[0], Length(Result), 0);
  LOffset := 0;
  for LIndex := 0 to GUI_GLYPHS_PER_FONT - 1 do
  begin
    LGlyph := Default(TGuiGlyph);
    LGlyph.Height := LIndex;
    LGlyph.Top := 2 * LIndex;
    LGlyph.S := LIndex / 256;
    LGlyph.Glyph := FILE_GLYPH_HANDLE;
    LName := AnsiString(Format('fonts/test_%d_%d', [APointSize, LIndex]));
    Move(LName[1], LGlyph.ShaderName[0], Length(LName));
    Move(LGlyph, Result[LOffset], SizeOf(LGlyph));
    Inc(LOffset, SizeOf(LGlyph));
  end;
  LScale := 1 / APointSize;
  Move(LScale, Result[LOffset], SizeOf(Single));
  Inc(LOffset, SizeOf(Single));
  LName := 'from the file';
  Move(LName[1], Result[LOffset], Length(LName));
end;

/// <summary>The glyph AIndex of the fontInfo_t at FONT_ADDRESS</summary>
function GlyphAt(const AMemory: IQvmMemory; AIndex: Integer): TGuiGlyph;
var
  LBytes: TBytes;
begin
  LBytes := AMemory.ReadBytes(FONT_ADDRESS + AIndex * SizeOf(TGuiGlyph), SizeOf(TGuiGlyph));
  Move(LBytes[0], Result, SizeOf(TGuiGlyph));
end;

function NameAt(const AMemory: IQvmMemory): AnsiString;
begin
  Result := AMemory.ReadString(FONT_ADDRESS + GUI_GLYPHS_PER_FONT * SizeOf(TGuiGlyph) + SizeOf(Single));
end;

function ScaleAt(const AMemory: IQvmMemory): Single;
var
  LBits: Integer;
begin
  LBits := AMemory.ReadInt32(FONT_ADDRESS + GUI_GLYPHS_PER_FONT * SizeOf(TGuiGlyph));
  Result := PSingle(@LBits)^;
end;

type
  /// <summary>Files with fonts of 12, 16, 20, 24, 28, 32 and 36 points and a counter of shader registrations</summary>
  TFontRig = class
  strict private
    FFiles: TMemoryFiles;
    FKeep: IQ3RenderFiles;
    FMemory: IQvmMemory;
    FRegistrations: Integer;
    FRegistrar: TQ3FontRegistrar;
  public
    constructor Create;
    destructor Destroy; override;
    property Memory: IQvmMemory read FMemory;
    property Registrar: TQ3FontRegistrar read FRegistrar;
    property Registrations: Integer read FRegistrations;
  end;

constructor TFontRig.Create;
var
  LSize: Integer;
begin
  inherited Create;
  FFiles := TMemoryFiles.Create;
  FKeep := FFiles;
  LSize := 12;
  while LSize <= 36 do
  begin
    FFiles.Add(Format('fonts/fontImage_%d.dat', [LSize]), DatBytes(LSize));
    Inc(LSize, 4);
  end;
  FMemory := TFlatMemory.Create;
  FRegistrar := TQ3FontRegistrar.Create(FKeep,
    function(const AName: AnsiString): Integer
    begin
      Inc(FRegistrations);
      Result := 100 + FRegistrations;
    end, nil);
end;

destructor TFontRig.Destroy;
begin
  FRegistrar.Free;
  inherited Destroy;
end;

procedure TTestQ3FontRegistrar.DovrebbeScrivereIlFontNellaMemoriaDelModulo;
var
  LRig: TFontRig;
  LGlyph: TGuiGlyph;
begin
  LRig := TFontRig.Create;
  try
    Assert.IsTrue(LRig.Registrar.Register(LRig.Memory, 'fonts/arial.ttf', 16, FONT_ADDRESS));
    LGlyph := GlyphAt(LRig.Memory, 65);
    Assert.AreEqual(65, LGlyph.Height);
    Assert.AreEqual(130, LGlyph.Top);
    Assert.AreEqual<Single>(65 / 256, LGlyph.S);
    // glyphs 0 to 254 get the handle of RE_RegisterShaderNoMip, in order; the loop stops before GLYPH_END
    Assert.AreEqual(100 + 66, LGlyph.Glyph);
    Assert.AreEqual(FILE_GLYPH_HANDLE, GlyphAt(LRig.Memory, 255).Glyph);
    Assert.AreEqual(255, LRig.Registrations);
    Assert.AreEqual(AnsiString('fonts/test_16_65'), AnsiString(PAnsiChar(@LGlyph.ShaderName[0])));
    Assert.AreEqual<Single>(1 / 16, ScaleAt(LRig.Memory));
    // Q_strncpyz(font->name, name): the name of the file, not the one in it
    Assert.AreEqual(AnsiString('fonts/fontImage_16.dat'), NameAt(LRig.Memory));
    Assert.AreEqual(1, LRig.Registrar.Count);
  finally
    LRig.Free;
  end;
end;

procedure TTestQ3FontRegistrar.DovrebbeLeggereIl12SeLaGrandezzaNonEPositiva;
var
  LRig: TFontRig;
begin
  LRig := TFontRig.Create;
  try
    Assert.IsTrue(LRig.Registrar.Register(LRig.Memory, '', 0, FONT_ADDRESS));
    Assert.AreEqual(AnsiString('fonts/fontImage_12.dat'), NameAt(LRig.Memory));
    Assert.AreEqual<Single>(1 / 12, ScaleAt(LRig.Memory));
  finally
    LRig.Free;
  end;
end;

procedure TTestQ3FontRegistrar.DovrebbeCopiareUnFontGiaLettoSenzaRegistrareDiNuovo;
var
  LRig: TFontRig;
  LFirst: TBytes;
begin
  LRig := TFontRig.Create;
  try
    LRig.Registrar.Register(LRig.Memory, 'a', 20, FONT_ADDRESS);
    LFirst := LRig.Memory.ReadBytes(FONT_ADDRESS, GUI_FONT_FILE_SIZE);
    LRig.Memory.Fill(FONT_ADDRESS, 0, GUI_FONT_FILE_SIZE);
    Assert.IsTrue(LRig.Registrar.Register(LRig.Memory, 'b', 20, FONT_ADDRESS));
    Assert.AreEqual(255, LRig.Registrations, 'the copy of registeredFont registers no shader');
    Assert.AreEqual(1, LRig.Registrar.FontCount);
    Assert.IsTrue(CompareMem(@LFirst[0], LRig.Memory.Range(FONT_ADDRESS, GUI_FONT_FILE_SIZE), GUI_FONT_FILE_SIZE));
  finally
    LRig.Free;
  end;
end;

procedure TTestQ3FontRegistrar.SenzaFileNonDovrebbeToccareLaMemoria;
var
  LRig: TFontRig;
begin
  LRig := TFontRig.Create;
  try
    LRig.Memory.Fill(FONT_ADDRESS, $AB, GUI_FONT_FILE_SIZE);
    // no fontImage_14.dat and no FreeType: "RE_RegisterFont: FreeType code not available", font as it was
    Assert.IsFalse(LRig.Registrar.Register(LRig.Memory, 'a', 14, FONT_ADDRESS));
    Assert.AreEqual($AB, Integer(LRig.Memory.ReadByte(FONT_ADDRESS)));
    Assert.AreEqual($AB, Integer(LRig.Memory.ReadByte(FONT_ADDRESS + GUI_FONT_FILE_SIZE - 1)));
    Assert.AreEqual(0, LRig.Registrar.Count);
  finally
    LRig.Free;
  end;
end;

procedure TTestQ3FontRegistrar.NonDovrebbeLeggerePiuDiSeiFont;
var
  LRig: TFontRig;
  LSize: Integer;
begin
  LRig := TFontRig.Create;
  try
    LSize := 12;
    while LSize <= 32 do
    begin
      Assert.IsTrue(LRig.Registrar.Register(LRig.Memory, 'a', LSize, FONT_ADDRESS), IntToStr(LSize));
      Inc(LSize, 4);
    end;
    Assert.AreEqual(GUI_MAX_FONTS, LRig.Registrar.FontCount);
    // "Too many fonts registered already": not even a font read before (the check comes before the search)
    Assert.IsFalse(LRig.Registrar.Register(LRig.Memory, 'a', 36, FONT_ADDRESS));
    Assert.IsFalse(LRig.Registrar.Register(LRig.Memory, 'a', 12, FONT_ADDRESS));
  finally
    LRig.Free;
  end;
end;

procedure TTestQ3FontRegistrar.DovrebbeDimenticareIFontConClear;
var
  LRig: TFontRig;
begin
  LRig := TFontRig.Create;
  try
    LRig.Registrar.Register(LRig.Memory, 'a', 12, FONT_ADDRESS);
    LRig.Registrar.Clear;
    Assert.AreEqual(0, LRig.Registrar.FontCount);
    // read again: the shaders of the glyphs are registered again
    LRig.Registrar.Register(LRig.Memory, 'a', 12, FONT_ADDRESS);
    Assert.AreEqual(2 * 255, LRig.Registrations);
  finally
    LRig.Free;
  end;
end;

procedure TTestQ3FontRegistrar.LAdattatoreDovrebbeDareAiGlifiGliHandleDelModulo;
var
  LFiles: TMemoryFiles;
  LKeep: IQ3RenderFiles;
  LRecorder: TQ3RecordingRenderer;
  LRecorderIntf: IQ3HostRenderer;
  LMemory: IQvmMemory;
  LStream: TMemoryStream;
  LRenderer: IQ3HostRenderer;
  LBase: IQ3RenderSystem;
  LGlyph: TGuiGlyph;
begin
  LFiles := TMemoryFiles.Create;
  LKeep := LFiles;
  LFiles.Add('fonts/fontImage_12.dat', DatBytes(12));
  // the image of glyph 66 only: a TGA of one pixel
  LFiles.Add('fonts/test_12_66.tga', TBytes.Create(0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 32, 0, 0, 0, 0, 0));
  LRecorder := TQ3RecordingRenderer.Create;
  LRecorderIntf := LRecorder;
  LMemory := TFlatMemory.Create;
  LStream := TMemoryStream.Create;
  try
    // the tables of the test, with the files that the fonts are read from
    LBase := TTestSupport.BuildSystem(LKeep, []);
    LRenderer := TQ3RenderFactory.CreateRenderingHostRenderer(LRecorderIntf, TQ3RenderSystem.Create(LBase.Images,
      LBase.Shaders, LBase.Models, LBase.WorldLoader, LBase.Skins, LKeep), TGlCallRecorder.Create(LStream), nil,
      function: Integer
      begin
        Result := 0;
      end);
    LRenderer.RegisterFont(LMemory, 'fonts/arial.ttf', 12, FONT_ADDRESS);
    Assert.AreEqual(1, LRecorder.CallCount('RegisterFont'), 'the recorder still counts the call');
    Assert.AreEqual(255, LRecorder.CallCount('RegisterShaderNoMip'));
    Assert.AreEqual(1, (LRenderer as TQ3HostRendererAdapter).FontCount);
    // the handle of a glyph is the one the module would get asking for the shader itself (the recorder gives the
    // same handle to the same name)
    LGlyph := GlyphAt(LMemory, 66);
    Assert.AreNotEqual(0, LGlyph.Glyph);
    Assert.AreEqual(LRenderer.RegisterShaderNoMip('fonts/test_12_66'), LGlyph.Glyph);
    // a glyph whose image is not there is a defective shader: RE_RegisterShaderNoMip answers 0, as in the C
    Assert.AreEqual(0, GlyphAt(LMemory, 65).Glyph);
    LRenderer := nil;
  finally
    LStream.Free;
  end;
end;

procedure TTestQ3FontRegistrar.DovrebbeLeggereIFontDiTeamArena;
var
  LFolder: string;
  LMemory: IQvmMemory;
  LRegistrar: TQ3FontRegistrar;
  LNames: TStringList;
  LSize: Integer;
begin
  LFolder := TTestSupport.OpenArenaFolder;
  LMemory := TFlatMemory.Create;
  LNames := TStringList.Create;
  LRegistrar := TQ3FontRegistrar.Create(TQ3RenderFactory.CreateFiles(TTestSupport.OpenArenaFiles(LFolder,
    'missionpack')),
    function(const AName: AnsiString): Integer
    begin
      if LNames.IndexOf(string(AName)) < 0 then
        LNames.Add(string(AName));
      Result := LNames.IndexOf(string(AName)) + 1;
    end, nil);
  try
    // the three fonts of ui_main.c and cg_main.c of Team Arena: 12, 16 and 20 points (mp-pak0.pk3)
    LSize := 12;
    while LSize <= 20 do
    begin
      LMemory.Fill(FONT_ADDRESS, 0, GUI_FONT_FILE_SIZE);
      Assert.IsTrue(LRegistrar.Register(LMemory, 'fonts/font', LSize, FONT_ADDRESS), IntToStr(LSize));
      Assert.AreEqual(AnsiString(Format('fonts/fontImage_%d.dat', [LSize])), NameAt(LMemory));
      Assert.IsTrue(ScaleAt(LMemory) > 0, 'glyphScale');
      Assert.IsTrue(GlyphAt(LMemory, Ord('A')).ImageWidth > 0, 'the A has a width');
      Inc(LSize, 4);
    end;
    // the glyphs of a font are in its pages (fontImage_<page>_<size>)
    Assert.IsTrue(LNames.Count >= 3, LNames.Text);
    Assert.IsTrue(Pos('fonts/fontimage_', LowerCase(LNames.Text)) > 0, LNames.Text);
  finally
    LRegistrar.Free;
    LNames.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3FontRegistrar);

end.
