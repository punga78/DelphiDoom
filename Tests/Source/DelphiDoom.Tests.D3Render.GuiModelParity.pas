{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the guis drawn by the Doom 3 renderer - parity         }
{                                                                              }
{  Parity with the real idGuiModel, R_SurfaceToTextureAxis and R_RenderGuiSurf }
{  of Doom 3, compiled with bcc32c by                                          }
{  Tools\Verifica\255\Build-Harness-GuiModel.ps1                               }
{  (Tests\Data\D3Render\guimodel). Written for the repository.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.GuiModelParity;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   Every input of the harness of the gui model (the scenarios of Tests\Data\D3Render\guimodel\scenarios, and the
  ///   draw calls the real ui code of Doom 3 made in the goldens of Tests\Data\Gui\draw) run by the classes of
  ///   IdTech4\D3Render gives the lines the real C++ wrote: counts, indexes and materials the same, floats within 4 ULP
  ///   (or 1e-6 near 0)
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderGuiModelParity = class
  public
    [Test]
    [TestCase('colori, materiali, ritaglio, rettangoli, triangoli', 'model,model.scn')]
    [TestCase('gui su una superficie, assi, ricorsione', 'guisurf,guisurf.scn')]
    [TestCase('disegno del device context vero', 'gui_draw,..\..\..\Gui\draw\draw.golden.txt')]
    [TestCase('ridisegno delle finestre vere', 'gui_redraw,..\..\..\Gui\draw\redraw.golden.txt')]
    [TestCase('ridisegno delle finestre vere, altri casi', 'gui_redraw2,..\..\..\Gui\draw\redraw2.golden.txt')]
    [TestCase('eventi delle finestre vere', 'gui_events,..\..\..\Gui\draw\events.golden.txt')]
    [TestCase('slider veri', 'gui_slider,..\..\..\Gui\draw\slider.golden.txt')]
    [TestCase('scelte vere', 'gui_choice,..\..\..\Gui\draw\choice.golden.txt')]
    [TestCase('bind e field veri', 'gui_bind,..\..\..\Gui\draw\bind.golden.txt')]
    [TestCase('edit veri', 'gui_edit,..\..\..\Gui\draw\edit.golden.txt')]
    [TestCase('liste vere', 'gui_list,..\..\..\Gui\draw\list.golden.txt')]
    procedure DovrebbeDareLeRigheDelCpp(const AName, AInput: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Math, System.Generics.Collections,
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.Geometry.Vec3,
  DelphiDoom.Models.Static.Types, DelphiDoom.Gui.Material.Intf, DelphiDoom.Gui.DeviceContext.Intf,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.GuiModel.Types, DelphiDoom.D3Render.GuiModel,
  DelphiDoom.D3Render.GuiModelDeviceContext, DelphiDoom.D3Render.GuiSurfaceAxis,
  DelphiDoom.D3Render.GuiSurfaceRenderer, DelphiDoom.D3Render.RenderGui.Intf, DelphiDoom.Tests.D3Render.GuiFakes;

const
  DATA_PATH = '..\..\..\..\Tests\Data\D3Render\guimodel';
  MAX_ULPS = 4;
  NEAR_ZERO = 1e-6;

type
  /// <summary>The state of an input run by the Delphi classes, as the driver of the harness</summary>
  TRunner = class
  strict private
    FLines: TStrings;
    FMaterials: TD3FakeGuiMaterials;
    FMaterialsRef: IGuiMaterialLookup;
    FModel: TD3GuiModel;
    FDevice: IGuiDeviceContext;
    FRenderer: TD3GuiSurfaceRenderer;
    FWorldModelView: TD3Matrix4;
    FVerts: TList<TStaticDrawVert>;
    FIndexes: TList<Integer>;
    FGuiLines: TStringList;
    function Material(const AName: string): IGuiMaterial;
    function RunDraw(const AWords: TArray<string>): Boolean;
    procedure Flush;
    procedure Render(const AWords: TArray<string>; const AOnlyAxis: Boolean);
    procedure PrintEmitted(const ASurface: TD3GuiEmittedSurface);
  public
    constructor Create(const ALines: TStrings);
    destructor Destroy; override;
    procedure Run(const AFileName: string);
  end;

function DataFolder: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), DATA_PATH));
end;

function Bits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

// a float: its bits when the word is exactly 8 hex digits, otherwise a decimal number (the rule of the driver)
function Num(const AWord: string): Single;
var
  LBits: Cardinal;
  LChar: Char;
  LHex: Boolean;
begin
  LHex := Length(AWord) = 8;
  for LChar in AWord do
    LHex := LHex and CharInSet(LChar, ['0'..'9', 'A'..'F', 'a'..'f']);
  if not LHex then
    Exit(StrToFloat(AWord, TFormatSettings.Invariant));
  LBits := StrToUInt('$' + AWord);
  Result := PSingle(@LBits)^;
