{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render frontend - mars_city1 for the backend     }
{                                                                              }
{  Writes the views of info_player_start of the real mars_city1 (the areas of  }
{  the .proc with the triangles of the surfaces, the materials of the PK4      }
{  files) as a scenario of the parity harness of the backend (issue #255,      }
{  slice 2): Tools\Verifica\255\Build-Harness-Backend.ps1 -External <folder>   }
{  writes the golden of the real C++ next to it, and TTestD3BackendMarsCity    }
{  (Tests.D3Backend) compares TD3Backend with it. Only with                    }
{  DD_D3BACKEND_FOLDER=<folder>, outside the repository: the scenario has the  }
{  commercial vertices. Without the variable or the data the test passes       }
{  saying so.                                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.MarsCityBackend;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Decl.Intf,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types;

type
  [TestFixture]
  [Category('D3Render')]
  [Category('RealData')]
  TTestD3RenderMarsCityBackend = class
  strict private
    FLines: TStringList;
    FImages: TDictionary<AnsiString, Integer>;
    FMaterials: TDictionary<AnsiString, Boolean>;
    FImageLines: TStringList;
    FMaterialLines: TStringList;
    FTexgens: array[0..7] of Integer;
    FMissingMaterials: Integer;
    FNoGeometry: Integer;
    class function Bits(const AValue: Single): string; static;
    class function MatrixText(const AMatrix: TD3Matrix4): string; static;
    function ImageNumber(const AName: AnsiString; const ACube: Boolean): Integer;
    function AddMaterial(const ADecls: IDeclManager; const AName: AnsiString): Boolean;
    procedure AddView(const ADecls: IDeclManager; const AView: TD3RenderView; const AScene: TD3SceneResult);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScrivereLeVisteDellaPartenzaPerIlBackend;
  end;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  System.Zip,
  Winapi.Windows,
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Wad.Fs.Types,
  DelphiDoom.Decl.Types,
  DelphiDoom.Decl.Material.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Decl.Factory,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.World.Intf,
  DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.SurfaceTextureCoordinates.Intf,
  DelphiDoom.D3Render.ViewSetup,
  DelphiDoom.D3Render.MatrixProduct,
  DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.Factory,
  DelphiDoom.D3Render.ModelFactory,
  DelphiDoom.Tests.IdLib.Fakes,
  DelphiDoom.Tests.D3Render.Sample,
  DelphiDoom.Tests.D3Render.MarsCity;

const
  SFolderVariable = 'DD_D3BACKEND_FOLDER';
  SNoFolder = 'DD_D3BACKEND_FOLDER not set: the scenario of mars_city1 for the backend is not written';
  SNoData = 'Doom 3 data not found (pak000.pk4): test skipped';
  SPak = 'pak000.pk4';
  SProc = 'maps/game/mars_city1.proc';
  SMapFile = 'maps/game/mars_city1.map';
  SMapName = 'maps/game/mars_city1';
  SScenario = 'mars_city1.scn';
  // pm_normalviewheight of the player
  EYE_HEIGHT = 68;

function ReadEntry(const AZip: TZipFile; const AName: string): AnsiString;
var
  LBytes: TBytes;
begin
  AZip.Read(AName, LBytes);
  SetString(Result, PAnsiChar(@LBytes[0]), Length(LBytes));
end;

{ TTestD3RenderMarsCityBackend }

procedure TTestD3RenderMarsCityBackend.Setup;
begin
  FLines := TStringList.Create;
  FImageLines := TStringList.Create;
  FMaterialLines := TStringList.Create;
  FImages := TDictionary<AnsiString, Integer>.Create;
  FMaterials := TDictionary<AnsiString, Boolean>.Create;
end;

procedure TTestD3RenderMarsCityBackend.TearDown;
begin
  FMaterials.Free;
  FImages.Free;
  FMaterialLines.Free;
  FImageLines.Free;
  FLines.Free;
end;

class function TTestD3RenderMarsCityBackend.Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := '#' + IntToHex(PCardinal(@LValue)^, 8);
end;

class function TTestD3RenderMarsCityBackend.MatrixText(const AMatrix: TD3Matrix4): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to 15 do
    Result := Result + ' ' + Bits(AMatrix[LIndex]);
end;

function TTestD3RenderMarsCityBackend.ImageNumber(const AName: AnsiString; const ACube: Boolean): Integer;
var
  LKey: AnsiString;
begin
  // the image names have spaces (image programs): the scenario names them by number; texnum 5 and 6 are the
  // images of every view
  if ACube then
    LKey := 'cube:' + AName
  else
    LKey := AName;
  if not FImages.TryGetValue(LKey, Result) then
  begin
    Result := 100 + FImages.Count;
    FImages.Add(LKey, Result);
    if ACube then
      FImageLines.Add(Format('image img%d 3 %d', [Result, Result]))
    else
      FImageLines.Add(Format('image img%d 1 %d', [Result, Result]));
    FImageLines.Add(Format('# img%d = %s', [Result, string(LKey)]));
  end;
end;

function TTestD3RenderMarsCityBackend.AddMaterial(const ADecls: IDeclManager; const AName: AnsiString): Boolean;
var
  LDecl: IDecl;
  LMaterial: IDeclMaterial;
  LStage: TMaterialStage;
  LIndex: Integer;
  LImage: string;
  LFlags: Integer;
begin
  if FMaterials.TryGetValue(AName, Result) then
    Exit;
  LDecl := ADecls.FindType(DECL_MATERIAL, AName, False);
  Result := Assigned(LDecl) and Supports(LDecl, IDeclMaterial, LMaterial);
  FMaterials.Add(AName, Result);
  if not Result then
  begin
    Inc(FMissingMaterials);
    Exit;
  end;
  LFlags := 0;
  if LMaterial.TestMaterialFlag(MF_POLYGONOFFSET) then
    LFlags := MF_POLYGONOFFSET;
  FMaterialLines.Add(Format('material %s %d %d %s %d %s', [string(AName), Ord(LMaterial.IsDrawn),
    Ord(LMaterial.Coverage), Bits(LMaterial.GetSort), LFlags, Bits(LMaterial.GetPolygonOffset)]));
  for LIndex := 0 to LMaterial.GetNumStages - 1 do
  begin
    LStage := LMaterial.GetStage(LIndex);
    if LStage.Texture.HasImage then
      LImage := Format('img%d', [ImageNumber(LStage.Texture.Image.Name,
        LStage.Texture.Image.CubeMap <> TMaterialCubeMap.Flat2D)])
    else
      LImage := '-';
    if (LMaterial.Coverage = TMaterialCoverage.Perforated) and LStage.HasAlphaTest then
      Inc(FTexgens[Ord(LStage.Texture.Texgen)]);
    FMaterialLines.Add(Format('stage %d %d %d %d %d %d %d %s %d %d %d %d %d %d %d %d %s', [LStage.ConditionRegister,
      Ord(LStage.HasAlphaTest), LStage.AlphaTestRegister, LStage.ColorRegisters[0], LStage.ColorRegisters[1],
      LStage.ColorRegisters[2], LStage.ColorRegisters[3], LImage, Ord(LStage.Texture.Texgen),
      Ord(LStage.Texture.HasMatrix), LStage.Texture.Matrix[0, 0], LStage.Texture.Matrix[0, 1],
      LStage.Texture.Matrix[0, 2], LStage.Texture.Matrix[1, 0], LStage.Texture.Matrix[1, 1],
      LStage.Texture.Matrix[1, 2], Bits(LStage.PrivatePolygonOffset)]));
  end;
end;

procedure TTestD3RenderMarsCityBackend.AddView(const ADecls: IDeclManager; const AView: TD3RenderView;
  const AScene: TD3SceneResult);
var
  LSetup: TD3ViewSetup;
  LIdentity, LModelView: TD3Matrix4;
  LSurface: TD3DrawSurf;
  LRect: TD3ScreenRect;
  LVerts: TArray<TIdVec3>;
  LCoordinates: ID3SurfaceTextureCoordinates;
  LTexture: TArray<TIdVec2>;
  LText: TStringBuilder;
  LIndex: Integer;
  LRegister: Single;
begin
  LSetup := TD3ViewSetup.Create(AView);
  try
    LRect := AView.Viewport;
    FLines.Add(Format('view 1 0 %d %d %d %d %d %d %d %d', [LRect.X1, LRect.Y1, LRect.X2, LRect.Y2,
      LSetup.Scissor.X1, LSetup.Scissor.Y1, LSetup.Scissor.X2, LSetup.Scissor.Y2]));
    FLines.Add('projection' + MatrixText(LSetup.ProjectionMatrix));
    // only the models of the areas are in the world: their model matrix is the identity, the space of every surface
    // is the world space (R_SetViewMatrix, then myGlMultMatrix with the identity)
    LIdentity := TD3Transform.AxisToModelMatrix(TIdMat3.Identity, TIdVec3.Create(0, 0, 0));
    LModelView := TD3MatrixProduct.Multiply(LIdentity, LSetup.ModelViewMatrix);
    FLines.Add('space 0 0' + MatrixText(LIdentity) + MatrixText(LModelView));
    LText := TStringBuilder.Create;
    try
      for LSurface in AScene.DrawSurfs do
      begin
        if not AddMaterial(ADecls, LSurface.MaterialName) then
          Continue;
        LRect := LSurface.ScissorRect;
        if not Assigned(LSurface.Ambient) then
        begin
          Inc(FNoGeometry);
          FLines.Add(Format('surf 0 %s %d %d %d %d 0', [string(LSurface.MaterialName), LRect.X1, LRect.Y1,
            LRect.X2, LRect.Y2]));
          Continue;
        end;
        FLines.Add(Format('surf 0 %s %d %d %d %d 1', [string(LSurface.MaterialName), LRect.X1, LRect.Y1, LRect.X2,
          LRect.Y2]));
        LText.Clear;
        LText.Append('regs');
        for LRegister in LSurface.ShaderRegisters do
          LText.Append(' ').Append(Bits(LRegister));
        FLines.Add(LText.ToString);
        LText.Clear;
        LText.Append('idx');
        for LIndex in LSurface.Ambient.Indexes do
          LText.Append(' ').Append(LIndex);
        FLines.Add(LText.ToString);
        LVerts := LSurface.Ambient.Verts;
        LTexture := nil;
        if Supports(LSurface.Ambient, ID3SurfaceTextureCoordinates, LCoordinates) then
          LTexture := LCoordinates.TextureCoordinates;
        for LIndex := 0 to High(LVerts) do
          if LIndex <= High(LTexture) then
            FLines.Add('vert ' + Bits(LVerts[LIndex].X) + ' ' + Bits(LVerts[LIndex].Y) + ' ' + Bits(LVerts[LIndex].Z) +
              ' ' + Bits(LTexture[LIndex].X) + ' ' + Bits(LTexture[LIndex].Y))
          else
            FLines.Add('vert ' + Bits(LVerts[LIndex].X) + ' ' + Bits(LVerts[LIndex].Y) + ' ' + Bits(LVerts[LIndex].Z) +
              ' 0 0');
      end;
    finally
      LText.Free;
    end;
    FLines.Add('drawview');
  finally
    LSetup.Free;
  end;
end;

procedure TTestD3RenderMarsCityBackend.DovrebbeScrivereLeVisteDellaPartenzaPerIlBackend;
var
  LFolder, LBase, LSaveFolder: string;
  LZip: TZipFile;
  LFilesObject: TIdLibMemoryFileSystem;
  LFiles: IIdLibFileSystem;
  LMap: AnsiString;
  LSettings: TGameFsSettings;
  LDecls: IDeclManager;
  LWorld: ID3RenderWorld;
  LScenes: ID3RenderScenes;
  LEye: TIdVec3;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LYaw, LSurfaces: Integer;
  LOutput: TStringList;
begin
  LFolder := GetEnvironmentVariable(SFolderVariable);
  if LFolder = '' then
  begin
    Assert.Pass(SNoFolder);
    Exit;
  end;
  LBase := TTestD3RenderMarsCity.Base;
  if LBase = '' then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;

  LFilesObject := TIdLibMemoryFileSystem.Create;
  LFiles := LFilesObject;
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(LBase, SPak), zmRead);
    LFilesObject.SetFile(SProc, ReadEntry(LZip, SProc));
    LMap := ReadEntry(LZip, SMapFile);
  finally
    LZip.Free;
  end;
  LSaveFolder := TPath.Combine(TPath.GetTempPath, 'dd_d3backend_' + IntToStr(GetCurrentProcessId));
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := ExtractFileDir(ExcludeTrailingPathDelimiter(LBase));
  LSettings.SavePath := LSaveFolder;
  try
    LDecls := TDeclFactory.CreateStandardManagerOnDisk(LSettings);
    LWorld := TD3RenderFactory.CreateWorld(LFiles, nil, TD3RenderFactory.CreateDeclMaterials(LDecls),
      TD3RenderModelFactory.CreateSurfaceCleanup(nil));
    Assert.IsTrue(LWorld.InitFromMap(SMapName));
    Assert.IsTrue(Supports(LWorld, ID3RenderScenes, LScenes));

    LEye := TTestD3RenderMarsCity.PlayerStart(LMap);
    LEye.Z := LEye.Z + EYE_HEIGHT;
    FLines.Add('setbuffer 0x0405 1');
    // two views of the start (0 and 180 degrees), one frame
    LSurfaces := 0;
    for LYaw in [0, 180] do
    begin
      LView := TD3RenderSample.View(LEye, LYaw);
      LScene := LScenes.RenderScene(LView);
      Inc(LSurfaces, Length(LScene.DrawSurfs));
      AddView(LDecls, LView, LScene);
    end;
    FLines.Add('swap');
    FLines.Add('execute');
    FLines.Add('dump');

    LOutput := TStringList.Create;
    try
      LOutput.Add('# mars_city1: two views of info_player_start written by TTestD3RenderMarsCityBackend (commercial ' +
        'data: never in the repository)');
      LOutput.Add('config units=8 imageunits=16 width=640 height=480 stencil=8');
      LOutput.Add('image _white 1 5');
      LOutput.Add('image _alphaNotch 1 6');
      LOutput.AddStrings(FImageLines);
      LOutput.AddStrings(FMaterialLines);
      LOutput.AddStrings(FLines);
      ForceDirectories(LFolder);
      LOutput.SaveToFile(TPath.Combine(LFolder, SScenario), TEncoding.ASCII);
    finally
      LOutput.Free;
    end;
    System.Writeln(Format('mars_city1 backend: %d surfaces in 2 views, %d materials (%d not found), %d images, ' +
      '%d surfaces without triangles; alpha tested stages of perforated materials by texgen: %d explicit, ' +
      '%d diffuse cube, %d reflect cube, %d skybox, %d wobble sky, %d screen, %d screen2, %d glass warp',
      [LSurfaces, FMaterials.Count, FMissingMaterials, FImages.Count, FNoGeometry, FTexgens[0], FTexgens[1],
      FTexgens[2], FTexgens[3], FTexgens[4], FTexgens[5], FTexgens[6], FTexgens[7]]));
    Assert.IsTrue(LSurfaces > 0);
  finally
    LScenes := nil;
    LWorld := nil;
    LDecls := nil;
    if TDirectory.Exists(LSaveFolder) then
      TDirectory.Delete(LSaveFolder, True);
  end;
end;

end.
