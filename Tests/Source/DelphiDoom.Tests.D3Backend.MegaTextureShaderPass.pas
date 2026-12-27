{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the mega texture of a stage in    }
{  the shader passes                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.MegaTextureShaderPass;

{$I DelphiDoom.D3Backend.inc}

// RB_STD_T_RenderShaderPasses with a megaTexture stage, on the recording device: the mega texture (a fake that writes
// its calls among the GL lines) is given the vertexes of the ambient cache and the view origin in the space of the
// surface after the vertex program is bound and before its parameters, and unbound after the images of the fragment
// program; a stage whose mega texture was not loaded is an ED3BackendException.

interface

uses
  System.Classes,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTexture.Intf,
  DelphiDoom.D3Backend.MegaTextureMaterial.Intf,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeMaterial,
  DelphiDoom.Tests.D3Backend.FakeShaderPassImages;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendMegaTextureShaderPass = class(TObject)
  strict private
    type
      /// <summary>A mega texture that writes its calls</summary>
      TLineMegaTexture = class(TInterfacedObject, ID3MegaTexture)
      strict private
        FLines: TStrings;
      public
        constructor Create(const ALines: TStrings);
        procedure SetMappingForSurface(const AVertices: PD3DrawVert; const ANumVerts: Integer);
        procedure BindForViewOrigin(const AOrigin: TIdVec3);
        procedure Unbind;
        function NumLevels: Integer;
        function LevelInfo(const AIndex: Integer): TD3MegaTextureLevelInfo;
        function Mapping: TD3MegaTextureMapping;
        function ViewOrigin: TIdVec3;
      end;

      /// <summary>A material of the shader passes with the mega texture of its stage 0</summary>
      TMegaMaterial = class(TTestD3BackendMaterial, ID3BackendMegaTextureMaterial)
      strict private
        FMegaTexture: ID3MegaTexture;
      public
        constructor Create(const AMegaTexture: ID3MegaTexture);
        function StageMegaTexture(const AStage: Integer): ID3MegaTexture;
      end;
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FFactory: TD3BackendFactory;
    FImages: ID3BackendImages;
    FCache: TD3VertexCache;
    FCacheReference: IInterface;
    FShaderImages: TTestD3BackendShaderPassImages;
    FShaderImagesReference: IInterface;
    FNamedImages: TDictionary<AnsiString, ID3BackendImage>;
    FPasses: ID3BackendViewPasses;
    function MegaStage: TMaterialStage;
    function View(const AMaterial: ID3BackendMaterial): TD3BackendView;
    function IndexOfPrefix(const APrefix: string; const AFrom: Integer): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLegareLaMegaTextureNellOrdineDellOriginale;
    [Test]
    procedure DovrebbeRifiutareUnoStadioSenzaLaMegaTexture;
    [Test]
    procedure DovrebbeRifiutareUnMaterialeSenzaLeMegaTexture;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.ShaderPassSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeLog,
  DelphiDoom.Tests.D3Backend.FakeProgramNumbers;

{ TTestD3BackendMegaTextureShaderPass.TLineMegaTexture }

constructor TTestD3BackendMegaTextureShaderPass.TLineMegaTexture.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TTestD3BackendMegaTextureShaderPass.TLineMegaTexture.SetMappingForSurface(const AVertices: PD3DrawVert;
  const ANumVerts: Integer);
begin
  FLines.Add(Format('MEGA mapping %d %g', [ANumVerts, AVertices.Xyz[0]], TFormatSettings.Invariant));
end;

procedure TTestD3BackendMegaTextureShaderPass.TLineMegaTexture.BindForViewOrigin(const AOrigin: TIdVec3);
begin
  FLines.Add(Format('MEGA bind %g %g %g', [AOrigin.X, AOrigin.Y, AOrigin.Z], TFormatSettings.Invariant));
end;

procedure TTestD3BackendMegaTextureShaderPass.TLineMegaTexture.Unbind;
begin
  FLines.Add('MEGA unbind');
end;

function TTestD3BackendMegaTextureShaderPass.TLineMegaTexture.NumLevels: Integer;
begin
  Result := 0;
end;

function TTestD3BackendMegaTextureShaderPass.TLineMegaTexture.LevelInfo(
  const AIndex: Integer): TD3MegaTextureLevelInfo;
begin
  Result := Default(TD3MegaTextureLevelInfo);
end;

function TTestD3BackendMegaTextureShaderPass.TLineMegaTexture.Mapping: TD3MegaTextureMapping;
begin
  Result := Default(TD3MegaTextureMapping);
end;

function TTestD3BackendMegaTextureShaderPass.TLineMegaTexture.ViewOrigin: TIdVec3;
begin
  Result := TIdVec3.Create(0, 0, 0);
end;

{ TTestD3BackendMegaTextureShaderPass.TMegaMaterial }

constructor TTestD3BackendMegaTextureShaderPass.TMegaMaterial.Create(const AMegaTexture: ID3MegaTexture);
begin
  inherited Create('terrain', True, TMaterialCoverage.Opaque, 2, 0, 0);
  FMegaTexture := AMegaTexture;
end;

function TTestD3BackendMegaTextureShaderPass.TMegaMaterial.StageMegaTexture(const AStage: Integer): ID3MegaTexture;
begin
  if AStage = 0 then
    Result := FMegaTexture
  else
    Result := nil;
end;

{ TTestD3BackendMegaTextureShaderPass }

procedure TTestD3BackendMegaTextureShaderPass.Setup;
var
  LLog: ILog;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  LLog := TTestD3BackendLog.Create;
  FFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendSettings.Create,
    TD3BackendDrawSettings.Create, LLog, TD3GlConfig.Make(640, 480, 8, 16));
  FImages := FFactory.CreateImages(FFactory.CreateImage('_white', TD3TextureType.Texture2D, 5),
    FFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, 6));
  FCache := TD3VertexCache.Create;
  FCacheReference := FCache;
  FNamedImages := TDictionary<AnsiString, ID3BackendImage>.Create;
  FShaderImages := TTestD3BackendShaderPassImages.Create(FRecorder.Lines, FNamedImages);
  FShaderImagesReference := FShaderImages;
  FShaderImages.SetUpload(1024, 512);
  FPasses := FFactory.CreateViewPasses(FImages, FCache, FShaderImages, TTestD3BackendProgramNumbers.Create,
    TD3ShaderPassSettings.Create,
    procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
    begin
    end);