end;

function Words(const ALine: string): TArray<string>;
begin
  Result := ALine.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
end;

function VertText(const ATag: string; const AVert: TStaticDrawVert): string;
begin
  Result := Format('%s %s %s %s %s %s', [ATag, Bits(AVert.Xyz.X), Bits(AVert.Xyz.Y), Bits(AVert.Xyz.Z),
    Bits(AVert.St.X), Bits(AVert.St.Y)]);
end;

function MatrixText(const ATag: string; const AMatrix: TD3Matrix4): string;
var
  LIndex: Integer;
begin
  Result := ATag;
  for LIndex := 0 to 15 do
    Result := Result + ' ' + Bits(AMatrix[LIndex]);
end;

function MaterialName(const AMaterial: IGuiMaterial): string;
begin
  if Assigned(AMaterial) then
    Result := string(AMaterial.GetName)
  else
    Result := '-';
end;

{ TRunner }

constructor TRunner.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
  FMaterials := TD3FakeGuiMaterials.Create;
  FMaterialsRef := FMaterials;
  FModel := TD3GuiModel.Create(FMaterials.FindMaterial('_default'));
  FDevice := TD3GuiModelDeviceContext.Create(FModel);
  FRenderer := TD3GuiSurfaceRenderer.Create(FModel);
  FVerts := TList<TStaticDrawVert>.Create;
  FIndexes := TList<Integer>.Create;
  FGuiLines := TStringList.Create;
  FillChar(FWorldModelView, SizeOf(FWorldModelView), 0);
end;

destructor TRunner.Destroy;
begin
  FGuiLines.Free;
  FIndexes.Free;
  FVerts.Free;
  FRenderer.Free;
  FDevice := nil;
  FModel.Free;
  inherited Destroy;
end;

function TRunner.Material(const AName: string): IGuiMaterial;
begin
  Result := FMaterials.FindMaterial(AnsiString(AName));
end;

function TRunner.RunDraw(const AWords: TArray<string>): Boolean;
var
  LQuad: TGuiQuad;
  LCorner: Integer;
  LPoints: array[0..5] of TIdVec2;
begin
  Result := True;
  if (AWords[0] = 'C') and (Length(AWords) = 5) then
    FDevice.SetColor(TIdVec4.Create(Num(AWords[1]), Num(AWords[2]), Num(AWords[3]), Num(AWords[4])))
  else if (AWords[0] = 'Q') and (Length(AWords) = 23) then
  begin
    for LCorner := 0 to 3 do
    begin
      LQuad[LCorner].Xyz := TIdVec3.Create(Num(AWords[3 + LCorner * 5]), Num(AWords[4 + LCorner * 5]),
        Num(AWords[5 + LCorner * 5]));
      LQuad[LCorner].S := Num(AWords[6 + LCorner * 5]);
      LQuad[LCorner].T := Num(AWords[7 + LCorner * 5]);
    end;
    FDevice.DrawStretchPic(LQuad, Material(AWords[1]), StrToInt(AWords[2]) <> 0);
  end
  else if (AWords[0] = 'PIC') and (Length(AWords) = 10) then
    FModel.DrawStretchPic(Num(AWords[2]), Num(AWords[3]), Num(AWords[4]), Num(AWords[5]), Num(AWords[6]),
      Num(AWords[7]), Num(AWords[8]), Num(AWords[9]), Material(AWords[1]))
  else if (AWords[0] = 'TRI') and (Length(AWords) = 14) then
  begin
    for LCorner := 0 to 5 do
      LPoints[LCorner] := TIdVec2.Create(Num(AWords[2 + LCorner * 2]), Num(AWords[3 + LCorner * 2]));
    FModel.DrawStretchTri(LPoints[0], LPoints[1], LPoints[2], LPoints[3], LPoints[4], LPoints[5],
      Material(AWords[1]));
  end
  else
    Result := False;
end;

procedure TRunner.Flush;
var
  LIndex: Integer;
  LSurface: TD3GuiModelSurface;
  LText: TStringBuilder;
begin
  if FModel.NumVerts > 0 then
  begin
    FLines.Add(Format('MODEL %d %d %d', [FModel.NumSurfaces, FModel.NumVerts, FModel.NumIndexes]));
    for LIndex := 0 to FModel.NumSurfaces - 1 do
    begin
      LSurface := FModel.Surfaces[LIndex];
      FLines.Add(Format('S %d %s %s %s %s %s %d %d %d %d', [LIndex, MaterialName(LSurface.Material),
        Bits(LSurface.Color[0]), Bits(LSurface.Color[1]), Bits(LSurface.Color[2]), Bits(LSurface.Color[3]),
        LSurface.FirstVert, LSurface.NumVerts, LSurface.FirstIndex, LSurface.NumIndexes]));
    end;
    for LIndex := 0 to FModel.NumVerts - 1 do
      FLines.Add(VertText('V', FModel.Verts[LIndex]));
    LText := TStringBuilder.Create('I');
    try
      for LIndex := 0 to FModel.NumIndexes - 1 do
        LText.Append(' ').Append(FModel.Indexes[LIndex]);
      FLines.Add(LText.ToString);
    finally
      LText.Free;
    end;
  end;
  FModel.Clear;
