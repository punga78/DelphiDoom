{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the texturing of a stage                       }
{                                                                              }
{  Port of RB_GetShaderTextureMatrix, RB_LoadShaderTextureMatrix              }
{  (tr_render.cpp), RB_PrepareStageTexturing and RB_FinishStageTexturing      }
{  (draw_common.cpp) of the Doom 3 GPL Source Code, without the texgens that   }
{  need the programs or the dynamic texture coordinates. Copyright (C)         }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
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
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState;

type
  /// <summary>
  ///   The texture matrix, the private polygon offset and the texgens of a stage before and after it is drawn. The
  ///   texgens TG_EXPLICIT, TG_DIFFUSE_CUBE, TG_SCREEN and TG_SCREEN2 are ported; TG_SKYBOX_CUBE and
  ///   TG_WOBBLESKY_CUBE (the dynamic texture coordinates of the frontend), TG_GLASSWARP and TG_REFLECT_CUBE (the
  ///   ARB programs) raise ED3BackendException: they are slice 6
  /// </summary>
  TD3StageTexturing = class sealed
  strict private
    FDevice: ID3GlDevice;
    FSettings: ID3BackendDrawSettings;
    FViewState: TD3BackendViewState;
    procedure SetScreenTexgen(const ASurface: TD3BackendSurface);
    class procedure CheckTexgen(const ATexgen: TMaterialTexgen); static;
  public
    /// <summary>EArgumentNilException if a dependency is nil; the view state is not owned</summary>
    constructor Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendDrawSettings;
      const AViewState: TD3BackendViewState);
    /// <summary>RB_GetShaderTextureMatrix: the texture matrix of the stage from the registers</summary>
    class function ShaderTextureMatrix(const ARegisters: TArray<Single>;
      const ATexture: TMaterialTextureStage): TD3Matrix4; static;
    /// <summary>RB_LoadShaderTextureMatrix: the texture matrix loaded in GL_TEXTURE</summary>
    procedure LoadShaderTextureMatrix(const ARegisters: TArray<Single>; const ATexture: TMaterialTextureStage);
    /// <summary>RB_PrepareStageTexturing; AVertices is the ambient cache of the surface</summary>
    procedure Prepare(const AStage: TMaterialStage; const ASurface: TD3BackendSurface; const AVertices: PD3DrawVert);
    /// <summary>RB_FinishStageTexturing</summary>
    procedure Finish(const AStage: TMaterialStage; const ASurface: TD3BackendSurface; const AVertices: PD3DrawVert);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.D3Render.MatrixProduct,
  DelphiDoom.D3Backend.Types;

resourcestring
  SStageDeviceNil = 'The texturing of the stages needs a device';
  SStageSettingsNil = 'The texturing of the stages needs the settings of the drawing';
  SStageStateNil = 'The texturing of the stages needs the state of the view';
  SStageTexgen = 'RB_PrepareStageTexturing: the texgen %d is not ported yet (slice 6)';

{ TD3StageTexturing }

constructor TD3StageTexturing.Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendDrawSettings;
  const AViewState: TD3BackendViewState);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SStageDeviceNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SStageSettingsNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SStageStateNil);
  FDevice := ADevice;
  FSettings := ASettings;
  FViewState := AViewState;
end;

class procedure TD3StageTexturing.CheckTexgen(const ATexgen: TMaterialTexgen);
begin
  case ATexgen of
    TMaterialTexgen.Explicit, TMaterialTexgen.DiffuseCube, TMaterialTexgen.Screen, TMaterialTexgen.Screen2:
      ;
  else
    raise ED3BackendException.CreateFmt(SStageTexgen, [Ord(ATexgen)]);
  end;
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

procedure TD3StageTexturing.Prepare(const AStage: TMaterialStage; const ASurface: TD3BackendSurface;
  const AVertices: PD3DrawVert);
begin
  CheckTexgen(AStage.Texture.Texgen);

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
    TMaterialTexgen.Screen, TMaterialTexgen.Screen2:
      SetScreenTexgen(ASurface);
  end;
end;

procedure TD3StageTexturing.Finish(const AStage: TMaterialStage; const ASurface: TD3BackendSurface;
  const AVertices: PD3DrawVert);
begin
  CheckTexgen(AStage.Texture.Texgen);

  // unset privatePolygonOffset if necessary
  if (AStage.PrivatePolygonOffset <> 0) and not ASurface.Material.TestMaterialFlag(MF_POLYGONOFFSET) then
    FDevice.Disable(GL_POLYGON_OFFSET_FILL);

  case AStage.Texture.Texgen of
    TMaterialTexgen.DiffuseCube:
      FDevice.TexCoordPointer(2, GL_FLOAT, D3_DRAW_VERT_SIZE, @AVertices.St[0]);
    TMaterialTexgen.Screen, TMaterialTexgen.Screen2:
      begin
        FDevice.Disable(GL_TEXTURE_GEN_S);
        FDevice.Disable(GL_TEXTURE_GEN_T);
        FDevice.Disable(GL_TEXTURE_GEN_Q);
      end;
  end;

  if AStage.Texture.HasMatrix then
  begin
    FDevice.MatrixMode(GL_TEXTURE);
    FDevice.LoadIdentity;
    FDevice.MatrixMode(GL_MODELVIEW);
  end;
end;

end.
