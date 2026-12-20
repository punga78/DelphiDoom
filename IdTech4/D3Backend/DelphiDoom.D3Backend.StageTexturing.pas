{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the texturing of a stage                       }
{                                                                              }
{  Port of RB_GetShaderTextureMatrix, RB_LoadShaderTextureMatrix              }
{  (tr_render.cpp), RB_PrepareStageTexturing and RB_FinishStageTexturing      }
{  (draw_common.cpp) of the Doom 3 GPL Source Code, the ARB2 path of every     }
{  texgen. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.   }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source  }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.StageTexturing;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ShaderPassImages.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState;

type
  /// <summary>
  ///   The texture matrix, the private polygon offset and the texgens of a stage before and after it is drawn, as the
  ///   ARB2 backend does them (tr.backEndRenderer is BE_ARB2): TG_EXPLICIT, TG_DIFFUSE_CUBE, TG_SKYBOX_CUBE and
  ///   TG_WOBBLESKY_CUBE (the dynamic texture coordinates of the surface), TG_SCREEN, TG_SCREEN2, TG_GLASSWARP (the
  ///   fragment program FPROG_GLASSWARP on the scratch images) and TG_REFLECT_CUBE (the environment programs, with
  ///   the bump stage of the material if it has one)
  /// </summary>
  TD3StageTexturing = class sealed
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3BackendDrawSettings;
    FViewState: TD3BackendViewState;
    FVertexCache: ID3VertexCache;
    FImages: ID3BackendImages;
    FShaderImages: ID3BackendShaderPassImages;
    procedure SetScreenTexgen(const ASurface: TD3BackendSurface);
    procedure PrepareGlassWarp(const ASurface: TD3BackendSurface);
    procedure FinishGlassWarp(const AStage: TMaterialStage; const ASurface: TD3BackendSurface);
    procedure PrepareReflectCube(const ASurface: TD3BackendSurface; const AVertices: PD3DrawVert);
    procedure FinishReflectCube(const ASurface: TD3BackendSurface);
    class function BumpStage(const AMaterial: ID3BackendMaterial): Integer; static;
  public
    /// <summary>
    ///   EArgumentNilException if a dependency is nil, except AShaderImages: without them a TG_GLASSWARP stage is an
    ///   ED3BackendException. The view state is not owned
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3BackendDrawSettings;
      const AViewState: TD3BackendViewState; const AVertexCache: ID3VertexCache; const AImages: ID3BackendImages;
      const AShaderImages: ID3BackendShaderPassImages);
    /// <summary>RB_GetShaderTextureMatrix: the texture matrix of the stage from the registers</summary>
    class function ShaderTextureMatrix(const ARegisters: TArray<Single>;
      const ATexture: TMaterialTextureStage): TD3Matrix4; static;
    /// <summary>RB_LoadShaderTextureMatrix: the texture matrix loaded in GL_TEXTURE</summary>
    procedure LoadShaderTextureMatrix(const ARegisters: TArray<Single>; const ATexture: TMaterialTextureStage);
    /// <summary>
    ///   RB_PrepareStageTexturing; AVertices is the ambient cache of the surface. ED3BackendException for a sky stage
    ///   without dynamic texture coordinates (the original reads the cache of a NULL handle), a glass warp without the
    ///   images of the shader passes, a reflection whose bump stage has no image
    /// </summary>
    procedure Prepare(const AStage: TMaterialStage; const ASurface: TD3BackendSurface; const AVertices: PD3DrawVert);
    /// <summary>RB_FinishStageTexturing</summary>
    procedure Finish(const AStage: TMaterialStage; const ASurface: TD3BackendSurface; const AVertices: PD3DrawVert);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.D3Render.MatrixProduct,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ShaderMaterial.Intf;

const
  // program_t of tr_local.h: the programs that the texgens bind by number
  D3_VPROG_ENVIRONMENT = 2;
  D3_VPROG_BUMPY_ENVIRONMENT = 3;
  D3_FPROG_ENVIRONMENT = 12;
  D3_FPROG_BUMPY_ENVIRONMENT = 13;
  D3_FPROG_GLASSWARP = 18;
  // the generic attributes of the tangents
  D3_ATTRIB_TANGENT0 = 9;
  D3_ATTRIB_TANGENT1 = 10;

