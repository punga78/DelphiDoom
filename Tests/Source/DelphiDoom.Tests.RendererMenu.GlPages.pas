{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineGlRendererMenuPages                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.RendererMenu.GlPages;

{$I Doom32.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.Engine.Renderer.MenuPages.Intf;

type
  /// <summary>
  ///   The values of the pages of the OpenGL renderer, as M_ChangeVoxelOptimization, M_ChangeTextureFiltering and
  ///   _ChangeFogDensity of the old m_menu; the tables are in TTestRendererMenuGolden
  /// </summary>
  [TestFixture]
  [Category('renderermenu')]
  TTestRendererMenuGlPages = class(TObject)
  strict private
    FPages: IEngineRendererMenuPages;
    function IdOf(const AName: string): Integer;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeGirareTraLeOttimizzazioniDeiVoxel;
    [Test]
    [TestCase('sotto', '-3,FAST,0')]
    [TestCase('sopra', '12,BEST,3')]
    procedure DovrebbeRiportareNeiLimitiLOttimizzazione(const AValue: Integer; const AText: string;
      const AExpected: Integer);
    [Test]
    procedure DovrebbeCambiareFiltroESvuotareLeTexture;
    [Test]
    procedure DovrebbeMostrareIlNomeDelFiltro;
    [Test]
    [TestCase('freccia a destra', '100,1,125')]
    [TestCase('freccia a sinistra', '100,0,75')]
    [TestCase('al massimo', '500,1,500')]
    [TestCase('al minimo', '25,0,25')]
    [TestCase('oltre il massimo', '900,0,475')]
    [TestCase('sotto il minimo', '-7,1,50')]
    [TestCase('fuori passo', '110,1,135')]
    procedure DovrebbeMuovereLeDensitaDellaNebbia(const AValue, AChoice, AExpected: Integer);
    [Test]
    [TestCase('minimo', '25,0')]
    [TestCase('massimo', '500,19')]
    [TestCase('predefinita', '100,3')]
    [TestCase('vicina a 100', '112,3')]
    [TestCase('vicina a 125', '113,4')]
    [TestCase('oltre', '4000,19')]
    [TestCase('negativa', '-10,0')]
    procedure DovrebbeMettereIlCursoreSullaDensitaVicina(const AValue, APosition: Integer);
    [Test]
    procedure DovrebbeTenereSeparateLeDueNebbie;
  end;

implementation

uses
  System.SysUtils,
  gl_defs,
  gl_tex,
  gl_voxels,
  DelphiDoom.Engine.GlRendererMenuPages,
  DelphiDoom.Engine.Renderer.MenuPages.Types,
  DelphiDoom.Engine.Renderer.MenuProfiles;

const
  OPTIMIZATION = '!Voxel mesh optimization';
  FILTER = '!Filter';
  FOG = '!Normal fog density';
  WHITE_FOG = '!White fog density';

{ TTestRendererMenuGlPages }

procedure TTestRendererMenuGlPages.Setup;
begin
  FPages := TEngineGlRendererMenuPages.Create(TRendererMenuProfiles.Doom, False);
  TGlDefsState.fog_density := 100;
  TGlDefsState.white_fog_density := 200;
  TGlVoxelRoutines.vx_maxoptimizerpasscount := 0;
  TGlTextureRoutines.ShimFilter := FLT_LINEAR;
  TGlTextureRoutines.ShimClearCount := 0;
end;

function TTestRendererMenuGlPages.IdOf(const AName: string): Integer;
var
  LPage: TRendererMenuPage;
  LItem: TRendererMenuItem;
begin
  for LPage in FPages.Pages do
    for LItem in LPage.Items do
      if LItem.Name = AName then
        Exit(LItem.Id);
  raise EArgumentException.Create(AName);
end;

procedure TTestRendererMenuGlPages.DovrebbeGirareTraLeOttimizzazioniDeiVoxel;
var
  LText: string;
begin
  for LText in TArray<string>.Create('FAST', 'GOOD', 'BETTER', 'BEST', 'FAST') do
  begin
    Assert.AreEqual(LText, FPages.ValueText(IdOf(OPTIMIZATION)));
    FPages.Change(IdOf(OPTIMIZATION), 1);
  end;
end;

procedure TTestRendererMenuGlPages.DovrebbeRiportareNeiLimitiLOttimizzazione(const AValue: Integer;
  const AText: string; const AExpected: Integer);
begin
  TGlVoxelRoutines.vx_maxoptimizerpasscount := AValue;
  Assert.AreEqual(AText, FPages.ValueText(IdOf(OPTIMIZATION)));
  Assert.AreEqual(AExpected, TGlVoxelRoutines.vx_maxoptimizerpasscount);
end;

procedure TTestRendererMenuGlPages.DovrebbeCambiareFiltroESvuotareLeTexture;
begin
  FPages.Change(IdOf(FILTER), 0);
  Assert.IsTrue(FLT_LINEAR_MIPMAP_NEAREST = TGlTextureRoutines.ShimFilter);
  Assert.AreEqual(1, TGlTextureRoutines.ShimClearCount);
  TGlTextureRoutines.ShimFilter := FLT_LINEAR_MIPMAP_LINEAR;
  FPages.Change(IdOf(FILTER), 0);
  Assert.IsTrue(FLT_NEAREST = TGlTextureRoutines.ShimFilter);
  Assert.AreEqual(2, TGlTextureRoutines.ShimClearCount);
end;

procedure TTestRendererMenuGlPages.DovrebbeMostrareIlNomeDelFiltro;
begin
  TGlDefsState.gl_tex_filter_string := 'GL_NEAREST';
  Assert.AreEqual('GL_NEAREST', FPages.ValueText(IdOf(FILTER)));
end;

procedure TTestRendererMenuGlPages.DovrebbeMuovereLeDensitaDellaNebbia(const AValue, AChoice, AExpected: Integer);
begin
  TGlDefsState.fog_density := AValue;
  FPages.Change(IdOf(FOG), AChoice);
  Assert.AreEqual(AExpected, TGlDefsState.fog_density);
end;

procedure TTestRendererMenuGlPages.DovrebbeMettereIlCursoreSullaDensitaVicina(const AValue, APosition: Integer);
var
  LSlider: TRendererMenuSlider;
begin
  TGlDefsState.white_fog_density := AValue;
  LSlider := FPages.Slider(IdOf(WHITE_FOG));
  Assert.AreEqual(25, LSlider.Width);
  Assert.AreEqual(APosition, LSlider.Position);
  Assert.AreEqual(20, LSlider.Count);
end;

procedure TTestRendererMenuGlPages.DovrebbeTenereSeparateLeDueNebbie;
begin
  FPages.Change(IdOf(FOG), 1);
  FPages.Change(IdOf(WHITE_FOG), 0);
  Assert.AreEqual(125, TGlDefsState.fog_density);
  Assert.AreEqual(175, TGlDefsState.white_fog_density);
  Assert.AreEqual(4, FPages.Slider(IdOf(FOG)).Position);
  Assert.AreEqual(6, FPages.Slider(IdOf(WHITE_FOG)).Position);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestRendererMenuGlPages);

end.
