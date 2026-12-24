{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - FixRenderCommandList   }
{                                                                              }
{  A shader that enters the sorted list (SortNewShader) moves the sorted index }
{  of the shaders after it: the sort keys already made must follow, in the     }
{  drawSurfs of the view being filled and in the commands of the frame. The    }
{  criterion: a frame where the shader entered late draws the same calls as a  }
{  frame where it was there from the start                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.ShaderSort;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3ShaderSort = class
  public
    [Test]
    procedure DovrebbeAvvisareConLaPosizioneDellaShaderNuova;
    [Test]
    procedure NonDovrebbeAvvisareDopoUnsubscribe;
    [Test]
    procedure DovrebbeSpostareSoloGliIndiciDallaPosizioneInPoi;
    [Test]
    procedure DovrebbeTenereEntitaNebbiaELuciNellaChiaveSpostata;
    [Test]
    procedure DovrebbeDisegnareUgualeSeLaShaderDelModelloEntraDuranteLaScena;
    [Test]
    procedure DovrebbeDisegnareUgualeSeUnaShaderEntraTraLaScenaELaFineDelFotogramma;
    [Test]
    procedure DovrebbeSmettereDiAscoltareLaTabellaQuandoIlRendererMuore;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Q3Render.Frame.Renderer,
  DelphiDoom.Q3Render.Draw.List, DelphiDoom.Tests.Q3Render.Support;

type
  /// <summary>When the shader of the model is registered, and an opaque shader that the scene does not use</summary>
  TLateShader = (lsNone, lsBeforeScene, lsAfterScene);

  /// <summary>A renderer over files in memory with one md3 and a blended polygon in the scene</summary>
  TSortScene = class
  strict private
    FFiles: TMemoryFiles;
    FSystem: IQ3RenderSystem;
    FTable: TQ3ShaderTable;
    FTableKeeper: IQ3ShaderTable;
    FStream: TMemoryStream;
    FRecorder: IGlCallRecorder;
    FRenderer: TQ3Renderer;
    FModel: Integer;
    FPoly: Integer;
  public
    /// <summary>AModelShaderFirst: the shader of the md3 is in the table before the polygon one</summary>
    constructor Create(AModelShaderFirst: Boolean);
    destructor Destroy; override;
    /// <summary>One frame: the model and the polygon; the unused shader enters where ALate says</summary>
    procedure Draw(ALate: TLateShader);
    function Calls: string;
    property Table: TQ3ShaderTable read FTable;
    property TableKeeper: IQ3ShaderTable read FTableKeeper;
    property Renderer: TQ3Renderer read FRenderer;
    property Poly: Integer read FPoly;
  end;

constructor TSortScene.Create(AModelShaderFirst: Boolean);
var
  LIdentity: TQ3HandleMapper;
  LScript: string;
begin
  inherited Create;
  FFiles := TMemoryFiles.Create;
  FFiles.Add('models/test.md3', TTestSupport.Md3Bytes('textures/test/surf'));
  // the polygon adds (sort SS_BLEND0 and after), the model and the unused shader are opaque: both go before it
  LScript := 'textures/test/poly' + sLineBreak + '{' + sLineBreak + 'cull none' + sLineBreak + '{ map $whiteimage' +
    sLineBreak + 'blendFunc add }' + sLineBreak + '}' + sLineBreak + 'textures/test/surf' + sLineBreak + '{' +
    sLineBreak + '{ map $whiteimage }' + sLineBreak + '}' + sLineBreak + 'textures/test/unused' + sLineBreak + '{' +
    sLineBreak + '{ map $whiteimage }' + sLineBreak + '}' + sLineBreak;
  FSystem := TTestSupport.BuildSystem(FFiles as IQ3RenderFiles,
    [TPair<string, string>.Create('scripts/test.shader', LScript)]);
  FModel := FSystem.Models.Register('models/test.md3');
  FTable := TQ3ShaderTable.Create(FSystem.Shaders);
  FTableKeeper := FTable;
  if AModelShaderFirst then
    FTable.FindShader('textures/test/surf', LIGHTMAP_NONE);
  FPoly := FTable.FindShader('textures/test/poly', LIGHTMAP_NONE);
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

destructor TSortScene.Destroy;
begin
  FRenderer.Free;
  FStream.Free;
  inherited Destroy;
end;

procedure TSortScene.Draw(ALate: TLateShader);
var
  LRefDef: TQ3RefDef;
  LEntity: TQ3RefEntity;
  LVerts: TArray<TQ3PolyVert>;
  LIndex: Integer;
begin
  LRefDef := Default(TQ3RefDef);
  LRefDef.Width := 640;
  LRefDef.Height := 480;
  LRefDef.FovX := 90;
  LRefDef.FovY := 73.74;
  LRefDef.Time := 1000;
  LRefDef.RdFlags := RDF_NOWORLDMODEL;
  LRefDef.ViewAxis[0][0] := 1;
  LRefDef.ViewAxis[1][1] := 1;
  LRefDef.ViewAxis[2][2] := 1;
  LEntity := Default(TQ3RefEntity);
  LEntity.ReType := RT_MODEL;
  LEntity.HModel := FModel;
  LEntity.Axis[0][0] := 1;
  LEntity.Axis[1][1] := 1;
  LEntity.Axis[2][2] := 1;
  LEntity.Origin[0] := 150;
  LEntity.ShaderRGBA[3] := 255;
  SetLength(LVerts, 3);
  for LIndex := 0 to 2 do
  begin
    LVerts[LIndex] := Default(TQ3PolyVert);
    LVerts[LIndex].Xyz[0] := 100 + LIndex * 10;
    LVerts[LIndex].Xyz[1] := LIndex;
    LVerts[LIndex].Modulate[3] := 255;
  end;
  if ALate = lsBeforeScene then
    FTable.FindShader('textures/test/unused', LIGHTMAP_NONE);
  FRenderer.BeginFrame;
  FRenderer.ClearScene;
  FRenderer.AddRefEntity(LEntity);
  FRenderer.AddPolys(FPoly, 3, LVerts, 1);
  FRenderer.RenderScene(LRefDef);
  // RE_RegisterShader of cgame between RE_RenderScene and RE_EndFrame: the case of FixRenderCommandList in the C
  if ALate = lsAfterScene then
    FTable.FindShader('textures/test/unused', LIGHTMAP_NONE);
  FRenderer.EndFrame('sort');
end;

function TSortScene.Calls: string;
var
  LBytes: TBytes;
begin
  SetLength(LBytes, FStream.Size);
  FStream.Position := 0;
  if FStream.Size > 0 then
    FStream.ReadBuffer(LBytes[0], FStream.Size);
  Result := TEncoding.ANSI.GetString(LBytes);
end;

procedure TTestQ3ShaderSort.DovrebbeAvvisareConLaPosizioneDellaShaderNuova;
var
  LScene: TSortScene;
  LNotice: IQ3ShaderSortNotice;
  LPositions: TList<Integer>;
  LTicket, LOldPolySorted: Integer;
begin
  LScene := TSortScene.Create(False);
  LPositions := TList<Integer>.Create;
  try
    Assert.IsTrue(Supports(LScene.TableKeeper, IQ3ShaderSortNotice, LNotice));
    LTicket := LNotice.Subscribe(
      procedure(ASortedIndex: Integer)
      begin
        LPositions.Add(ASortedIndex);
      end);
    LOldPolySorted := LScene.Table.SortedIndexOf(LScene.Poly);
    // an opaque shader sorts before the blended one: it takes its place, the blended one moves up
    LScene.Table.FindShader('textures/test/unused', LIGHTMAP_NONE);
    Assert.AreEqual<Integer>(1, LPositions.Count, 'notices');
    // after the default shader (opaque too: the order of registration is kept), before the stencil marker
    Assert.AreEqual<Integer>(LScene.Table.SortedIndexOf(LScene.Table.FindShader('textures/test/unused',
      LIGHTMAP_NONE)), LPositions[0], 'place of the new shader');
    Assert.IsTrue(LPositions[0] <= LOldPolySorted, 'the new shader goes before the polygon');
    Assert.AreEqual<Integer>(LOldPolySorted + 1, LScene.Table.SortedIndexOf(LScene.Poly), 'place of the polygon');
    // a shader found again is no new entry
    LScene.Table.FindShader('textures/test/unused', LIGHTMAP_NONE);
    Assert.AreEqual<Integer>(1, LPositions.Count);
    LNotice.Unsubscribe(LTicket);
  finally
    LPositions.Free;
    LScene.Free;
  end;
end;

procedure TTestQ3ShaderSort.NonDovrebbeAvvisareDopoUnsubscribe;
var
  LScene: TSortScene;
  LNotice: IQ3ShaderSortNotice;
  LCalls, LTicket: Integer;
begin
  LScene := TSortScene.Create(False);
  try
    Assert.IsTrue(Supports(LScene.TableKeeper, IQ3ShaderSortNotice, LNotice));
    LCalls := 0;
    LTicket := LNotice.Subscribe(
      procedure(ASortedIndex: Integer)
      begin
        Inc(LCalls);
      end);
    LNotice.Unsubscribe(LTicket);
    // a ticket that is not there is ignored
    LNotice.Unsubscribe(LTicket + 100);
    LScene.Table.FindShader('textures/test/unused', LIGHTMAP_NONE);
    Assert.AreEqual<Integer>(0, LCalls);
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3ShaderSort.DovrebbeSpostareSoloGliIndiciDallaPosizioneInPoi;
var
  LSort: Cardinal;
  LEntity, LShader, LFog, LDlight: Integer;
begin
  LSort := (Cardinal(5) shl Q3_QSORT_SHADERNUM_SHIFT) or (Cardinal(7) shl Q3_QSORT_ENTITYNUM_SHIFT);
  TQ3DrawList.Decompose(TQ3DrawList.ShiftedSort(LSort, 5), LEntity, LShader, LFog, LDlight);
  Assert.AreEqual<Integer>(6, LShader);
  TQ3DrawList.Decompose(TQ3DrawList.ShiftedSort(LSort, 3), LEntity, LShader, LFog, LDlight);
  Assert.AreEqual<Integer>(6, LShader);
  // a shader before the new place does not move: the key is the same
  Assert.AreEqual<Cardinal>(LSort, TQ3DrawList.ShiftedSort(LSort, 6));
end;

procedure TTestQ3ShaderSort.DovrebbeTenereEntitaNebbiaELuciNellaChiaveSpostata;
var
  LSort: Cardinal;
  LEntity, LShader, LFog, LDlight: Integer;
begin
  // the world entity, fog 3, dlight 1: the C ORs the entity back without its shift (tr_shader.c 1901) and the fog
  // and the dlights of the key would become 31 and 3, the entity 7
  LSort := (Cardinal(9) shl Q3_QSORT_SHADERNUM_SHIFT) or (Cardinal(Q3_ENTITYNUM_WORLD) shl Q3_QSORT_ENTITYNUM_SHIFT) or
    (Cardinal(3) shl Q3_QSORT_FOGNUM_SHIFT) or 1;
  TQ3DrawList.Decompose(TQ3DrawList.ShiftedSort(LSort, 2), LEntity, LShader, LFog, LDlight);
  Assert.AreEqual<Integer>(10, LShader);
  Assert.AreEqual<Integer>(Q3_ENTITYNUM_WORLD, LEntity);
  Assert.AreEqual<Integer>(3, LFog);
  Assert.AreEqual<Integer>(1, LDlight);
end;

procedure TTestQ3ShaderSort.DovrebbeDisegnareUgualeSeLaShaderDelModelloEntraDuranteLaScena;
var
  LEarly, LLate: TSortScene;
  LEarlyCalls: string;
begin
  // the reference: the shader of the md3 is in the table before the polygon one (R_LoadMD3 at the registration)
  LEarly := TSortScene.Create(True);
  try
    LEarly.Draw(lsNone);
    LEarlyCalls := LEarly.Calls;
  finally
    LEarly.Free;
  end;
  // the front end finds the shader of the md3 for the first time after the polygon is in the list: the drawSurf of the
  // polygon kept the old sorted index, which is now the one of the model shader
  LLate := TSortScene.Create(False);
  try
    LLate.Draw(lsNone);
    Assert.IsTrue(Pos('glDrawElements(', LEarlyCalls) > 0, LEarlyCalls);
    Assert.AreEqual(LEarlyCalls, LLate.Calls);
  finally
    LLate.Free;
  end;
end;

procedure TTestQ3ShaderSort.DovrebbeDisegnareUgualeSeUnaShaderEntraTraLaScenaELaFineDelFotogramma;
var
  LEarly, LLate: TSortScene;
  LEarlyCalls: string;
begin
  LEarly := TSortScene.Create(True);
  try
    LEarly.Draw(lsBeforeScene);
    LEarlyCalls := LEarly.Calls;
  finally
    LEarly.Free;
  end;
  // the view is already a command: only the command list can be fixed, as in the C
  LLate := TSortScene.Create(True);
  try
    LLate.Draw(lsAfterScene);
    Assert.AreEqual(LEarlyCalls, LLate.Calls);
  finally
    LLate.Free;
  end;
end;

procedure TTestQ3ShaderSort.DovrebbeSmettereDiAscoltareLaTabellaQuandoIlRendererMuore;
var
  LTable: TQ3ShaderTable;
  LKeeper: IQ3ShaderTable;
  LScene: TSortScene;
begin
  LScene := TSortScene.Create(True);
  try
    LKeeper := LScene.TableKeeper;
    LTable := LScene.Table;
  finally
    LScene.Free;
  end;
  // the table outlives the renderer: a shader that enters now must not call into the renderer that is gone
  Assert.WillNotRaise(
    procedure
    begin
      LTable.FindShader('textures/test/unused', LIGHTMAP_NONE);
    end);
  LKeeper := nil;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ShaderSort);

end.