resourcestring
  SStageDeviceNil = 'The texturing of the stages needs a device';
  SStageGlStateNil = 'The texturing of the stages needs the GL state';
  SStageSettingsNil = 'The texturing of the stages needs the settings of the drawing';
  SStageStateNil = 'The texturing of the stages needs the state of the view';
  SStageCacheNil = 'The texturing of the stages needs the vertex cache';
  SStageImagesNil = 'The texturing of the stages needs the images of every view';
  SStageSkyCoordinates = 'RB_PrepareStageTexturing: the sky stage of %s has no dynamic texture coordinates';
  SStageScratchImages = 'RB_PrepareStageTexturing: the glass warp of %s needs the images of the shader passes';
  SStageBumpImage = 'RB_PrepareStageTexturing: the bump stage %d of %s has no image';
  SStageShaderMaterial = 'RB_PrepareStageTexturing: %s is not a material of the shader passes';

{ TD3StageTexturing }

constructor TD3StageTexturing.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3BackendDrawSettings; const AViewState: TD3BackendViewState; const AVertexCache: ID3VertexCache;
  const AImages: ID3BackendImages; const AShaderImages: ID3BackendShaderPassImages);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SStageDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SStageGlStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SStageSettingsNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SStageStateNil);
  if not Assigned(AVertexCache) then
    raise EArgumentNilException.Create(SStageCacheNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SStageImagesNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FViewState := AViewState;
  FVertexCache := AVertexCache;
  FImages := AImages;
  FShaderImages := AShaderImages;
end;

class function TD3StageTexturing.ShaderTextureMatrix(const ARegisters: TArray<Single>;
  const ATexture: TMaterialTextureStage): TD3Matrix4;
begin
  Result[0] := ARegisters[ATexture.Matrix[0, 0]];
  Result[4] := ARegisters[ATexture.Matrix[0, 1]];
  Result[8] := 0;
  Result[12] := ARegisters[ATexture.Matrix[0, 2]];

  // we attempt to keep scrolls from generating incredibly large texture values, but
  // center rotations and center scales can still generate offsets that need to be > 1
  if (Result[12] < -40) or (Result[12] > 40) then
    Result[12] := Result[12] - Trunc(Result[12]);

  Result[1] := ARegisters[ATexture.Matrix[1, 0]];
  Result[5] := ARegisters[ATexture.Matrix[1, 1]];
  Result[9] := 0;
  Result[13] := ARegisters[ATexture.Matrix[1, 2]];
  if (Result[13] < -40) or (Result[13] > 40) then
    Result[13] := Result[13] - Trunc(Result[13]);

  Result[2] := 0;
  Result[6] := 0;
  Result[10] := 1;
  Result[14] := 0;

  Result[3] := 0;
  Result[7] := 0;
  Result[11] := 0;
  Result[15] := 1;
end;

procedure TD3StageTexturing.LoadShaderTextureMatrix(const ARegisters: TArray<Single>;
  const ATexture: TMaterialTextureStage);
var
  LMatrix: TD3Matrix4;
begin
  LMatrix := ShaderTextureMatrix(ARegisters, ATexture);
  FDevice.MatrixMode(GL_TEXTURE);
  FDevice.LoadMatrixf(@LMatrix[0]);
  FDevice.MatrixMode(GL_MODELVIEW);
end;

class function TD3StageTexturing.BumpStage(const AMaterial: ID3BackendMaterial): Integer;
var
  LShaderMaterial: ID3BackendShaderMaterial;
begin
  if not Supports(AMaterial, ID3BackendShaderMaterial, LShaderMaterial) then
    raise ED3BackendException.CreateFmt(SStageShaderMaterial, [string(AMaterial.Name)]);
  Result := LShaderMaterial.BumpStageIndex;
end;

procedure TD3StageTexturing.SetScreenTexgen(const ASurface: TD3BackendSurface);
var
  LView: TD3BackendView;
  LMatrix: TD3Matrix4;
  LPlane: array[0..3] of Single;
begin
  FDevice.Enable(GL_TEXTURE_GEN_S);
  FDevice.Enable(GL_TEXTURE_GEN_T);
  FDevice.Enable(GL_TEXTURE_GEN_Q);

  LView := FViewState.View;
  LMatrix := TD3MatrixProduct.Multiply(LView.Spaces[ASurface.Space].ModelViewMatrix, LView.ProjectionMatrix);

  LPlane[0] := LMatrix[0];
  LPlane[1] := LMatrix[4];
  LPlane[2] := LMatrix[8];
  LPlane[3] := LMatrix[12];
  FDevice.TexGenfv(GL_S, GL_OBJECT_PLANE, @LPlane[0]);

  LPlane[0] := LMatrix[1];
  LPlane[1] := LMatrix[5];
  LPlane[2] := LMatrix[9];
  LPlane[3] := LMatrix[13];
  FDevice.TexGenfv(GL_T, GL_OBJECT_PLANE, @LPlane[0]);

  LPlane[0] := LMatrix[3];
  LPlane[1] := LMatrix[7];
  LPlane[2] := LMatrix[11];
  LPlane[3] := LMatrix[15];
  FDevice.TexGenfv(GL_Q, GL_OBJECT_PLANE, @LPlane[0]);
end;

procedure TD3StageTexturing.PrepareGlassWarp(const ASurface: TD3BackendSurface);
begin
  if not Assigned(FShaderImages) then
    raise ED3BackendException.CreateFmt(SStageScratchImages, [string(ASurface.Material.Name)]);
  FDevice.BindProgram(GL_FRAGMENT_PROGRAM_ARB, D3_FPROG_GLASSWARP);
  FDevice.Enable(GL_FRAGMENT_PROGRAM_ARB);

  FState.SelectTexture(2);
  FShaderImages.ScratchImage.Bind;

  FState.SelectTexture(1);
  FShaderImages.ScratchImage2.Bind;

  SetScreenTexgen(ASurface);

  FState.SelectTexture(0);
end;

procedure TD3StageTexturing.FinishGlassWarp(const AStage: TMaterialStage; const ASurface: TD3BackendSurface);
begin
  FState.SelectTexture(2);
  FImages.BindNull;

  FState.SelectTexture(1);
  if AStage.Texture.HasMatrix then
    LoadShaderTextureMatrix(ASurface.ShaderRegisters, AStage.Texture);
  FDevice.Disable(GL_TEXTURE_GEN_S);
  FDevice.Disable(GL_TEXTURE_GEN_T);
  FDevice.Disable(GL_TEXTURE_GEN_Q);
  FDevice.Disable(GL_FRAGMENT_PROGRAM_ARB);
  FImages.BindNull;
  FState.SelectTexture(0);
end;

procedure TD3StageTexturing.PrepareReflectCube(const ASurface: TD3BackendSurface; const AVertices: PD3DrawVert);
var
  LBumpStage: Integer;
  LImage: ID3BackendImage;
begin
  // see if there is also a bump map specified
  LBumpStage := BumpStage(ASurface.Material);
  if LBumpStage >= 0 then
  begin
    // per-pixel reflection mapping with bump mapping
    LImage := ASurface.Material.StageImage(LBumpStage);
    if not Assigned(LImage) then
      raise ED3BackendException.CreateFmt(SStageBumpImage, [LBumpStage, string(ASurface.Material.Name)]);
    FState.SelectTexture(1);
    LImage.Bind;
    FState.SelectTexture(0);

    FDevice.NormalPointer(GL_FLOAT, D3_DRAW_VERT_SIZE, @AVertices.Normal[0]);
    FDevice.VertexAttribPointer(D3_ATTRIB_TANGENT1, 3, GL_FLOAT, False, D3_DRAW_VERT_SIZE, @AVertices.Tangents[1, 0]);
    FDevice.VertexAttribPointer(D3_ATTRIB_TANGENT0, 3, GL_FLOAT, False, D3_DRAW_VERT_SIZE, @AVertices.Tangents[0, 0]);

    FDevice.EnableVertexAttribArray(D3_ATTRIB_TANGENT0);
    FDevice.EnableVertexAttribArray(D3_ATTRIB_TANGENT1);
    FDevice.EnableClientState(GL_NORMAL_ARRAY);

    // Program env 5, 6, 7, 8 have been set in RB_SetProgramEnvironmentSpace

    FDevice.BindProgram(GL_FRAGMENT_PROGRAM_ARB, D3_FPROG_BUMPY_ENVIRONMENT);
    FDevice.Enable(GL_FRAGMENT_PROGRAM_ARB);
    FDevice.BindProgram(GL_VERTEX_PROGRAM_ARB, D3_VPROG_BUMPY_ENVIRONMENT);
    FDevice.Enable(GL_VERTEX_PROGRAM_ARB);
  end
  else
  begin
    // per-pixel reflection mapping without a normal map
    FDevice.NormalPointer(GL_FLOAT, D3_DRAW_VERT_SIZE, @AVertices.Normal[0]);
    FDevice.EnableClientState(GL_NORMAL_ARRAY);

    FDevice.BindProgram(GL_FRAGMENT_PROGRAM_ARB, D3_FPROG_ENVIRONMENT);
    FDevice.Enable(GL_FRAGMENT_PROGRAM_ARB);
    FDevice.BindProgram(GL_VERTEX_PROGRAM_ARB, D3_VPROG_ENVIRONMENT);
    FDevice.Enable(GL_VERTEX_PROGRAM_ARB);
  end;
end;

procedure TD3StageTexturing.FinishReflectCube(const ASurface: TD3BackendSurface);
begin
  // see if there is also a bump map specified
  if BumpStage(ASurface.Material) >= 0 then
  begin
    // per-pixel reflection mapping with bump mapping
    FState.SelectTexture(1);
    FImages.BindNull;
    FState.SelectTexture(0);

    FDevice.DisableVertexAttribArray(D3_ATTRIB_TANGENT0);
    FDevice.DisableVertexAttribArray(D3_ATTRIB_TANGENT1);
  end;

  FDevice.DisableClientState(GL_NORMAL_ARRAY);
  FDevice.Disable(GL_FRAGMENT_PROGRAM_ARB);
  FDevice.Disable(GL_VERTEX_PROGRAM_ARB);
  // Fixme: Hack to get around an apparent bug in ATI drivers.  Should remove as soon as it gets fixed.
  FDevice.BindProgram(GL_VERTEX_PROGRAM_ARB, 0);
end;

procedure TD3StageTexturing.Prepare(const AStage: TMaterialStage; const ASurface: TD3BackendSurface;
  const AVertices: PD3DrawVert);
begin
  // set privatePolygonOffset if necessary
  if AStage.PrivatePolygonOffset <> 0 then
  begin
    FDevice.Enable(GL_POLYGON_OFFSET_FILL);
    FDevice.PolygonOffset(FSettings.OffsetFactor, FSettings.OffsetUnits * AStage.PrivatePolygonOffset);
  end;

  // set the texture matrix if needed
  if AStage.Texture.HasMatrix then
    LoadShaderTextureMatrix(ASurface.ShaderRegisters, AStage.Texture);

  // texgens
  case AStage.Texture.Texgen of
    TMaterialTexgen.DiffuseCube:
      FDevice.TexCoordPointer(3, GL_FLOAT, D3_DRAW_VERT_SIZE, @AVertices.Normal[0]);
    TMaterialTexgen.SkyboxCube, TMaterialTexgen.WobbleSkyCube:
      begin
        if ASurface.DynamicTexCoords = D3_NO_VERTEX_CACHE then
          raise ED3BackendException.CreateFmt(SStageSkyCoordinates, [string(ASurface.Material.Name)]);
        FDevice.TexCoordPointer(3, GL_FLOAT, 0, FVertexCache.Position(ASurface.DynamicTexCoords));
      end;
    TMaterialTexgen.Screen, TMaterialTexgen.Screen2:
      SetScreenTexgen(ASurface);
    TMaterialTexgen.GlassWarp:
      PrepareGlassWarp(ASurface);
    TMaterialTexgen.ReflectCube:
      PrepareReflectCube(ASurface, AVertices);
  end;
end;

procedure TD3StageTexturing.Finish(const AStage: TMaterialStage; const ASurface: TD3BackendSurface;
  const AVertices: PD3DrawVert);
begin
  // unset privatePolygonOffset if necessary
  if (AStage.PrivatePolygonOffset <> 0) and not ASurface.Material.TestMaterialFlag(MF_POLYGONOFFSET) then
    FDevice.Disable(GL_POLYGON_OFFSET_FILL);

  case AStage.Texture.Texgen of
    TMaterialTexgen.DiffuseCube, TMaterialTexgen.SkyboxCube, TMaterialTexgen.WobbleSkyCube:
      FDevice.TexCoordPointer(2, GL_FLOAT, D3_DRAW_VERT_SIZE, @AVertices.St[0]);
    TMaterialTexgen.Screen, TMaterialTexgen.Screen2:
      begin
        FDevice.Disable(GL_TEXTURE_GEN_S);
        FDevice.Disable(GL_TEXTURE_GEN_T);
        FDevice.Disable(GL_TEXTURE_GEN_Q);
      end;
    TMaterialTexgen.GlassWarp:
      FinishGlassWarp(AStage, ASurface);
    TMaterialTexgen.ReflectCube:
      FinishReflectCube(ASurface);
  end;

  if AStage.Texture.HasMatrix then
  begin
    FDevice.MatrixMode(GL_TEXTURE);
    FDevice.LoadIdentity;
    FDevice.MatrixMode(GL_MODELVIEW);
  end;
end;

end.