end;

procedure TRunner.PrintEmitted(const ASurface: TD3GuiEmittedSurface);
var
  LIndex: Integer;
  LText: TStringBuilder;
begin
  FLines.Add(Format('E %s %s %s %s %s %d %d %d', [MaterialName(ASurface.Material), Bits(ASurface.ShaderParms[0]),
    Bits(ASurface.ShaderParms[1]), Bits(ASurface.ShaderParms[2]), Bits(ASurface.ShaderParms[3]),
    Length(ASurface.Verts), Length(ASurface.Indexes), Ord(ASurface.WeaponDepthHack)]));
  FLines.Add(MatrixText('EM', ASurface.ModelMatrix));
  FLines.Add(MatrixText('EMV', ASurface.ModelViewMatrix));
  for LIndex := 0 to High(ASurface.Verts) do
    FLines.Add(VertText('EV', ASurface.Verts[LIndex]));
  LText := TStringBuilder.Create('EI');
  try
    for LIndex := 0 to High(ASurface.Indexes) do
      LText.Append(' ').Append(ASurface.Indexes[LIndex]);
    FLines.Add(LText.ToString);
  finally
    LText.Free;
  end;
end;

procedure TRunner.Render(const AWords: TArray<string>; const AOnlyAxis: Boolean);
var
  LOrigin: TGeoVec3;
  LAxis: TD3GuiTextureAxis;
  LAxisIndex, LIndex, LBefore: Integer;
  LText: string;
  LMatrix: TD3Matrix4;
  LGui: ID3RenderGui;
  LEmitted: TArray<TD3GuiEmittedSurface>;
  LSurface: TD3GuiEmittedSurface;
  LVerts: TArray<TStaticDrawVert>;
  LIndexes: TArray<Integer>;
begin
  LVerts := FVerts.ToArray;
  LIndexes := FIndexes.ToArray;
  LOrigin := TGeoVec3.Make(0, 0, 0);
  TD3GuiSurfaceAxis.SurfaceToTextureAxis(LVerts, LIndexes, LOrigin, LAxis);
  LText := Format('AXIS %s %s %s', [Bits(LOrigin.X), Bits(LOrigin.Y), Bits(LOrigin.Z)]);
  for LAxisIndex := 0 to 2 do
    LText := LText + Format(' %s %s %s', [Bits(LAxis[LAxisIndex].X), Bits(LAxis[LAxisIndex].Y),
      Bits(LAxis[LAxisIndex].Z)]);
  FLines.Add(LText);
  if AOnlyAxis then
    Exit;
  for LIndex := 0 to 15 do
    LMatrix[LIndex] := Num(AWords[3 + LIndex]);
  LGui := TD3FakeRenderGui.Create(
    procedure(ATime: Integer)
    var
      LLine: string;
    begin
      FLines.Add(Format('REDRAW %d', [ATime]));
      for LLine in FGuiLines do
        RunDraw(Words(LLine));
    end);
  LBefore := FRenderer.GuiSurfaces;
  LEmitted := FRenderer.Render(LGui, LVerts, LIndexes, LMatrix, FWorldModelView, StrToInt(AWords[2]) <> 0,
    StrToInt(AWords[1]));
  // R_AddDrawSurf of the harness prints every surface in the order of the model
  for LSurface in LEmitted do
    PrintEmitted(LSurface);
  FLines.Add(Format('RENDER %d %d', [FRenderer.GuiSurfaces - LBefore, FRenderer.RecursionLevel]));
end;

procedure TRunner.Run(const AFileName: string);
var
  LInput: TStringList;
  LLine: string;
  LWords: TArray<string>;
  LInGui: Boolean;
  LVert: TStaticDrawVert;
  LIndex: Integer;
