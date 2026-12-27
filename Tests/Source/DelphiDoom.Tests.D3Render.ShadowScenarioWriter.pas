{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render frontend - a view as a shadow scenario    }
{                                                                              }
{  Writes the lights and the shadow volumes of a view of the frontend as a     }
{  scenario of the parity harness of the stencil shadows of the backend        }
{  (issue #255, slice 3: Tests\Data\D3Backend\shadow\README.txt), floats as    }
{  bits, and counts the branches of RB_T_Shadow the volumes take with the      }
{  default cvars.                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.ShadowScenarioWriter;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf;

type
  /// <summary>
  ///   The lines of the shadow scenario of the views of a frontend. The spaces are those of the entities that cast the
  ///   shadows (the world space for the prelight shadows), with the model matrix of the definition
  /// </summary>
  TTestD3RenderShadowScenarioWriter = class
  strict private
    FLines: TStringList;
    FDefs: ID3RenderDefs;
    FSpaces: TDictionary<Integer, Integer>;
    FShadows: Integer;
    FPreloaded: Integer;
    FExternal: Integer;
    FNoFrontCaps: Integer;
    FNoCaps: Integer;
    FWithoutGeometry: Integer;
    FPrivate: Integer;
    FVertexProgram: Integer;
    FLightsWithShadows: Integer;
    FSpaceCount: Integer;
    class function Bits(const AValue: Single): string; static;
    class function MatrixText(const AMatrix: TD3Matrix4): string; static;
    function SpaceOf(const AEntityHandle: Integer; const AViewMatrix: TD3Matrix4; const ASpaceLines: TStrings): Integer;
    procedure CountBranch(const ALight: TD3SceneLight; const ASurface: TD3DrawSurf);
    procedure AddShadow(const AList: string; const ASurface: TD3DrawSurf; const ALight: TD3SceneLight;
      const AViewMatrix: TD3Matrix4; const AShadowLines, ASpaceLines: TStrings);
  public
    /// <summary>The definitions of the world give the model matrices of the entities</summary>
    constructor Create(const ADefs: ID3RenderDefs);
    destructor Destroy; override;
    /// <summary>The view, its spaces, its lights with their shadows, and the draw command</summary>
    procedure AddView(const AView: TD3RenderView; const AScene: TD3SceneResult);
    /// <summary>The scenario: the configuration, the default state, then the views</summary>
    procedure SaveToFile(const AFileName, AComment: string);
    /// <summary>The counts of the shadows written, by branch of RB_T_Shadow with the default cvars</summary>
    function Summary: string;
    /// <summary>The shadow surfaces written</summary>
    property Shadows: Integer read FShadows;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.ViewSetup,
  DelphiDoom.D3Render.MatrixProduct,
  DelphiDoom.D3Render.Transform;

const
  // SHADOW_CAP_INFINITE of Model.h
  CAP_INFINITE = 64;

{ TTestD3RenderShadowScenarioWriter }

constructor TTestD3RenderShadowScenarioWriter.Create(const ADefs: ID3RenderDefs);
begin
  inherited Create;
  FDefs := ADefs;
  FLines := TStringList.Create;
  FSpaces := TDictionary<Integer, Integer>.Create;
end;

destructor TTestD3RenderShadowScenarioWriter.Destroy;
begin
  FSpaces.Free;
  FLines.Free;
  inherited Destroy;
end;

class function TTestD3RenderShadowScenarioWriter.Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := '#' + IntToHex(PCardinal(@LValue)^, 8);
end;

class function TTestD3RenderShadowScenarioWriter.MatrixText(const AMatrix: TD3Matrix4): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to 15 do
    Result := Result + ' ' + Bits(AMatrix[LIndex]);
end;

function TTestD3RenderShadowScenarioWriter.SpaceOf(const AEntityHandle: Integer; const AViewMatrix: TD3Matrix4;
  const ASpaceLines: TStrings): Integer;
var
  LParms: TD3RenderEntityParms;
  LModel: TD3Matrix4;
begin
  if FSpaces.TryGetValue(AEntityHandle, Result) then
    Exit;
  // the world space for the prelight shadows, the model matrix of the entity otherwise (R_SetEntityDefViewEntity)
  if (AEntityHandle <> D3_WORLD_SPACE) and FDefs.GetRenderEntity(AEntityHandle, LParms) then
    LModel := TD3Transform.AxisToModelMatrix(LParms.Axis, LParms.Origin)
  else
    LModel := TD3Transform.AxisToModelMatrix(TIdMat3.Identity, TIdVec3.Create(0, 0, 0));
  ASpaceLines.Add('space 0 0' + MatrixText(LModel) + MatrixText(TD3MatrixProduct.Multiply(LModel, AViewMatrix)));
  Result := FSpaceCount;
  Inc(FSpaceCount);
  FSpaces.Add(AEntityHandle, Result);
end;

procedure TTestD3RenderShadowScenarioWriter.CountBranch(const ALight: TD3SceneLight; const ASurface: TD3DrawSurf);
var
  LVolume: TD3ShadowVolume;
begin
  // RB_T_Shadow with r_useExternalShadows 1
  LVolume := ASurface.ShadowVolume;
  if not ASurface.ViewInsideShadow then
  begin
    Inc(FExternal);
    Inc(FNoCaps);
  end
  else if not ALight.ViewInsideLight and ((LVolume.ShadowCapPlaneBits and CAP_INFINITE) = 0) then
  begin
    Inc(FExternal);
    if (ALight.ViewSeesShadowPlaneBits and LVolume.ShadowCapPlaneBits) <> 0 then
      Inc(FNoFrontCaps)
    else
      Inc(FNoCaps);
  end
  else
  begin
    Inc(FPreloaded);
  end;
end;

procedure TTestD3RenderShadowScenarioWriter.AddShadow(const AList: string; const ASurface: TD3DrawSurf;
  const ALight: TD3SceneLight; const AViewMatrix: TD3Matrix4; const AShadowLines, ASpaceLines: TStrings);
var
  LVolume: TD3ShadowVolume;
  LRect: TD3ScreenRect;
  LText: TStringBuilder;
  LIndex: Integer;
  LCache: string;
  LPositions: TArray<TIdVec3>;
  LPosition: TIdVec3;
  LVertex: TD3ShadowVertex;
begin
  LVolume := ASurface.ShadowVolume;
  if not ASurface.HasGeometry then
  begin
    // the original never has a shadow without its volume: such a surface is left out of the scenario
    Inc(FWithoutGeometry);
    Exit;
  end;
  if LVolume.UsesAmbientVertexes then
  begin
    if not Assigned(ASurface.Ambient) then
    begin
      Inc(FWithoutGeometry);
      Exit;
    end;
    LCache := 'vp';
    LPositions := ASurface.Ambient.Verts;
    Inc(FVertexProgram);
  end
  else
  begin
    LCache := 'private';
    Inc(FPrivate);
  end;
  Inc(FShadows);
  CountBranch(ALight, ASurface);
  LRect := ASurface.ScissorRect;
  AShadowLines.Add(Format('shadow %s %d %d %d %d %d %s %s %d %d %d %d %s', [AList,
    SpaceOf(ASurface.EntityHandle, AViewMatrix, ASpaceLines), LRect.X1, LRect.Y1, LRect.X2, LRect.Y2,
    Bits(LRect.ZMin), Bits(LRect.ZMax), Ord(ASurface.ViewInsideShadow), LVolume.ShadowCapPlaneBits,
    LVolume.NumShadowIndexesNoCaps, LVolume.NumShadowIndexesNoFrontCaps, LCache]));
  LText := TStringBuilder.Create;
  try
    LText.Append('idx');
    for LIndex in LVolume.Indexes do
      LText.Append(' ').Append(LIndex);
    AShadowLines.Add(LText.ToString);
  finally
    LText.Free;
  end;
  if LCache = 'vp' then
    for LPosition in LPositions do
      AShadowLines.Add('vert ' + Bits(LPosition.X) + ' ' + Bits(LPosition.Y) + ' ' + Bits(LPosition.Z))
  else
    for LVertex in LVolume.Verts do
      AShadowLines.Add('svert ' + Bits(LVertex.X) + ' ' + Bits(LVertex.Y) + ' ' + Bits(LVertex.Z) + ' ' +
        Bits(LVertex.W));
end;

procedure TTestD3RenderShadowScenarioWriter.AddView(const AView: TD3RenderView; const AScene: TD3SceneResult);
var
  LSetup: TD3ViewSetup;
  LRect: TD3ScreenRect;
  LSpaceLines, LShadowLines: TStringList;
  LLight: TD3SceneLight;
  LSurface: TD3DrawSurf;
begin
  FSpaces.Clear;
  FSpaceCount := 0;
  LSetup := TD3ViewSetup.Create(AView);
  LSpaceLines := TStringList.Create;
  LShadowLines := TStringList.Create;
  try
    LRect := AView.Viewport;
    FLines.Add(Format('view %d %d %d %d %d %d %d %d 0', [LRect.X1, LRect.Y1, LRect.X2, LRect.Y2, LSetup.Scissor.X1,
      LSetup.Scissor.Y1, LSetup.Scissor.X2, LSetup.Scissor.Y2]));
    FLines.Add('projection' + MatrixText(LSetup.ProjectionMatrix));
    for LLight in AScene.ViewLights do
    begin
      LRect := LLight.ScissorRect;
      LShadowLines.Add(Format('light %d %d %d %d %d %d %d %d %d %d %d %s %s %s', [Length(LLight.LocalInteractions),
        Length(LLight.GlobalInteractions), Length(LLight.TranslucentInteractions), Ord(LLight.FogLight),
        Ord(LLight.BlendLight), Ord(LLight.ViewInsideLight), LLight.ViewSeesShadowPlaneBits, LRect.X1, LRect.Y1,
        LRect.X2, LRect.Y2, Bits(LLight.GlobalLightOrigin.X), Bits(LLight.GlobalLightOrigin.Y),
        Bits(LLight.GlobalLightOrigin.Z)]));
      if Length(LLight.GlobalShadows) + Length(LLight.LocalShadows) > 0 then
        Inc(FLightsWithShadows);
      for LSurface in LLight.GlobalShadows do
        AddShadow('global', LSurface, LLight, LSetup.ModelViewMatrix, LShadowLines, LSpaceLines);
      for LSurface in LLight.LocalShadows do
        AddShadow('local', LSurface, LLight, LSetup.ModelViewMatrix, LShadowLines, LSpaceLines);
    end;
    // the spaces come before the lights that use them
    FLines.AddStrings(LSpaceLines);
    FLines.AddStrings(LShadowLines);
    FLines.Add('draw');
  finally
    LShadowLines.Free;
    LSpaceLines.Free;
    LSetup.Free;
  end;
end;

procedure TTestD3RenderShadowScenarioWriter.SaveToFile(const AFileName, AComment: string);
var
  LOutput: TStringList;
begin
  LOutput := TStringList.Create;
  try
    LOutput.Add('# ' + AComment);
    LOutput.Add('config units=8 imageunits=16 stencil=8');
    LOutput.Add('default');
    LOutput.AddStrings(FLines);
    LOutput.SaveToFile(AFileName, TEncoding.ASCII);
  finally
    LOutput.Free;
  end;
end;

function TTestD3RenderShadowScenarioWriter.Summary: string;
begin
  Result := Format('%d shadow volumes of %d lights (%d on the doubled vertexes of the vertex program, %d with ' +
    'vertexes of their own; %d left out without geometry); with the default cvars %d external (%d without caps, ' +
    '%d without the front caps) and %d preloaded with every index', [FShadows, FLightsWithShadows, FVertexProgram,
    FPrivate, FWithoutGeometry, FExternal, FNoCaps, FNoFrontCaps, FPreloaded]);
end;

end.
