{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the skins of a model  }
{  (RE_RegisterSkin and the custom skin of R_AddMD3Surfaces)                   }
{                                                                              }
{  An md3 whose surface names a shader that does not exist, as the players of  }
{  OpenArena do: the texture only comes from the .skin file. Files in memory   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Skins;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Q3Host.ClientRecordingRenderer, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Host.Adapter, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.OpenGl.Recorder.Intf, System.Classes;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3Skins = class
  strict private
    FSystem: IQ3RenderSystem;
    FTable: IQ3ShaderTable;
    FRecorder: TQ3RecordingRenderer;
    FStream: TMemoryStream;
    FGl: IGlCallRecorder;
    FAdapterIntf: IQ3HostRenderer;
    FAdapter: TQ3HostRendererAdapter;
    FModel: Integer;
    function ShaderOfTheSurface(ACustomSkin: Integer): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareZeroPerUnaSkinCheMancaONonNominaSuperfici;
    [Test]
    procedure DovrebbeDareLoStessoNumeroAllaStessaSkin;
    [Test]
    procedure DovrebbeRegistrareLaShaderDellaSkinAllaRegistrazione;
    [Test]
    procedure DovrebbeDareAllaSuperficieLaShaderDellaSkin;
    [Test]
    procedure DovrebbeDareLaShaderPredefinitaAllaSuperficieCheLaSkinNonNomina;
    [Test]
    procedure DovrebbeUsareLaShaderDellMd3PerUnaSkinMaiRegistrata;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Models.Q3Player.Skin.Intf, DelphiDoom.OpenGl.Recorder.CallRecorder,
  DelphiDoom.Q3Render.Shader.Table,
  DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Q3Render.Frame.Renderer, DelphiDoom.Q3Render.Draw.List,
  DelphiDoom.Models.Q3Player.Factory, DelphiDoom.Q3Render.Files.TextSource, DelphiDoom.Tests.Q3Render.Support;

const
  SKIN_OF_THE_SURFACE = 'models/w_default.skin';
  SKIN_OF_ANOTHER_SURFACE = 'models/w_other.skin';
  SKIN_OF_TAGS_ONLY = 'models/w_tags.skin';
  SHADER_OF_THE_SKIN = 'models/w/real.tga';
  SHADER_OF_THE_MD3 = 'models/w/md3.tga';

// a 2 x 2 picture of 32 bits, without compression
function PictureBytes: TBytes;
begin
  SetLength(Result, 18 + 16);
  Result[2] := 2;
  Result[12] := 2;
  Result[14] := 2;
  Result[16] := 32;
end;

function SameHandle(AHostHandle: Integer): Integer;
begin
  Result := AHostHandle;
end;

procedure TTestQ3Skins.Setup;
var
  LFiles: TMemoryFiles;
  LKeeper: IQ3RenderFiles;
  LTable: TQ3ShaderTable;
begin
  LFiles := TMemoryFiles.Create;
  LKeeper := LFiles;
  // the surface of the md3 is called "surf"
  LFiles.Add('models/w.md3', TTestSupport.Md3Bytes(SHADER_OF_THE_MD3));
  LFiles.Add(SHADER_OF_THE_MD3, PictureBytes);
  LFiles.Add(SHADER_OF_THE_SKIN, PictureBytes);
  LFiles.Add(SKIN_OF_THE_SURFACE, 'surf,' + SHADER_OF_THE_SKIN + sLineBreak + 'tag_weapon,' + sLineBreak);
  LFiles.Add(SKIN_OF_ANOTHER_SURFACE, 'other,' + SHADER_OF_THE_SKIN + sLineBreak);
  LFiles.Add(SKIN_OF_TAGS_ONLY, 'tag_weapon,' + sLineBreak);
  FSystem := TTestSupport.BuildSystem(LKeeper, []);
  LTable := TQ3ShaderTable.Create(FSystem.Shaders);
  FTable := LTable;
  FRecorder := TQ3RecordingRenderer.Create;
  FAdapter := TQ3HostRendererAdapter.Create(FRecorder, FSystem.Shaders, FSystem.Models, FSystem.WorldLoader, nil,
    TQ3PlayerFactory.CreateSkinRegistry(TQ3RenderTextSource.Create(LKeeper), nil));
  FAdapterIntf := FAdapter;
  FStream := TMemoryStream.Create;
  FGl := TGlCallRecorder.Create(FStream);
  FAdapter.AttachRenderer(FTable, TQ3Renderer.Create(FGl, FTable, FSystem.Models, SameHandle, SameHandle,
    TQ3RenderSettings.Defaults, 640, 480,
    function: Integer
    begin
      Result := 0;
    end));
  FModel := FSystem.Models.Register('models/w.md3');
end;

procedure TTestQ3Skins.TearDown;
begin
  FAdapterIntf := nil;
  FAdapter := nil;
  FRecorder := nil;
  FGl := nil;
  FreeAndNil(FStream);
  FTable := nil;
  FSystem := nil;
end;

function TTestQ3Skins.ShaderOfTheSurface(ACustomSkin: Integer): Integer;
var
  LFront: TQ3FrontEnd;
  LEntity: TQ3RefEntity;
  LRefDef: TQ3RefDef;
  LShader, LSurfaces: Integer;
begin
  LShader := -1;
  LSurfaces := 0;
  LFront := TQ3FrontEnd.Create(FTable, FSystem.Models, SameHandle, SameHandle, TQ3RenderSettings.Defaults,
    function(AHostHandle: Integer): IQ3Skin
    begin
      Result := FAdapter.HostSkin(AHostHandle);
    end);
  try
    LFront.OnDrawSurfs :=
      procedure(const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef; const ADrawSurfs: TArray<TQ3DrawSurf>;
        const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>;
        const ADlights: TArray<TQ3DynamicLight>)
      var
        LSurface: TQ3DrawSurf;
        LEntityNumber, LSorted, LFog, LDlight: Integer;
      begin
        for LSurface in ADrawSurfs do
          if LSurface.Surface.Kind = skMd3 then
          begin
            TQ3DrawList.Decompose(LSurface.Sort, LEntityNumber, LSorted, LFog, LDlight);
            LShader := FTable.GetSortedShader(LSorted);
            Inc(LSurfaces);
          end;
      end;
    LEntity := Default(TQ3RefEntity);
    LEntity.ReType := RT_MODEL;
    LEntity.HModel := FModel;
    LEntity.CustomSkin := ACustomSkin;
    LEntity.Origin[0] := 100;
    LEntity.Axis[0][0] := 1;
    LEntity.Axis[1][1] := 1;
    LEntity.Axis[2][2] := 1;
    LRefDef := Default(TQ3RefDef);
    LRefDef.Width := 640;
    LRefDef.Height := 480;
    LRefDef.FovX := 90;
    LRefDef.FovY := 73.74;
    LRefDef.RdFlags := RDF_NOWORLDMODEL;
    LRefDef.ViewAxis[0][0] := 1;
    LRefDef.ViewAxis[1][1] := 1;
    LRefDef.ViewAxis[2][2] := 1;
    LFront.ClearScene;
    LFront.AddRefEntity(LEntity);
    LFront.RenderScene(LRefDef);
    LFront.OnDrawSurfs := nil;
  finally
    LFront.Free;
  end;
  Assert.AreEqual(1, LSurfaces, 'the surface of the model is drawn');
  Result := LShader;
end;

procedure TTestQ3Skins.DovrebbeDareZeroPerUnaSkinCheMancaONonNominaSuperfici;
begin
  Assert.AreEqual(0, FAdapterIntf.RegisterSkin('models/none.skin'), 'no file');
  Assert.AreEqual(0, FAdapterIntf.RegisterSkin(SKIN_OF_TAGS_ONLY), 'only tags');
  Assert.AreEqual(0, FAdapterIntf.RegisterSkin('models/none.skin'), 'asked again');
  Assert.AreEqual(3, FRecorder.CallCount('RegisterSkin'), 'every call is counted');
end;

procedure TTestQ3Skins.DovrebbeDareLoStessoNumeroAllaStessaSkin;
var
  LSkin: Integer;
begin
  LSkin := FAdapterIntf.RegisterSkin(SKIN_OF_THE_SURFACE);
  Assert.AreNotEqual(0, LSkin);
  Assert.AreEqual(LSkin, FAdapterIntf.RegisterSkin('MODELS/W_DEFAULT.SKIN'));
  Assert.IsNotNull(FAdapter.HostSkin(LSkin));
  Assert.IsNull(FAdapter.HostSkin(LSkin + 100), 'a handle that is not a skin');
end;

procedure TTestQ3Skins.DovrebbeRegistrareLaShaderDellaSkinAllaRegistrazione;
var
  LCount: Integer;
begin
  LCount := FTable.Count;
  FAdapterIntf.RegisterSkin(SKIN_OF_THE_SURFACE);
  Assert.AreEqual<Integer>(LCount + 1, FTable.Count);
end;

procedure TTestQ3Skins.DovrebbeDareAllaSuperficieLaShaderDellaSkin;
var
  LShader, LExpected: Integer;
begin
  LShader := ShaderOfTheSurface(FAdapterIntf.RegisterSkin(SKIN_OF_THE_SURFACE));
  LExpected := FTable.FindShader(SHADER_OF_THE_SKIN, LIGHTMAP_NONE);
  Assert.IsTrue(LExpected > 0, 'the shader of the skin has an image');
  Assert.AreEqual(LExpected, LShader);
end;

procedure TTestQ3Skins.DovrebbeDareLaShaderPredefinitaAllaSuperficieCheLaSkinNonNomina;
begin
  Assert.AreEqual(0, ShaderOfTheSurface(FAdapterIntf.RegisterSkin(SKIN_OF_ANOTHER_SURFACE)));
end;

procedure TTestQ3Skins.DovrebbeUsareLaShaderDellMd3PerUnaSkinMaiRegistrata;
var
  LShader, LExpected: Integer;
begin
  LShader := ShaderOfTheSurface(999);
  LExpected := FTable.FindShader(SHADER_OF_THE_MD3, LIGHTMAP_NONE);
  Assert.IsTrue(LExpected > 0, 'the shader of the md3 has an image');
  Assert.AreEqual(LExpected, LShader);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3Skins);

end.
