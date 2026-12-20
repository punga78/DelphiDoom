{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - views as a scenario of the        }
{  interactions                                                                }
{                                                                              }
{  Writes the views of the backend (spaces, lights with their materials,       }
{  registers, projection, lit surfaces with the vertexes of the cache, shadows }
{  with the vertexes of the shadow cache) in the grammar of                    }
{  Tests\Data\D3Backend\interactions\README.txt: harness_interactions.cpp and  }
{  TTestD3BackendInteractionScenario read them. Floats as their bits.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.InteractionScenarioWriter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.ShadowCache.Intf,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.Tests.D3Backend.InteractionImageNames;

type
  /// <summary>
  ///   The scenario of the light loops of some views: the materials of every light and lit surface (once, before the
  ///   views), then for every view its spaces, eye, lights, lit surfaces and shadows and a draw. The vertexes are read
  ///   from the caches while the frame lives; a lit surface on the vertex cache of one before it in the view names it
  ///   (the vertexes once); a shadow is written with the vertexes of its shadow cache (private: the driver makes the same
  ///   block), up to the last one its indexes use. A fog or blend light keeps its lit surfaces without vertexes (the
  ///   loop does not draw them; only their number counts for the light scale)
  /// </summary>
  TTestD3BackendInteractionScenarioWriter = class
  strict private
    FCache: ID3VertexCache;
    FShadowCache: ID3ShadowCache;
    FImages: TTestD3BackendInteractionImageNames;
    FMaterials: TDictionary<AnsiString, Boolean>;
    FMaterialLines: TStringList;
    FCommandLines: TStringList;
    FLitSurfaces: Integer;
    FShadows: Integer;
    FVertexLines: Integer;
    procedure AddMaterial(const AMaterial: ID3BackendMaterial);
    procedure AddLit(const AList: string; const ASurface: TD3BackendSurface; const ADrawn: Boolean;
      const AFirstOfCache: TDictionary<Integer, Integer>; var ALitIndex: Integer);
    procedure AddShadow(const AList: string; const AShadow: TD3BackendShadowSurface);
    procedure AddLight(const ALight: TD3BackendLight; const AFirstOfCache: TDictionary<Integer, Integer>;
      var ALitIndex: Integer);
  public
    /// <summary>The vertexes come from ACache and AShadowCache, the names of the images from AImages (not owned)</summary>
    constructor Create(const ACache: ID3VertexCache; const AShadowCache: ID3ShadowCache;
      const AImages: TTestD3BackendInteractionImageNames);
    destructor Destroy; override;
    /// <summary>A view and its draw</summary>
    procedure AddView(const AView: TD3BackendView);
    /// <summary>The scenario: the config line, the image lines, the materials, default, the views, then dump</summary>
    procedure WriteTo(const ALines: TStrings; const AConfig: string);
    /// <summary>The lit surfaces written</summary>
    property LitSurfaces: Integer read FLitSurfaces;
    /// <summary>The shadows written</summary>
    property Shadows: Integer read FShadows;
    /// <summary>The vertex lines written (lit surfaces and shadows)</summary>
    property VertexLines: Integer read FVertexLines;
  end;

implementation

uses
  System.SysUtils,
  System.Math,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Backend.LightMaterial.Intf,
  DelphiDoom.Tests.D3Backend.ScenarioWriter;

const
  SNoLightMembers = 'materiale senza i membri della luce: %s';

function Bits(const AValue: Single): string;
begin
  Result := TTestD3BackendScenarioWriter.Bits(AValue);
end;

function RectText(const ARect: TD3ScreenRect): string;
begin
  Result := Format('%d %d %d %d', [ARect.X1, ARect.Y1, ARect.X2, ARect.Y2]);
end;

{ TTestD3BackendInteractionScenarioWriter }

constructor TTestD3BackendInteractionScenarioWriter.Create(const ACache: ID3VertexCache;
  const AShadowCache: ID3ShadowCache; const AImages: TTestD3BackendInteractionImageNames);
begin
  inherited Create;
  FCache := ACache;
  FShadowCache := AShadowCache;
  FImages := AImages;
  FMaterials := TDictionary<AnsiString, Boolean>.Create;
  FMaterialLines := TStringList.Create;
  FCommandLines := TStringList.Create;
end;

destructor TTestD3BackendInteractionScenarioWriter.Destroy;
begin
  FCommandLines.Free;
  FMaterialLines.Free;
  FMaterials.Free;
  inherited Destroy;
end;

procedure TTestD3BackendInteractionScenarioWriter.AddMaterial(const AMaterial: ID3BackendMaterial);
var
  LLight: ID3BackendLightMaterial;
  LStage: TMaterialStage;
  LIndex: Integer;
begin
  if FMaterials.ContainsKey(AMaterial.Name) then
    Exit;
  FMaterials.Add(AMaterial.Name, True);
  if not Supports(AMaterial, ID3BackendLightMaterial, LLight) then
    raise Exception.CreateFmt(SNoLightMembers, [string(AMaterial.Name)]);
  FMaterialLines.Add(Format('material %s %d %d %d', [string(AMaterial.Name), Ord(LLight.IsAmbientLight),
    Ord(LLight.IsFogLight), Ord(LLight.IsBlendLight)]));
  for LIndex := 0 to AMaterial.NumStages - 1 do
  begin
    LStage := AMaterial.Stage(LIndex);
    FMaterialLines.Add(Format('stage %d %d %d %d %d %d %d %s %d %d %d %d %d %d %d', [LStage.ConditionRegister,
      Ord(LStage.Lighting), Ord(LStage.VertexColor), LStage.ColorRegisters[0], LStage.ColorRegisters[1],
      LStage.ColorRegisters[2], LStage.ColorRegisters[3], FImages.NameOf(AMaterial.StageImage(LIndex)),
      Ord(LStage.Texture.HasMatrix), LStage.Texture.Matrix[0, 0], LStage.Texture.Matrix[0, 1],
      LStage.Texture.Matrix[0, 2], LStage.Texture.Matrix[1, 0], LStage.Texture.Matrix[1, 1],
      LStage.Texture.Matrix[1, 2]]));
  end;
end;

procedure TTestD3BackendInteractionScenarioWriter.AddLit(const AList: string; const ASurface: TD3BackendSurface;
  const ADrawn: Boolean; const AFirstOfCache: TDictionary<Integer, Integer>; var ALitIndex: Integer);
var
  LText: TStringBuilder;
  LCache: string;
  LFirst, LIndex, LColumn: Integer;
  LVertex: PD3DrawVert;
  LValue: Single;
begin
  AddMaterial(ASurface.Material);
  LVertex := nil;
  if not ADrawn or (ASurface.Geometry.AmbientCache = D3_NO_VERTEX_CACHE) then
    LCache := 'none'
  else if AFirstOfCache.TryGetValue(ASurface.Geometry.AmbientCache, LFirst) then
    LCache := IntToStr(LFirst)
  else
  begin
    LCache := 'new';
    AFirstOfCache.Add(ASurface.Geometry.AmbientCache, ALitIndex);
    LVertex := FCache.Position(ASurface.Geometry.AmbientCache);
  end;
  FCommandLines.Add(Format('lit %s %d %s %s %s', [AList, ASurface.Space, string(ASurface.Material.Name),
    RectText(ASurface.ScissorRect), LCache]));
  Inc(ALitIndex);
  Inc(FLitSurfaces);
  LText := TStringBuilder.Create;
  try
    LText.Append('litregs');
    for LValue in ASurface.ShaderRegisters do
      LText.Append(' ').Append(Bits(LValue));
    FCommandLines.Add(LText.ToString);
    LText.Clear;
    LText.Append('litidx');
    for LIndex in ASurface.Geometry.Indexes do
      LText.Append(' ').Append(LIndex);
    FCommandLines.Add(LText.ToString);
    if not Assigned(LVertex) then
      Exit;
    for LIndex := 0 to ASurface.Geometry.NumVerts - 1 do
    begin
      LText.Clear;
      LText.Append('litvert');
      for LColumn := 0 to 2 do
        LText.Append(' ').Append(Bits(LVertex.Xyz[LColumn]));
      LText.Append(' ').Append(Bits(LVertex.St[0])).Append(' ').Append(Bits(LVertex.St[1]));
      for LColumn := 0 to 2 do
        LText.Append(' ').Append(Bits(LVertex.Normal[LColumn]));
      for LColumn := 0 to 2 do
        LText.Append(' ').Append(Bits(LVertex.Tangents[0, LColumn]));
      for LColumn := 0 to 2 do
        LText.Append(' ').Append(Bits(LVertex.Tangents[1, LColumn]));
      for LColumn := 0 to 3 do
        LText.Append(' ').Append(LVertex.Color[LColumn]);
      FCommandLines.Add(LText.ToString);
      Inc(FVertexLines);
      Inc(LVertex);
    end;
  finally
    LText.Free;
  end;
end;

procedure TTestD3BackendInteractionScenarioWriter.AddShadow(const AList: string;
  const AShadow: TD3BackendShadowSurface);
var
  LText: TStringBuilder;
  LIndex, LLast: Integer;
  LVertex: PD3ShadowCacheVertex;
  LCache: string;
begin
  Inc(FShadows);
  if AShadow.Geometry.ShadowCache = D3_NO_SHADOW_CACHE then
    LCache := 'none'
  else
    LCache := 'private';
  FCommandLines.Add(Format('shadow %s %d %s %s %s %d %d %d %d %s', [AList, AShadow.Space,
    RectText(AShadow.ScissorRect), Bits(AShadow.ScissorRect.ZMin), Bits(AShadow.ScissorRect.ZMax),
    Ord(AShadow.ViewInsideShadow), AShadow.Geometry.ShadowCapPlaneBits, AShadow.Geometry.NumShadowIndexesNoCaps,
    AShadow.Geometry.NumShadowIndexesNoFrontCaps, LCache]));
  LText := TStringBuilder.Create;
  try
    LText.Append('shidx');
    LLast := -1;
    for LIndex in AShadow.Geometry.Indexes do
    begin
      LText.Append(' ').Append(LIndex);
      LLast := Max(LLast, LIndex);
    end;
    FCommandLines.Add(LText.ToString);
  finally
    LText.Free;
  end;
  if AShadow.Geometry.ShadowCache = D3_NO_SHADOW_CACHE then
    Exit;
  // the vertexes the indexes use: the fingerprints of the draws read only those
  LVertex := FShadowCache.Position(AShadow.Geometry.ShadowCache);
  for LIndex := 0 to LLast do
  begin
    FCommandLines.Add('shsvert ' + Bits(LVertex.X) + ' ' + Bits(LVertex.Y) + ' ' + Bits(LVertex.Z) + ' ' +
      Bits(LVertex.W));
    Inc(FVertexLines);
    Inc(LVertex);
  end;
end;

procedure TTestD3BackendInteractionScenarioWriter.AddLight(const ALight: TD3BackendLight;
  const AFirstOfCache: TDictionary<Integer, Integer>; var ALitIndex: Integer);
var
  LText: TStringBuilder;
  LValue: Single;
  LIndex: Integer;
  LSurface: TD3BackendSurface;
  LShadow: TD3BackendShadowSurface;
  LDrawn: Boolean;
begin
  AddMaterial(ALight.Material);
  LText := TStringBuilder.Create;
  try
    LText.Append(Format('light %s %d %d %s %s %s %s %s', [string(ALight.Material.Name),
      Ord(ALight.Parms.ViewInsideLight), ALight.Shadows.ViewSeesShadowPlaneBits, RectText(ALight.Parms.ScissorRect),
      Bits(ALight.Parms.GlobalLightOrigin.X), Bits(ALight.Parms.GlobalLightOrigin.Y),
      Bits(ALight.Parms.GlobalLightOrigin.Z), FImages.NameOf(ALight.FalloffImage)]));
    for LValue in ALight.ShaderRegisters do
      LText.Append(' ').Append(Bits(LValue));
    FCommandLines.Add(LText.ToString);
    LText.Clear;
    LText.Append('lightproject');
    for LIndex := 0 to 3 do
      LText.Append(' ').Append(Bits(ALight.Parms.LightProject[LIndex].A)).Append(' ')
        .Append(Bits(ALight.Parms.LightProject[LIndex].B)).Append(' ')
        .Append(Bits(ALight.Parms.LightProject[LIndex].C)).Append(' ')
        .Append(Bits(ALight.Parms.LightProject[LIndex].D));
    FCommandLines.Add(LText.ToString);
  finally
    LText.Free;
  end;
  // the light loop draws neither a fog nor a blend light
  LDrawn := not (ALight.Parms.FogLight or ALight.Parms.BlendLight);
  for LSurface in ALight.LocalInteractions do
    AddLit('local', LSurface, LDrawn, AFirstOfCache, ALitIndex);
  for LSurface in ALight.GlobalInteractions do
    AddLit('global', LSurface, LDrawn, AFirstOfCache, ALitIndex);
  for LSurface in ALight.TranslucentInteractions do
    AddLit('translucent', LSurface, LDrawn, AFirstOfCache, ALitIndex);
  if not LDrawn then
    Exit;
  for LShadow in ALight.Shadows.GlobalShadows do
    AddShadow('global', LShadow);
  for LShadow in ALight.Shadows.LocalShadows do
    AddShadow('local', LShadow);
end;

procedure TTestD3BackendInteractionScenarioWriter.AddView(const AView: TD3BackendView);
var
  LSpace: TD3BackendSpace;
  LLight: TD3BackendLight;
  LFirstOfCache: TDictionary<Integer, Integer>;
  LLitIndex: Integer;
begin
  FCommandLines.Add(Format('view %s %s %d', [RectText(AView.Viewport), RectText(AView.Scissor),
    Ord(AView.IsMirror)]));
  FCommandLines.Add('projection' + TTestD3BackendScenarioWriter.MatrixText(AView.ProjectionMatrix));
  FCommandLines.Add(Format('eye %s %s %s', [Bits(AView.ViewOrigin.X), Bits(AView.ViewOrigin.Y),
    Bits(AView.ViewOrigin.Z)]));
  for LSpace in AView.Spaces do
    FCommandLines.Add(Format('space %d %s', [Ord(LSpace.WeaponDepthHack), Bits(LSpace.ModelDepthHack)]) +
      TTestD3BackendScenarioWriter.MatrixText(LSpace.ModelMatrix) +
      TTestD3BackendScenarioWriter.MatrixText(LSpace.ModelViewMatrix));
  LFirstOfCache := TDictionary<Integer, Integer>.Create;
  try
    LLitIndex := 0;
    for LLight in AView.Lights do
      AddLight(LLight, LFirstOfCache, LLitIndex);
  finally
    LFirstOfCache.Free;
  end;
  FCommandLines.Add('draw');
end;

procedure TTestD3BackendInteractionScenarioWriter.WriteTo(const ALines: TStrings; const AConfig: string);
begin
  ALines.Add(AConfig);
  ALines.AddStrings(FImages.Lines);
  ALines.AddStrings(FMaterialLines);
  ALines.Add('default');
  ALines.AddStrings(FCommandLines);
  ALines.Add('dump');
end;

end.