begin
  LInput := TStringList.Create;
  try
    LInput.LoadFromFile(AFileName);
    LInGui := False;
    for LLine in LInput do
    begin
      LWords := Words(LLine);
      if (Length(LWords) = 0) or (LWords[0].StartsWith('#') and (LWords[0] <> '##')) then
        Continue;
      if LInGui then
      begin
        if LWords[0] = 'endgui' then
          LInGui := False
        else
          FGuiLines.Add(LLine);
        Continue;
      end;
      if LWords[0] = '##' then
      begin
        Flush;
        FLines.Add(LLine);
      end
      else if (LWords[0] = '>') or (LWords[0] = 'flush') then
        Flush
      else if RunDraw(LWords) then
        // a draw call
      else if (LWords[0] = 'view') and (Length(LWords) = 17) then
      begin
        for LIndex := 0 to 15 do
          FWorldModelView[LIndex] := Num(LWords[1 + LIndex]);
      end
      else if LWords[0] = 'surface' then
      begin
        FVerts.Clear;
        FIndexes.Clear;
        FGuiLines.Clear;
      end
      else if (LWords[0] = 'v') and (Length(LWords) = 6) then
      begin
        LVert.Clear;
        LVert.Xyz := TIdVec3.Create(Num(LWords[1]), Num(LWords[2]), Num(LWords[3]));
        LVert.St := TIdVec2.Create(Num(LWords[4]), Num(LWords[5]));
        FVerts.Add(LVert);
      end
      else if (LWords[0] = 'i') and (Length(LWords) = 4) then
      begin
        FIndexes.Add(StrToInt(LWords[1]));
        FIndexes.Add(StrToInt(LWords[2]));
        FIndexes.Add(StrToInt(LWords[3]));
      end
      else if LWords[0] = 'gui' then
        LInGui := True
      else if (LWords[0] = 'skip') and (Length(LWords) = 2) then
        FRenderer.SkipGuiShaders := StrToInt(LWords[1]) = 1
      else if (LWords[0] = 'recursion') and (Length(LWords) = 2) then
        FRenderer.RecursionLevel := StrToInt(LWords[1])
      else if (LWords[0] = 'render') and (Length(LWords) = 19) then
        Render(LWords, False)
      else if LWords[0] = 'axis' then
        Render(LWords, True);
    end;
    Flush;
  finally
    LInput.Free;
  end;
end;

function SameWords(const AGolden, AActual: string): Boolean;
var
  LGolden, LActual: TArray<string>;
  LIndex: Integer;
  LGoldenBits, LActualBits: Cardinal;
  LGoldenValue, LActualValue: Single;
begin
  if AGolden = AActual then
    Exit(True);
  LGolden := Words(AGolden);
  LActual := Words(AActual);
  if Length(LGolden) <> Length(LActual) then
    Exit(False);
  for LIndex := 0 to High(LGolden) do
  begin
    if LGolden[LIndex] = LActual[LIndex] then
      Continue;
    // only floats as bits may differ: by a few ULP, or both near zero
    if (Length(LGolden[LIndex]) <> 8) or (Length(LActual[LIndex]) <> 8) then
      Exit(False);
    if not TryStrToUInt('$' + LGolden[LIndex], LGoldenBits) or not TryStrToUInt('$' + LActual[LIndex], LActualBits) then
      Exit(False);
    LGoldenValue := PSingle(@LGoldenBits)^;
    LActualValue := PSingle(@LActualBits)^;
    if (Abs(LGoldenValue) < NEAR_ZERO) and (Abs(LActualValue) < NEAR_ZERO) then
      Continue;
    if (LGoldenBits xor LActualBits) and $80000000 <> 0 then
      Exit(False);
    if Abs(Int64(LGoldenBits) - Int64(LActualBits)) > MAX_ULPS then
      Exit(False);
  end;
  Result := True;
end;

{ TTestD3RenderGuiModelParity }

procedure TTestD3RenderGuiModelParity.DovrebbeDareLeRigheDelCpp(const AName, AInput: string);
var
  LGolden, LActual: TStringList;
  LRunner: TRunner;
  LInput: string;
  LIndex: Integer;
begin
  LInput := TPath.GetFullPath(TPath.Combine(TPath.Combine(DataFolder, 'scenarios'), AInput));
  LGolden := TStringList.Create;
  LActual := TStringList.Create;
  try
    LGolden.LoadFromFile(TPath.Combine(DataFolder, 'golden\' + AName + '.golden.txt'));
    LRunner := TRunner.Create(LActual);
    try
      LRunner.Run(LInput);
    finally
      LRunner.Free;
    end;
    for LIndex := 0 to Min(LGolden.Count, LActual.Count) - 1 do
      if not SameWords(LGolden[LIndex], LActual[LIndex]) then
      begin
        LActual.SaveToFile(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)),
          'DelphiDoom.Tests.D3Render.guimodel.' + AName + '.actual.txt'));
        Assert.Fail(Format('line %d: golden "%s", actual "%s"', [LIndex + 1, LGolden[LIndex], LActual[LIndex]]));
      end;
    Assert.AreEqual(LGolden.Count, LActual.Count, 'lines');
  finally
    LActual.Free;
    LGolden.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderGuiModelParity);

end.
