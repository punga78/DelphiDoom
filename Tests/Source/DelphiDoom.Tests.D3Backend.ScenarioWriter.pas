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
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   The scenario of a frame: the materials of every surface and light (once, before the views), then the commands;
  ///   the images are lines given by the caller. The vertexes are read from the cache while the frame lives
  /// </summary>
  TTestD3BackendScenarioWriter = class
  strict private
    FCache: ID3VertexCache;
    FMaterials: TDictionary<AnsiString, Boolean>;
    FMaterialLines: TStringList;
    FCommandLines: TStringList;
    procedure AddMaterial(const AMaterial: ID3BackendMaterial);
    procedure AddView(const AView: TD3BackendView);
    procedure AddSurface(const ASurface: TD3BackendSurface);
  public
    /// <summary>The vertexes come from ACache</summary>
    constructor Create(const ACache: ID3VertexCache);
    destructor Destroy; override;
    /// <summary>Single as #XXXXXXXX</summary>
    class function Bits(const AValue: Single): string; static;
    /// <summary>The 16 floats of a matrix</summary>
    class function MatrixText(const AMatrix: TD3Matrix4): string; static;
    /// <summary>The commands (RC_DRAW_VIEW, RC_SET_BUFFER, RC_SWAP_BUFFERS, RC_NOP; not RC_COPY_RENDER)</summary>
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
  DelphiDoom.D3Render.ScreenRect;

const
  SCopyRender = 'RC_COPY_RENDER has no command in the scenarios of the harness';

function RectText(const ARect: TD3ScreenRect): string;
begin
  Result := Format('%d %d %d %d', [ARect.X1, ARect.Y1, ARect.X2, ARect.Y2]);
end;

{ TTestD3BackendScenarioWriter }

constructor TTestD3BackendScenarioWriter.Create(const ACache: ID3VertexCache);
begin
  inherited Create;
  FCache := ACache;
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
    FCommandLines.Add('vert ' + Bits(LVertex.Xyz[0]) + ' ' + Bits(LVertex.Xyz[1]) + ' ' + Bits(LVertex.Xyz[2]) + ' ' +
      Bits(LVertex.St[0]) + ' ' + Bits(LVertex.St[1]) + ' ' + Bits(LVertex.Normal[0]) + ' ' + Bits(LVertex.Normal[1]) +
      ' ' + Bits(LVertex.Normal[2]));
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
    FCommandLines.Add(Format('space %d %s', [Ord(LSpace.WeaponDepthHack), Bits(LSpace.ModelDepthHack)]) +
      MatrixText(LSpace.ModelMatrix) + MatrixText(LSpace.ModelViewMatrix));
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
    end;
  finally
    LText.Free;
  end;
  for LSurface in AView.DrawSurfs do
    AddSurface(LSurface);
  FCommandLines.Add('drawview');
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
        raise Exception.Create(SCopyRender);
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
