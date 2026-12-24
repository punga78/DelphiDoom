{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - R_RemapShader         }
{                                                                              }
{  The lookup of R_RemapShader is TQ3ShaderRemapper of IdTech4\Decl, which     }
{  has its parity on the real tr_shader.c (Tools\Verifica\119, remap.golden):  }
{  here the catalog over the shader table and what the backend does with a      }
{  remapping (RB_BeginSurface: the stages of the new shader, its timeOffset    }
{  subtracted from the time). The criterion: a polygon of a remapped shader    }
{  draws the same calls as the polygon drawn with the new shader itself        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.RemapShader;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3RemapShader = class
  public
    [Test]
    procedure IlCatalogoDovrebbeTrovareLaVocePiuRecenteConQuelNome;
    [Test]
    procedure IlCatalogoDovrebbeDareTutteLeVociDelNomeConOgniLightmap;
    [Test]
    procedure IlCatalogoDovrebbeRegistrareConLaLightmapZero;
    [Test]
    procedure UnPoligonoRimappatoDovrebbeDisegnareComeLaShaderNuova;
    [Test]
    procedure DovrebbeTogliereIlTempoDellaShaderNuova;
    [Test]
    procedure RimappareSuSeStessaDovrebbeTogliereLaRimappatura;
    [Test]
    procedure UnaShaderCheNonCeNonDovrebbeCambiareNulla;
    [Test]
    procedure IlRiavvioDovrebbeDimenticareLeRimappature;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Decl.Q3Shader.Calc.Intf, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Shader.Catalog,
  DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Q3Render.Frame.Renderer, DelphiDoom.Tests.Q3Render.Support;

type
  /// <summary>A renderer over three scripts: an additive, a filter and a scrolling one</summary>
  TRemapScene = class
  strict private
    FFiles: TMemoryFiles;
    FSystem: IQ3RenderSystem;
    FTable: TQ3ShaderTable;
    FTableKeeper: IQ3ShaderTable;
    FStream: TMemoryStream;
    FRecorder: IGlCallRecorder;
    FRenderer: TQ3Renderer;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>One frame with a polygon of AShader (an index of the table) at the time ATime</summary>
    function Draw(AShader, ATime: Integer): string;
    property Table: TQ3ShaderTable read FTable;
    property TableKeeper: IQ3ShaderTable read FTableKeeper;
    property System: IQ3RenderSystem read FSystem;
    property Renderer: TQ3Renderer read FRenderer;
  end;

constructor TRemapScene.Create;
var
  LIdentity: TQ3HandleMapper;
  LScript: string;
begin
  inherited Create;
  FFiles := TMemoryFiles.Create;
  LScript := 'textures/test/add' + sLineBreak + '{' + sLineBreak + '{ map $whiteimage' + sLineBreak +
    'blendFunc add }' + sLineBreak + '}' + sLineBreak + 'textures/test/filter' + sLineBreak + '{' + sLineBreak +
    'cull none' + sLineBreak + '{ map $whiteimage' + sLineBreak + 'blendFunc filter }' + sLineBreak + '}' + sLineBreak +
    'textures/test/scroll' + sLineBreak + '{' + sLineBreak + '{ map $whiteimage' + sLineBreak + 'tcMod scroll 0.3 0.7' +
    sLineBreak + 'blendFunc add }' + sLineBreak + '}' + sLineBreak;
  FSystem := TTestSupport.BuildSystem(FFiles as IQ3RenderFiles,
    [TPair<string, string>.Create('scripts/test.shader', LScript)]);
  FTable := TQ3ShaderTable.Create(FSystem.Shaders);
  FTableKeeper := FTable;
  FStream := TMemoryStream.Create;
  FRecorder := TGlCallRecorder.Create(FStream);
  LIdentity :=
    function(AHandle: Integer): Integer
    begin
      Result := AHandle;
    end;
  FRenderer := TQ3Renderer.Create(FRecorder, FTableKeeper, FSystem.Models, LIdentity, LIdentity,
    TQ3RenderSettings.Defaults, 640, 480,
    function: Integer
    begin
      Result := 0;
    end);
end;

destructor TRemapScene.Destroy;
begin
  FRenderer.Free;
  FStream.Free;
  inherited Destroy;
end;

function TRemapScene.Draw(AShader, ATime: Integer): string;
var
  LRefDef: TQ3RefDef;
  LVerts: TArray<TQ3PolyVert>;
  LIndex: Integer;
  LBytes: TBytes;
begin
  FStream.Clear;
  LRefDef := Default(TQ3RefDef);
  LRefDef.Width := 640;
  LRefDef.Height := 480;
  LRefDef.FovX := 90;
  LRefDef.FovY := 73.74;
  LRefDef.Time := ATime;
  LRefDef.RdFlags := RDF_NOWORLDMODEL;
  LRefDef.ViewAxis[0][0] := 1;
  LRefDef.ViewAxis[1][1] := 1;
  LRefDef.ViewAxis[2][2] := 1;
  SetLength(LVerts, 3);
  for LIndex := 0 to 2 do
  begin
    LVerts[LIndex] := Default(TQ3PolyVert);
    LVerts[LIndex].Xyz[0] := 100 + LIndex * 10;
    LVerts[LIndex].Xyz[1] := LIndex;
    LVerts[LIndex].St[0] := LIndex * 0.5;
    LVerts[LIndex].St[1] := LIndex * 0.25;
    LVerts[LIndex].Modulate[3] := 255;
  end;
  FRenderer.BeginFrame;
  FRenderer.ClearScene;
  FRenderer.AddPolys(AShader, 3, LVerts, 1);
  FRenderer.RenderScene(LRefDef);
  FRenderer.EndFrame('remap');
  SetLength(LBytes, FStream.Size);
  FStream.Position := 0;
  if FStream.Size > 0 then
    FStream.ReadBuffer(LBytes[0], FStream.Size);
  // the label of the frame and its sum are the same text for the two frames compared
  Result := TEncoding.ANSI.GetString(LBytes);
end;

procedure TTestQ3RemapShader.IlCatalogoDovrebbeTrovareLaVocePiuRecenteConQuelNome;
var
  LScene: TRemapScene;
  LCatalog: IQ3ShaderCatalog;
  LFirst, LSecond: Integer;
begin
  LScene := TRemapScene.Create;
  try
    LCatalog := TQ3ShaderTableCatalog.Create(LScene.TableKeeper);
    Assert.AreEqual(0, LCatalog.FindShaderByName('textures/test/add'), 'not asked for yet');
    LFirst := LScene.Table.FindShader('textures/test/add', LIGHTMAP_NONE);
    LSecond := LScene.Table.FindShader('textures/test/add', LIGHTMAP_2D);
    Assert.AreNotEqual(LFirst, LSecond);
    // the hash chain of the C has the newest shader first; the case and the extension do not count
    Assert.AreEqual(LSecond, LCatalog.FindShaderByName('Textures/Test/ADD.tga'));
    Assert.AreEqual(0, LCatalog.FindShaderByName(''));
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3RemapShader.IlCatalogoDovrebbeDareTutteLeVociDelNomeConOgniLightmap;
var
  LScene: TRemapScene;
  LCatalog: IQ3ShaderCatalog;
  LNamed: TArray<Integer>;
  LFirst, LSecond: Integer;
begin
  LScene := TRemapScene.Create;
  try
    LCatalog := TQ3ShaderTableCatalog.Create(LScene.TableKeeper);
    LFirst := LScene.Table.FindShader('textures/test/add', LIGHTMAP_NONE);
    LScene.Table.FindShader('textures/test/filter', LIGHTMAP_NONE);
    LSecond := LScene.Table.FindShader('textures/test/add', LIGHTMAP_BY_VERTEX);
    LNamed := LCatalog.ShadersNamed('textures/test/add');
    Assert.AreEqual<Integer>(2, Length(LNamed));
    Assert.AreEqual(LSecond, LNamed[0]);
    Assert.AreEqual(LFirst, LNamed[1]);
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3RemapShader.IlCatalogoDovrebbeRegistrareConLaLightmapZero;
var
  LScene: TRemapScene;
  LCatalog: IQ3ShaderCatalog;
begin
  LScene := TRemapScene.Create;
  try
    LCatalog := TQ3ShaderTableCatalog.Create(LScene.TableKeeper);
    // RE_RegisterShaderLightMap(name, 0): without lightmaps in the world R_FindShader makes it LIGHTMAP_BY_VERTEX
    Assert.AreEqual(LScene.Table.FindShader('textures/test/filter', LIGHTMAP_BY_VERTEX),
      LCatalog.RegisterShader('textures/test/filter'));
    // a shader that cannot be loaded is the default one
    Assert.AreEqual(0, LCatalog.RegisterShader('textures/test/nothing'));
  finally
    LScene.Free;
  end;
end;

/// <summary>
///   A frame of a new scene (no state left by another frame): the three shaders asked in the same order, then the
///   remappings of ARemaps (old, new, time offset, ...), then a polygon of AShader at ATime
/// </summary>
function FreshDraw(const AShader: AnsiString; ATime: Integer; const ARemaps: array of AnsiString): string;
var
  LScene: TRemapScene;
  LIndex: Integer;
begin
  LScene := TRemapScene.Create;
  try
    LScene.Table.FindShader('textures/test/add', LIGHTMAP_NONE);
    LScene.Table.FindShader('textures/test/filter', LIGHTMAP_NONE);
    LScene.Table.FindShader('textures/test/scroll', LIGHTMAP_NONE);
    LIndex := 0;
    while LIndex + 2 <= High(ARemaps) do
    begin
      LScene.Renderer.RemapShader(ARemaps[LIndex], ARemaps[LIndex + 1], ARemaps[LIndex + 2]);
      Inc(LIndex, 3);
    end;
    Result := LScene.Draw(LScene.Table.FindShader(AShader, LIGHTMAP_NONE), ATime);
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3RemapShader.UnPoligonoRimappatoDovrebbeDisegnareComeLaShaderNuova;
var
  LDirect: string;
begin
  LDirect := FreshDraw('textures/test/filter', 1000, []);
  Assert.AreNotEqual(FreshDraw('textures/test/add', 1000, []), LDirect, 'the two shaders draw differently');
  Assert.AreEqual(LDirect, FreshDraw('textures/test/add', 1000, ['textures/test/add', 'textures/test/filter', '']));
end;

procedure TTestQ3RemapShader.DovrebbeTogliereIlTempoDellaShaderNuova;
var
  LEarlier: string;
begin
  LEarlier := FreshDraw('textures/test/scroll', 500, []);
  Assert.AreNotEqual(FreshDraw('textures/test/scroll', 1000, []), LEarlier, 'the scroll moves with the time');
  // timeOffset 0.5 on the new shader: at 1000 ms it scrolls as at 500 ms (tess.shaderTime = floatTime - 0.5)
  Assert.AreEqual(LEarlier, FreshDraw('textures/test/add', 1000, ['textures/test/add', 'textures/test/scroll', '0.5']));
  // the offset is of the new shader: drawn as itself it is shifted too, as in the C
  Assert.AreEqual(LEarlier, FreshDraw('textures/test/scroll', 1000,
    ['textures/test/add', 'textures/test/scroll', '0.5']));
end;

procedure TTestQ3RemapShader.RimappareSuSeStessaDovrebbeTogliereLaRimappatura;
begin
  Assert.AreEqual(FreshDraw('textures/test/add', 1000, []), FreshDraw('textures/test/add', 1000,
    ['textures/test/add', 'textures/test/filter', '', 'textures/test/add', 'textures/test/add', '']));
end;

procedure TTestQ3RemapShader.UnaShaderCheNonCeNonDovrebbeCambiareNulla;
var
  LScene: TRemapScene;
begin
  LScene := TRemapScene.Create;
  try
    // "R_RemapShader: new shader ... not found" and "shader ... not found": nothing changes
    LScene.Renderer.RemapShader('textures/test/add', 'textures/test/nothing', '');
    LScene.Renderer.RemapShader('textures/test/nothing', 'textures/test/filter', '');
    Assert.IsFalse(LScene.Renderer.Remapper.IsRemapped(LScene.Table.FindShader('textures/test/add', LIGHTMAP_NONE)));
  finally
    LScene.Free;
  end;
  Assert.AreEqual(FreshDraw('textures/test/add', 1000, []), FreshDraw('textures/test/add', 1000,
    ['textures/test/add', 'textures/test/nothing', '', 'textures/test/nothing', 'textures/test/filter', '']));
end;

procedure TTestQ3RemapShader.IlRiavvioDovrebbeDimenticareLeRimappature;
var
  LScene: TRemapScene;
  LAdd: Integer;
  LTable: TQ3ShaderTable;
  LKeeper: IQ3ShaderTable;
begin
  LScene := TRemapScene.Create;
  try
    LAdd := LScene.Table.FindShader('textures/test/add', LIGHTMAP_NONE);
    LScene.Renderer.RemapShader('textures/test/add', 'textures/test/filter', '');
    Assert.IsTrue(LScene.Renderer.Remapper.IsRemapped(LAdd));
    // R_Init: new shaders, no remapping
    LTable := TQ3ShaderTable.Create(LScene.System.Shaders);
    LKeeper := LTable;
    LScene.Renderer.Restart(LKeeper, LScene.System.Models, TQ3RenderSettings.Defaults, nil);
    Assert.IsFalse(LScene.Renderer.Remapper.IsRemapped(LTable.FindShader('textures/test/add', LIGHTMAP_NONE)));
  finally
    LScene.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3RemapShader);

end.
