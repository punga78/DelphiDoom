{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the commands as a scenario        }
{                                                                              }
{  Writes the commands of a frame of the backend (TD3BackendCommand with their }
{  views, spaces, lights, surfaces, materials and the vertexes of the cache)   }
{  in the grammar of Tests\Data\D3Backend\backend\README.txt: the parity       }
{  harness of the backend (harness_backend.cpp) and TTestD3BackendScenario     }
{  read them. Floats as their bits.                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ScenarioWriter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.ProgramNumbers.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   The scenario of a frame: the materials of every surface and light (once, before the views), then the commands;
  ///   the images are lines given by the caller. The vertexes are read from the cache while the frame lives. With
  ///   the programs (slice 6) it writes the commands of Tests\Data\D3Backend\shaderpasses\README.txt too: the members
  ///   of the shader passes of the materials and stages, the whole vertexes, the eye, the xray, the entities, the
  ///   world space and the fog and blend lights
  /// </summary>
  TTestD3BackendScenarioWriter = class
  strict private
    FCache: ID3VertexCache;
    FPrograms: ID3BackendProgramNumbers;
    FMaterials: TDictionary<AnsiString, Boolean>;
    FMaterialLines: TStringList;
    FCommandLines: TStringList;
    procedure AddStageMembers(const AMaterial: ID3BackendMaterial; const AIndex: Integer);
    procedure AddLightMembers(const AView: TD3BackendView; const ALight: TD3BackendLight);
    function VertexText(const AVertex: PD3DrawVert): string;
    procedure AddMaterial(const AMaterial: ID3BackendMaterial);
    procedure AddView(const AView: TD3BackendView);
    procedure AddSurface(const ASurface: TD3BackendSurface);
    procedure AddCopyRender(const ACommand: TD3BackendCommand);
  public
    /// <summary>
    ///   The vertexes come from ACache; with APrograms (the numbers of the programs of the stages) the commands of the
    ///   shader passes are written too
    /// </summary>
    constructor Create(const ACache: ID3VertexCache; const APrograms: ID3BackendProgramNumbers = nil);
    destructor Destroy; override;
    /// <summary>Single as #XXXXXXXX</summary>
    class function Bits(const AValue: Single): string; static;
    /// <summary>The 16 floats of a matrix</summary>
    class function MatrixText(const AMatrix: TD3Matrix4): string; static;
    /// <summary>The commands (RC_DRAW_VIEW, RC_SET_BUFFER, RC_SWAP_BUFFERS, RC_NOP; RC_COPY_RENDER as copyrender)</summary>
    procedure AddCommands(const ACommands: TArray<TD3BackendCommand>);
    /// <summary>
    ///   The scenario: the config line, the image lines, the materials, the commands, then execute and dump
    /// </summary>
    procedure WriteTo(const ALines: TStrings; const AConfig: string; const AImageLines: TStrings);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ShaderMaterial.Intf;

function RectText(const ARect: TD3ScreenRect): string;
begin
  Result := Format('%d %d %d %d', [ARect.X1, ARect.Y1, ARect.X2, ARect.Y2]);
end;

{ TTestD3BackendScenarioWriter }

constructor TTestD3BackendScenarioWriter.Create(const ACache: ID3VertexCache;
  const APrograms: ID3BackendProgramNumbers);
begin
  inherited Create;
  FCache := ACache;
  FPrograms := APrograms;
  FMaterials := TDictionary<AnsiString, Boolean>.Create;
  FMaterialLines := TStringList.Create;
  FCommandLines := TStringList.Create;
end;

destructor TTestD3BackendScenarioWriter.Destroy;
begin
  FCommandLines.Free;
  FMaterialLines.Free;
  FMaterials.Free;
  inherited Destroy;
end;

class function TTestD3BackendScenarioWriter.Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := '#' + IntToHex(PCardinal(@LValue)^, 8);
end;

class function TTestD3BackendScenarioWriter.MatrixText(const AMatrix: TD3Matrix4): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to 15 do
    Result := Result + ' ' + Bits(AMatrix[LIndex]);
end;

procedure TTestD3BackendScenarioWriter.AddMaterial(const AMaterial: ID3BackendMaterial);
var
  LStage: TMaterialStage;
  LIndex, LFlags: Integer;
  LImage: string;
  LShader: ID3BackendShaderMaterial;
begin
  if FMaterials.ContainsKey(AMaterial.Name) then
    Exit;
  FMaterials.Add(AMaterial.Name, True);
  // the backend of slice 2 reads MF_POLYGONOFFSET only
  LFlags := 0;
  if AMaterial.TestMaterialFlag(MF_POLYGONOFFSET) then
    LFlags := MF_POLYGONOFFSET;
  FMaterialLines.Add(Format('material %s %d %d %s %d %s', [string(AMaterial.Name), Ord(AMaterial.IsDrawn),
    Ord(AMaterial.Coverage), Bits(AMaterial.Sort), LFlags, Bits(AMaterial.PolygonOffset)]));
  for LIndex := 0 to AMaterial.NumStages - 1 do
  begin
    LStage := AMaterial.Stage(LIndex);
    if Assigned(AMaterial.StageImage(LIndex)) then
      LImage := string(AMaterial.StageImage(LIndex).Name)
    else
      LImage := '-';
    FMaterialLines.Add(Format('stage %d %d %d %d %d %d %d %s %d %d %d %d %d %d %d %d %s', [LStage.ConditionRegister,
      Ord(LStage.HasAlphaTest), LStage.AlphaTestRegister, LStage.ColorRegisters[0], LStage.ColorRegisters[1],
      LStage.ColorRegisters[2], LStage.ColorRegisters[3], LImage, Ord(LStage.Texture.Texgen),
      Ord(LStage.Texture.HasMatrix), LStage.Texture.Matrix[0, 0], LStage.Texture.Matrix[0, 1],
      LStage.Texture.Matrix[0, 2], LStage.Texture.Matrix[1, 0], LStage.Texture.Matrix[1, 1],
      LStage.Texture.Matrix[1, 2], Bits(LStage.PrivatePolygonOffset)]));
    if Assigned(FPrograms) then
      AddStageMembers(AMaterial, LIndex);
  end;
  if Assigned(FPrograms) and Supports(AMaterial, ID3BackendShaderMaterial, LShader) then
  begin
    FMaterialLines.Add(Format('shader %d %d %d %d %d', [Ord(LShader.HasAmbient), Ord(LShader.IsPortalSky),
      Ord(LShader.SuppressInSubview), Ord(LShader.CullType), LShader.BumpStageIndex]));
    FMaterialLines.Add(Format('texgenregs %d %d %d', [LShader.TexGenRegister(0), LShader.TexGenRegister(1),
      LShader.TexGenRegister(2)]));
  end;
end;

procedure TTestD3BackendScenarioWriter.AddStageMembers(const AMaterial: ID3BackendMaterial; const AIndex: Integer);
var
  LShader: ID3BackendShaderMaterial;
  LStage: TMaterialStage;
  LParm, LColumn: Integer;
  LText: string;
  LImage: ID3BackendImage;
begin
  LStage := AMaterial.Stage(AIndex);
  FMaterialLines.Add(Format('stagex %d %d %d %d', [Ord(LStage.Lighting), LStage.DrawStateBits,
    Ord(LStage.VertexColor), Ord(LStage.Texture.Dynamic)]));
  if not LStage.HasNewStage or not Supports(AMaterial, ID3BackendShaderMaterial, LShader) then
    Exit;
  LText := Format('newstage %d %d %d', [FPrograms.ProgramNumber(LStage.NewStage.VertexProgram, False),
    FPrograms.ProgramNumber(LStage.NewStage.FragmentProgram, True), LStage.NewStage.NumVertexParms]);
  for LParm := 0 to LStage.NewStage.NumVertexParms - 1 do
    for LColumn := 0 to 3 do
      LText := LText + ' ' + IntToStr(LStage.NewStage.VertexParms[LParm, LColumn]);
  LText := LText + ' ' + IntToStr(LStage.NewStage.NumFragmentImages);
  for LParm := 0 to LStage.NewStage.NumFragmentImages - 1 do
  begin
    LImage := LShader.FragmentProgramImage(AIndex, LParm);
    if Assigned(LImage) then
      LText := LText + ' ' + string(LImage.Name)
    else
      LText := LText + ' -';
  end;
  FMaterialLines.Add(LText);
end;

function TTestD3BackendScenarioWriter.VertexText(const AVertex: PD3DrawVert): string;
var
  LIndex: Integer;
begin
  Result := Bits(AVertex.Xyz[0]) + ' ' + Bits(AVertex.Xyz[1]) + ' ' + Bits(AVertex.Xyz[2]) + ' ' +
    Bits(AVertex.St[0]) + ' ' + Bits(AVertex.St[1]) + ' ' + Bits(AVertex.Normal[0]) + ' ' + Bits(AVertex.Normal[1]) +
    ' ' + Bits(AVertex.Normal[2]);
  if not Assigned(FPrograms) then
    Exit('vert ' + Result);
  for LIndex := 0 to 2 do
    Result := Result + ' ' + Bits(AVertex.Tangents[0, LIndex]);
  for LIndex := 0 to 2 do
    Result := Result + ' ' + Bits(AVertex.Tangents[1, LIndex]);
  for LIndex := 0 to 3 do
    Result := Result + ' ' + IntToStr(AVertex.Color[LIndex]);
  Result := 'vertx ' + Result;
end;

procedure TTestD3BackendScenarioWriter.AddLightMembers(const AView: TD3BackendView; const ALight: TD3BackendLight);
var
  LText: string;
  LIndex, LAmbient: Integer;
  LVertex: PD3DrawVert;
  LSurface: TD3BackendSurface;
  LGlobal: Boolean;
  LLists: array[0..1] of TArray<TD3BackendSurface>;
begin
  if Assigned(ALight.FalloffImage) then
    LText := string(ALight.FalloffImage.Name)
  else
    LText := '-';
  LText := Format('lightx %s %s %s %s %s', [LText, Bits(ALight.Parms.FogPlane.A), Bits(ALight.Parms.FogPlane.B),
    Bits(ALight.Parms.FogPlane.C), Bits(ALight.Parms.FogPlane.D)]);
  for LIndex := 0 to 3 do
    LText := LText + Format(' %s %s %s %s', [Bits(ALight.Parms.LightProject[LIndex].A),
      Bits(ALight.Parms.LightProject[LIndex].B), Bits(ALight.Parms.LightProject[LIndex].C),
      Bits(ALight.Parms.LightProject[LIndex].D)]);
  FCommandLines.Add(LText);
  if not (ALight.Parms.FogLight or ALight.Parms.BlendLight) then
    Exit;
  if ALight.Parms.FogLight then
  begin
    FCommandLines.Add('frustum');
    if ALight.Parms.FrustumTrisCache <> D3_NO_VERTEX_CACHE then
    begin
      LVertex := FCache.Position(ALight.Parms.FrustumTrisCache);
      for LIndex := 0 to ALight.Parms.FrustumTrisNumVerts - 1 do
      begin
        FCommandLines.Add('fvert ' + Bits(LVertex.Xyz[0]) + ' ' + Bits(LVertex.Xyz[1]) + ' ' + Bits(LVertex.Xyz[2]));
        Inc(LVertex);
      end;
      LText := 'fidx';
      for LIndex in ALight.Parms.FrustumTrisIndexes do
        LText := LText + ' ' + IntToStr(LIndex);
      FCommandLines.Add(LText);
    end;
  end;
  // the chains of RB_STD_FogAllLights: global, then local; the vertexes are those of an ambient surface of the view
  LLists[0] := ALight.GlobalInteractions;
  LLists[1] := ALight.LocalInteractions;
  for LGlobal in [True, False] do
    for LSurface in LLists[Ord(not LGlobal)] do
    begin
      AddMaterial(LSurface.Material);
      LAmbient := -1;
      for LIndex := 0 to High(AView.DrawSurfs) do
        if AView.DrawSurfs[LIndex].Geometry.AmbientCache = LSurface.Geometry.AmbientCache then
        begin
          LAmbient := LIndex;
          Break;
        end;
      if LGlobal then
        LText := 'global'
      else
        LText := 'local';
      FCommandLines.Add(Format('litsurf %s %d %s %s %d', [LText, LSurface.Space, string(LSurface.Material.Name),
        RectText(LSurface.ScissorRect), LAmbient]));
      LText := 'litregs';
      for LIndex := 0 to High(LSurface.ShaderRegisters) do
        LText := LText + ' ' + Bits(LSurface.ShaderRegisters[LIndex]);
      FCommandLines.Add(LText);
      LText := 'litidx';
      for LIndex in LSurface.Geometry.Indexes do
        LText := LText + ' ' + IntToStr(LIndex);
      FCommandLines.Add(LText);
    end;
end;

procedure TTestD3BackendScenarioWriter.AddSurface(const ASurface: TD3BackendSurface);
var
  LText: TStringBuilder;
  LValue: Single;
  LIndex: Integer;
  LVertex: PD3DrawVert;
begin
  AddMaterial(ASurface.Material);
  FCommandLines.Add(Format('surf %d %s %s %d', [ASurface.Space, string(ASurface.Material.Name),
    RectText(ASurface.ScissorRect), Ord(ASurface.Geometry.AmbientCache <> D3_NO_VERTEX_CACHE)]));
  LText := TStringBuilder.Create;
  try
    LText.Append('regs');
    for LValue in ASurface.ShaderRegisters do
      LText.Append(' ').Append(Bits(LValue));
    FCommandLines.Add(LText.ToString);
    LText.Clear;
    LText.Append('idx');
    for LIndex in ASurface.Geometry.Indexes do
      LText.Append(' ').Append(LIndex);
    FCommandLines.Add(LText.ToString);
  finally
    LText.Free;
  end;
  if ASurface.Geometry.AmbientCache = D3_NO_VERTEX_CACHE then
    Exit;
  LVertex := FCache.Position(ASurface.Geometry.AmbientCache);
  for LIndex := 0 to ASurface.Geometry.NumVerts - 1 do
  begin
    FCommandLines.Add(VertexText(LVertex));
    Inc(LVertex);
  end;
end;

procedure TTestD3BackendScenarioWriter.AddView(const AView: TD3BackendView);
var
  LSpace: TD3BackendSpace;
  LLight: TD3BackendLight;
  LSurface: TD3BackendSurface;
  LText: TStringBuilder;
  LValue: Single;
begin
  FCommandLines.Add(Format('view %d %d %s %s', [Ord(AView.HasViewEntities), Ord(AView.IsMirror),
    RectText(AView.Viewport), RectText(AView.Scissor)]));
  FCommandLines.Add('projection' + MatrixText(AView.ProjectionMatrix));
  if AView.NumClipPlanes > 0 then
    FCommandLines.Add(Format('clip %s %s %s %s', [Bits(AView.ClipPlane.A), Bits(AView.ClipPlane.B),
      Bits(AView.ClipPlane.C), Bits(AView.ClipPlane.D)]));
  for LSpace in AView.Spaces do
  begin
    FCommandLines.Add(Format('space %d %s', [Ord(LSpace.WeaponDepthHack), Bits(LSpace.ModelDepthHack)]) +
      MatrixText(LSpace.ModelMatrix) + MatrixText(LSpace.ModelViewMatrix));
    if Assigned(FPrograms) and LSpace.HasEntityDef then
      FCommandLines.Add(Format('entity %d', [LSpace.XrayIndex]));
  end;
  if Assigned(FPrograms) then
  begin
    FCommandLines.Add(Format('eye %s %s %s', [Bits(AView.ViewOrigin.X), Bits(AView.ViewOrigin.Y),
      Bits(AView.ViewOrigin.Z)]));
    if AView.IsXraySubview then
      FCommandLines.Add('xray');
    if AView.HasWorldSpace then
      FCommandLines.Add('world' + MatrixText(AView.Spaces[AView.WorldSpace].ModelMatrix) +
        MatrixText(AView.Spaces[AView.WorldSpace].ModelViewMatrix));
  end;
  LText := TStringBuilder.Create;
  try
    for LLight in AView.Lights do
    begin
      AddMaterial(LLight.Material);
      LText.Clear;
      LText.Append(Format('light %s %d %d %d %d %d', [string(LLight.Material.Name), Length(LLight.LocalInteractions),
        Length(LLight.GlobalInteractions), Length(LLight.TranslucentInteractions), Ord(LLight.Parms.FogLight),
        Ord(LLight.Parms.BlendLight)]));
      for LValue in LLight.ShaderRegisters do
        LText.Append(' ').Append(Bits(LValue));
      FCommandLines.Add(LText.ToString);
      if Assigned(FPrograms) then
        AddLightMembers(AView, LLight);
    end;
  finally
    LText.Free;
  end;
  for LSurface in AView.DrawSurfs do
    AddSurface(LSurface);
  FCommandLines.Add('drawview');
end;

procedure TTestD3BackendScenarioWriter.AddCopyRender(const ACommand: TD3BackendCommand);
var
  LImage: string;
begin
  if Assigned(ACommand.CopyImage) then
    LImage := string(ACommand.CopyImage.Name)
  else
    LImage := '-';
  FCommandLines.Add(Format('copyrender %s %d %d %d %d', [LImage, ACommand.CopyX, ACommand.CopyY, ACommand.CopyWidth,
    ACommand.CopyHeight]));
end;

procedure TTestD3BackendScenarioWriter.AddCommands(const ACommands: TArray<TD3BackendCommand>);
var
  LCommand: TD3BackendCommand;
begin
  for LCommand in ACommands do
    case LCommand.Kind of
      TD3BackendCommandKind.Nop:
        FCommandLines.Add('nop');
      TD3BackendCommandKind.DrawView:
        AddView(LCommand.View);
      TD3BackendCommandKind.SetBuffer:
        FCommandLines.Add(Format('setbuffer 0x%.4X %d', [LCommand.Buffer, LCommand.FrameCount]));
      TD3BackendCommandKind.SwapBuffers:
        FCommandLines.Add('swap');
      TD3BackendCommandKind.CopyRender:
        // slice 8: a command of the scenarios of harness_subviews.cpp only (Tests\Data\D3Backend\subviews)
        AddCopyRender(LCommand);
    end;
end;

procedure TTestD3BackendScenarioWriter.WriteTo(const ALines: TStrings; const AConfig: string;
  const AImageLines: TStrings);
begin
  ALines.Add(AConfig);
  ALines.AddStrings(AImageLines);
  ALines.AddStrings(FMaterialLines);
  ALines.AddStrings(FCommandLines);
  ALines.Add('execute');
  ALines.Add('dump');
end;

end.