end;

procedure TTestD3BackendMegaTextureShaderPass.TearDown;
begin
  FPasses := nil;
  FImages := nil;
  FFactory.Free;
  FShaderImagesReference := nil;
  FNamedImages.Free;
  FCacheReference := nil;
  FRecorderReference := nil;
end;

function TTestD3BackendMegaTextureShaderPass.MegaStage: TMaterialStage;
begin
  // what ParseStage makes of "megaTexture terrain" with one vertexParm
  Result := Default(TMaterialStage);
  Result.HasNewStage := True;
  Result.NewStage.MegaTexture := 'terrain';
  Result.NewStage.VertexProgram := 'megaTexture.vfp';
  Result.NewStage.FragmentProgram := 'megaTexture.vfp';
  Result.NewStage.NumVertexParms := 1;
end;

function TTestD3BackendMegaTextureShaderPass.View(const AMaterial: ID3BackendMaterial): TD3BackendView;
var
  LVertices: TArray<TD3DrawVert>;
  LSurface: TD3BackendSurface;
begin
  SetLength(LVertices, 3);
  FillChar(LVertices[0], SizeOf(TD3DrawVert) * 3, 0);
  LVertices[0].Xyz[0] := 42;
  LSurface := Default(TD3BackendSurface);
  LSurface.Material := AMaterial;
  LSurface.ShaderRegisters := [1, 0];
  LSurface.Geometry.NumVerts := 3;
  LSurface.Geometry.Indexes := [0, 1, 2];
  LSurface.Geometry.AmbientCache := FCache.AllocFrameTemp(LVertices);

  Result := Default(TD3BackendView);
  Result.HasViewEntities := True;
  Result.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
  Result.Scissor := TD3ScreenRect.Make(0, 0, 639, 479);
  Result.ViewOrigin := TIdVec3.Create(110, 220, 330);
  SetLength(Result.Spaces, 1);
  // the identity moved by (10, 20, 30): the origin of the view is (100, 200, 300) in the space of the surface
  Result.Spaces[0].ModelMatrix[0] := 1;
  Result.Spaces[0].ModelMatrix[5] := 1;
  Result.Spaces[0].ModelMatrix[10] := 1;
  Result.Spaces[0].ModelMatrix[15] := 1;
  Result.Spaces[0].ModelMatrix[12] := 10;
  Result.Spaces[0].ModelMatrix[13] := 20;
  Result.Spaces[0].ModelMatrix[14] := 30;
  Result.DrawSurfs := [LSurface];
  FFactory.ViewState.View := Result;
  FFactory.ViewState.CurrentRenderCopied := False;
