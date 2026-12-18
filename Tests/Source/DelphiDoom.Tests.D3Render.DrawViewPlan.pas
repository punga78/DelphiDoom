{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the passes of a view for the backend                   }
{                                                                              }
{  Scenes made by hand; the expected passes follow RB_STD_DrawView and         }
{  RB_ARB2_DrawInteractions of the source. Written for the repository.         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.DrawViewPlan;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Render.Frontend.Types;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderDrawViewPlan = class
  strict private
    function Surfaces(const ASorts: array of Single): TArray<TD3DrawSurf>;
    function Describe(const AScene: TD3SceneResult): string;
  public
    [Test]
    procedure DovrebbeDisegnareLeLuciPrimaDellaNebbiaEDelPostProcesso;
    [Test]
    procedure DovrebbeSaltareLeLuciSenzaSuperficiIlluminate;
    [Test]
    procedure DovrebbeDisegnareTuttoPrimaDellaNebbiaSeLaPrimaSuperficieEPostProcesso;
    [Test]
    procedure DovrebbeNonRiempireLaProfonditaSenzaEntita;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.DrawPass.Types, DelphiDoom.D3Render.DrawViewPlan;

const
  KIND_NAMES: array[TD3DrawPassKind] of string = ('depth', 'light', 'stencil', 'inter', 'transl', 'scale',
    'shader', 'fog', 'blend', 'subview');
  LIST_NAMES: array[TD3DrawPassList] of string = ('', 'local', 'global', 'transl', 'lshadow', 'gshadow', 'fb');

function TTestD3RenderDrawViewPlan.Surfaces(const ASorts: array of Single): TArray<TD3DrawSurf>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(ASorts));
  for LIndex := 0 to High(ASorts) do
  begin
    Result[LIndex] := Default(TD3DrawSurf);
    Result[LIndex].Sort := ASorts[LIndex];
  end;
end;

function TTestD3RenderDrawViewPlan.Describe(const AScene: TD3SceneResult): string;
var
  LPass: TD3DrawPass;
begin
  Result := '';
  for LPass in TD3DrawViewPlan.Plan(AScene) do
  begin
    Result := Result + KIND_NAMES[LPass.Kind];
    if LPass.LightIndex >= 0 then
      Result := Result + IntToStr(LPass.LightIndex);
    if LPass.List <> TD3DrawPassList.None then
      Result := Result + ':' + LIST_NAMES[LPass.List];
    if LPass.ClearStencil then
      Result := Result + '!';
    if LPass.Kind in [TD3DrawPassKind.FillDepth, TD3DrawPassKind.ShaderPasses] then
      Result := Result + Format('[%d+%d]', [LPass.FirstSurface, LPass.NumSurfaces]);
    Result := Result + ' ';
  end;
  Result := Trim(Result);
end;

procedure TTestD3RenderDrawViewPlan.DovrebbeDisegnareLeLuciPrimaDellaNebbiaEDelPostProcesso;
var
  LScene: TD3SceneResult;
begin
  LScene := Default(TD3SceneResult);
  SetLength(LScene.ViewEntities, 1);
  LScene.DrawSurfs := Surfaces([0, 2, 10, 100, 101]);
  SetLength(LScene.ViewLights, 3);
  // 0: a fog light, 1: a light with shadows and every list, 2: a blend light
  LScene.ViewLights[0].FogLight := True;
  LScene.ViewLights[0].GlobalInteractions := Surfaces([0]);
  LScene.ViewLights[1].GlobalInteractions := Surfaces([0, 0]);
  LScene.ViewLights[1].LocalInteractions := Surfaces([0]);
  LScene.ViewLights[1].TranslucentInteractions := Surfaces([0]);
  LScene.ViewLights[1].GlobalShadows := Surfaces([0]);
  LScene.ViewLights[1].LocalShadows := Surfaces([0]);
  LScene.ViewLights[2].BlendLight := True;
  Assert.AreEqual('depth[0+5] light1! stencil1:gshadow inter1:local stencil1:lshadow inter1:global ' +
    'transl1:transl scale shader[0+3] fog0:fb blend2:fb shader[3+2]', Describe(LScene));
  Assert.AreEqual(3, TD3DrawViewPlan.ProcessedBeforeFog(LScene));
end;

procedure TTestD3RenderDrawViewPlan.DovrebbeSaltareLeLuciSenzaSuperficiIlluminate;
var
  LScene: TD3SceneResult;
begin
  LScene := Default(TD3SceneResult);
  SetLength(LScene.ViewEntities, 1);
  LScene.DrawSurfs := Surfaces([0]);
  SetLength(LScene.ViewLights, 2);
  // a light with only shadows draws nothing; one without shadows does not clear the stencil
  LScene.ViewLights[0].GlobalShadows := Surfaces([0]);
  LScene.ViewLights[1].GlobalInteractions := Surfaces([0]);
  Assert.AreEqual('depth[0+1] light1 inter1:global scale shader[0+1]', Describe(LScene));
end;

procedure TTestD3RenderDrawViewPlan.DovrebbeDisegnareTuttoPrimaDellaNebbiaSeLaPrimaSuperficieEPostProcesso;
var
  LScene: TD3SceneResult;
begin
  LScene := Default(TD3SceneResult);
  SetLength(LScene.ViewEntities, 1);
  LScene.DrawSurfs := Surfaces([100, 101]);
  SetLength(LScene.ViewLights, 1);
  LScene.ViewLights[0].FogLight := True;
  Assert.AreEqual('depth[0+2] scale shader[0+2] fog0:fb', Describe(LScene));
end;

procedure TTestD3RenderDrawViewPlan.DovrebbeNonRiempireLaProfonditaSenzaEntita;
var
  LScene: TD3SceneResult;
begin
  LScene := Default(TD3SceneResult);
  Assert.AreEqual('scale', Describe(LScene));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderDrawViewPlan);

end.