end;

function TTestD3BackendMegaTextureShaderPass.IndexOfPrefix(const APrefix: string; const AFrom: Integer): Integer;
var
  LIndex: Integer;
begin
  for LIndex := AFrom to FRecorder.Lines.Count - 1 do
    if FRecorder.Lines[LIndex].StartsWith(APrefix) then
      Exit(LIndex);
  Result := -1;
end;

procedure TTestD3BackendMegaTextureShaderPass.DovrebbeLegareLaMegaTextureNellOrdineDellOriginale;
var
  LMaterial: TMegaMaterial;
  LView: TD3BackendView;
  LEnable, LMapping, LBind, LParameter, LDraw, LUnbind: Integer;
begin
  LMaterial := TMegaMaterial.Create(TLineMegaTexture.Create(FRecorder.Lines));
  LMaterial.AddStage(MegaStage, nil);
  LView := View(LMaterial);
  Assert.AreEqual(1, FPasses.DrawShaderPasses(LView, 0, 1));

  // GL_VERTEX_PROGRAM_ARB is $8620
  LEnable := IndexOfPrefix('glEnable($8620)', 0);
  LMapping := FRecorder.Lines.IndexOf('MEGA mapping 3 42');
  LBind := FRecorder.Lines.IndexOf('MEGA bind 100 200 300');
  LParameter := IndexOfPrefix('glProgramLocalParameter4fvARB(', 0);
  LDraw := IndexOfPrefix('glDrawElements(', 0);
  LUnbind := FRecorder.Lines.IndexOf('MEGA unbind');
  Assert.IsTrue(LEnable >= 0, 'glEnable of the vertex program');
  Assert.IsTrue(LMapping > LEnable, 'mapping after the vertex program');
  Assert.AreEqual(LMapping + 1, LBind, 'bind right after the mapping');
  Assert.IsTrue(LParameter > LBind, 'the vertexParms after the mega texture');
  Assert.IsTrue(LUnbind > LDraw, 'unbind after the draw');
  Assert.IsTrue(IndexOfPrefix('glDisable($8620)', 0) > LUnbind, 'unbind before the end of the stage');
end;

procedure TTestD3BackendMegaTextureShaderPass.DovrebbeRifiutareUnoStadioSenzaLaMegaTexture;
var
  LMaterial: TMegaMaterial;
  LView: TD3BackendView;
begin
  // InitFromMegaFile failed: the original keeps a dangling pointer in the stage
  LMaterial := TMegaMaterial.Create(nil);
  LMaterial.AddStage(MegaStage, nil);
  LView := View(LMaterial);
  Assert.WillRaise(
    procedure
    begin
      FPasses.DrawShaderPasses(LView, 0, 1);
    end, ED3BackendException);
end;

procedure TTestD3BackendMegaTextureShaderPass.DovrebbeRifiutareUnMaterialeSenzaLeMegaTexture;
var
  LMaterial: TTestD3BackendMaterial;
  LView: TD3BackendView;
begin
  LMaterial := TTestD3BackendMaterial.Create('terrain', True, TMaterialCoverage.Opaque, 2, 0, 0);
  LMaterial.AddStage(MegaStage, nil);
  LView := View(LMaterial);
  Assert.WillRaise(
    procedure
    begin
      FPasses.DrawShaderPasses(LView, 0, 1);
    end, ED3BackendException);
end;

end.
