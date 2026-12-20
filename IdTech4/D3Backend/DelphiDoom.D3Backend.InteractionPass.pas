{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the interactions of the ARB2 path              }
{                                                                              }
{  Port of RB_ARB2_CreateDrawInteractions, RB_ARB2_DrawInteraction and         }
{  GL_SelectTextureNoClient (draw_arb2.cpp) of the Doom 3 GPL Source Code.     }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit }
{  is derived from the Doom 3 GPL source code and is therefore available under }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.InteractionPass;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.InteractionSettings.Intf,
  DelphiDoom.D3Backend.InteractionImages.Intf,
  DelphiDoom.D3Backend.InteractionDrawer.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.ElementsDrawer,
  DelphiDoom.D3Backend.Interaction.Types,
  DelphiDoom.D3Backend.SingleInteractions;

type
  /// <summary>
  ///   The interactions of a list of a light (slice 5, 2026-12-20): with the interaction programs (VPROG_INTERACTION
  ///   and FPROG_INTERACTION, or the test ones), the attributes 8..11 and the colour of the vertexes, the
  ///   normalization cube map (or the ambient normal map of an ambient light) on unit 0 and the specular table on
  ///   unit 6, every surface of the list with its vertex pointers and RB_CreateSingleDrawInteractions; every primitive
  ///   interaction loads the 14 program parameters of the vertex program and the two colours of the fragment program,
  ///   binds bump, falloff, light, diffuse and specular on the units 1..5 and draws. The programs are bound by their
  ///   numbers (program_t), as the original: their loading is TD3ArbPrograms
  /// </summary>
  TD3InteractionPass = class sealed(TInterfacedObject, ID3BackendInteractionDrawer)
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3InteractionSettings;
    FImages: ID3BackendImages;
    FInteractionImages: ID3BackendInteractionImages;
    FVertexCache: ID3VertexCache;
    FViewState: TD3BackendViewState;
    FElements: TD3ElementsDrawer;
    FSingle: TD3SingleInteractions;
    procedure LoadParameter(const AIndex: Cardinal; const AValue: TD3Vector4);
    procedure LoadFragmentParameter(const AIndex: Cardinal; const AValue: TD3Vector4);
    procedure BindUnit(const AUnit: Integer; const AImage: ID3BackendImage);
    procedure DrawInteraction(const AInteraction: TD3DrawInteraction);
    procedure DrawSurfaces(const ALight: TD3BackendLight; const ASurfaces: TArray<TD3BackendSurface>);
  public
    /// <summary>
    ///   EArgumentNilException if a dependency is nil; the view state, the elements drawer and the decomposition of
    ///   the interactions are not owned
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3InteractionSettings;
      const AImages: ID3BackendImages; const AInteractionImages: ID3BackendInteractionImages;
      const AVertexCache: ID3VertexCache; const AViewState: TD3BackendViewState; const AElements: TD3ElementsDrawer;
      const ASingle: TD3SingleInteractions);
    /// <summary>
    ///   RB_ARB2_CreateDrawInteractions of the list AList of AView.Lights[ALightIndex]: nothing for an empty list.
    ///   ED3BackendException for a surface without vertex cache (the FatalError of idVertexCache::Position) and for an
    ///   interaction to draw without one of its images (the original dereferences NULL)
    /// </summary>
    procedure CreateDrawInteractions(const AView: TD3BackendView; const ALightIndex: Integer;
      const AList: TD3DrawPassList);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Programs.Types,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.LightMaterial.Intf;

const
  // the attributes of the interaction programs: st, the two tangents, the normal
  D3_ATTRIBUTE_ST = 8;
  D3_ATTRIBUTE_TANGENT0 = 9;
  D3_ATTRIBUTE_TANGENT1 = 10;
  D3_ATTRIBUTE_NORMAL = 11;
  // the texture units of the interaction programs
  D3_UNIT_NORMALIZATION = 0;
  D3_UNIT_BUMP = 1;
  D3_UNIT_FALLOFF = 2;
  D3_UNIT_LIGHT = 3;
  D3_UNIT_DIFFUSE = 4;
  D3_UNIT_SPECULAR = 5;
  D3_UNIT_SPECULAR_TABLE = 6;
  // the static zero, one and negOne of RB_ARB2_DrawInteraction
  D3_VECTOR_ZERO: TD3Vector4 = (0, 0, 0, 0);
  D3_VECTOR_ONE: TD3Vector4 = (1, 1, 1, 1);
  D3_VECTOR_NEGATIVE_ONE: TD3Vector4 = (-1, -1, -1, -1);

resourcestring
  SInteractionDeviceNil = 'The interactions need a device';
  SInteractionStateNil = 'The interactions need the GL state';
  SInteractionSettingsNil = 'The interactions need their settings';
  SInteractionImagesNil = 'The interactions need the images of the view';
  SInteractionImagesOfTheInteractionsNil = 'The interactions need the images of the interactions';
  SInteractionCacheNil = 'The interactions need the vertex cache';
  SInteractionViewStateNil = 'The interactions need the state of the view';
  SInteractionElementsNil = 'The interactions need the elements drawer';
  SInteractionSingleNil = 'The interactions need the decomposition of a surface';
  SInteractionLightIndex = 'RB_ARB2_CreateDrawInteractions: the light %d is not a light of the view (%d lights)';
  SInteractionLightMaterial = 'RB_ARB2_CreateDrawInteractions: the shader %s of the light is not a light material';
  // the FatalError of idVertexCache::Position for a NULL ambientCache
  SInteractionNoCache = 'idVertexCache::Position: bad vertCache_t';
  SInteractionNoImage = 'RB_ARB2_DrawInteraction: no image on the unit %d';

{ TD3InteractionPass }

constructor TD3InteractionPass.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3InteractionSettings; const AImages: ID3BackendImages;
  const AInteractionImages: ID3BackendInteractionImages; const AVertexCache: ID3VertexCache;
  const AViewState: TD3BackendViewState; const AElements: TD3ElementsDrawer; const ASingle: TD3SingleInteractions);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SInteractionDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SInteractionStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SInteractionSettingsNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SInteractionImagesNil);
  if not Assigned(AInteractionImages) then
    raise EArgumentNilException.Create(SInteractionImagesOfTheInteractionsNil);
  if not Assigned(AVertexCache) then
    raise EArgumentNilException.Create(SInteractionCacheNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SInteractionViewStateNil);
  if not Assigned(AElements) then
    raise EArgumentNilException.Create(SInteractionElementsNil);
  if not Assigned(ASingle) then
    raise EArgumentNilException.Create(SInteractionSingleNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FImages := AImages;
  FInteractionImages := AInteractionImages;
  FVertexCache := AVertexCache;
  FViewState := AViewState;
  FElements := AElements;
  FSingle := ASingle;
end;

procedure TD3InteractionPass.LoadParameter(const AIndex: Cardinal; const AValue: TD3Vector4);
begin
  FDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, AIndex, @AValue[0]);
end;

procedure TD3InteractionPass.LoadFragmentParameter(const AIndex: Cardinal; const AValue: TD3Vector4);
begin
  FDevice.ProgramEnvParameter4fv(GL_FRAGMENT_PROGRAM_ARB, AIndex, @AValue[0]);
end;

procedure TD3InteractionPass.BindUnit(const AUnit: Integer; const AImage: ID3BackendImage);
begin
  FState.SelectTextureNoClient(AUnit);
  if not Assigned(AImage) then
    raise ED3BackendException.CreateFmt(SInteractionNoImage, [AUnit]);
  AImage.Bind;
end;

procedure TD3InteractionPass.DrawInteraction(const AInteraction: TD3DrawInteraction);
begin
  // load all the vertex program parameters
  LoadParameter(D3_PP_LIGHT_ORIGIN, AInteraction.LocalLightOrigin);
  LoadParameter(D3_PP_VIEW_ORIGIN, AInteraction.LocalViewOrigin);
  LoadParameter(D3_PP_LIGHT_PROJECT_S, AInteraction.LightProjection[0]);
  LoadParameter(D3_PP_LIGHT_PROJECT_T, AInteraction.LightProjection[1]);
  LoadParameter(D3_PP_LIGHT_PROJECT_Q, AInteraction.LightProjection[2]);
  LoadParameter(D3_PP_LIGHT_FALLOFF_S, AInteraction.LightProjection[3]);
  LoadParameter(D3_PP_BUMP_MATRIX_S, AInteraction.BumpMatrix[0]);
  LoadParameter(D3_PP_BUMP_MATRIX_T, AInteraction.BumpMatrix[1]);
  LoadParameter(D3_PP_DIFFUSE_MATRIX_S, AInteraction.DiffuseMatrix[0]);
  LoadParameter(D3_PP_DIFFUSE_MATRIX_T, AInteraction.DiffuseMatrix[1]);
  LoadParameter(D3_PP_SPECULAR_MATRIX_S, AInteraction.SpecularMatrix[0]);
  LoadParameter(D3_PP_SPECULAR_MATRIX_T, AInteraction.SpecularMatrix[1]);

  // testing fragment based normal mapping
  if FSettings.TestArbProgram then
  begin
    LoadFragmentParameter(2, AInteraction.LocalLightOrigin);
    LoadFragmentParameter(3, AInteraction.LocalViewOrigin);
  end;

  case AInteraction.VertexColor of
    TMaterialVertexColor.Ignore:
      begin
        LoadParameter(D3_PP_COLOR_MODULATE, D3_VECTOR_ZERO);
        LoadParameter(D3_PP_COLOR_ADD, D3_VECTOR_ONE);
      end;
    TMaterialVertexColor.Modulate:
      begin
        LoadParameter(D3_PP_COLOR_MODULATE, D3_VECTOR_ONE);
        LoadParameter(D3_PP_COLOR_ADD, D3_VECTOR_ZERO);
      end;
    TMaterialVertexColor.InverseModulate:
      begin
        LoadParameter(D3_PP_COLOR_MODULATE, D3_VECTOR_NEGATIVE_ONE);
        LoadParameter(D3_PP_COLOR_ADD, D3_VECTOR_ONE);
      end;
  end;

  // set the constant colors
  LoadFragmentParameter(0, AInteraction.DiffuseColor);
  LoadFragmentParameter(1, AInteraction.SpecularColor);

  // texture 1 will be the per-surface bump map
  BindUnit(D3_UNIT_BUMP, AInteraction.BumpImage);
  // texture 2 will be the light falloff texture
  BindUnit(D3_UNIT_FALLOFF, AInteraction.LightFalloffImage);
  // texture 3 will be the light projection texture
  BindUnit(D3_UNIT_LIGHT, AInteraction.LightImage);
  // texture 4 is the per-surface diffuse map
  BindUnit(D3_UNIT_DIFFUSE, AInteraction.DiffuseImage);
  // texture 5 is the per-surface specular map
  BindUnit(D3_UNIT_SPECULAR, AInteraction.SpecularImage);

  // draw it
  FElements.Draw(AInteraction.Geometry);
end;

procedure TD3InteractionPass.DrawSurfaces(const ALight: TD3BackendLight;
  const ASurfaces: TArray<TD3BackendSurface>);
var
  LLightMaterial: ID3BackendLightMaterial;
  LIndex, LUnit: Integer;
  LVertex: PD3DrawVert;
begin
  if not Supports(ALight.Material, ID3BackendLightMaterial, LLightMaterial) then
    raise ED3BackendException.CreateFmt(SInteractionLightMaterial, [string(ALight.Material.Name)]);

  // perform setup here that will be constant for all interactions
  FState.State(GLS_SRCBLEND_ONE or GLS_DSTBLEND_ONE or GLS_DEPTHMASK or FViewState.DepthFunc);

  // bind the vertex program
  if FSettings.TestArbProgram then
  begin
    FDevice.BindProgram(GL_VERTEX_PROGRAM_ARB, D3_VPROG_TEST);
    FDevice.BindProgram(GL_FRAGMENT_PROGRAM_ARB, D3_FPROG_TEST);
  end
  else
  begin
    FDevice.BindProgram(GL_VERTEX_PROGRAM_ARB, D3_VPROG_INTERACTION);
    FDevice.BindProgram(GL_FRAGMENT_PROGRAM_ARB, D3_FPROG_INTERACTION);
  end;

  FDevice.Enable(GL_VERTEX_PROGRAM_ARB);
  FDevice.Enable(GL_FRAGMENT_PROGRAM_ARB);

  // enable the vertex arrays
  FDevice.EnableVertexAttribArray(D3_ATTRIBUTE_ST);
  FDevice.EnableVertexAttribArray(D3_ATTRIBUTE_TANGENT0);
  FDevice.EnableVertexAttribArray(D3_ATTRIBUTE_TANGENT1);
  FDevice.EnableVertexAttribArray(D3_ATTRIBUTE_NORMAL);
  FDevice.EnableClientState(GL_COLOR_ARRAY);

  // texture 0 is the normalization cube map for the vector towards the light
  if LLightMaterial.IsAmbientLight then
    BindUnit(D3_UNIT_NORMALIZATION, FInteractionImages.AmbientNormalMap)
  else
    BindUnit(D3_UNIT_NORMALIZATION, FInteractionImages.NormalCubeMap);

  // texture 6 is the specular lookup table
  if FSettings.TestArbProgram then
    // variable specularity in alpha channel
    BindUnit(D3_UNIT_SPECULAR_TABLE, FInteractionImages.Specular2DTable)
  else
    BindUnit(D3_UNIT_SPECULAR_TABLE, FInteractionImages.SpecularTable);

  for LIndex := 0 to High(ASurfaces) do
  begin
    // perform setup here that will not change over multiple interaction passes

    // set the vertex pointers
    if ASurfaces[LIndex].Geometry.AmbientCache = D3_NO_VERTEX_CACHE then
      raise ED3BackendException.Create(SInteractionNoCache);
    LVertex := FVertexCache.Position(ASurfaces[LIndex].Geometry.AmbientCache);
    FDevice.ColorPointer(4, GL_UNSIGNED_BYTE, D3_DRAW_VERT_SIZE, @LVertex.Color[0]);
    FDevice.VertexAttribPointer(D3_ATTRIBUTE_NORMAL, 3, GL_FLOAT, False, D3_DRAW_VERT_SIZE, @LVertex.Normal[0]);
    FDevice.VertexAttribPointer(D3_ATTRIBUTE_TANGENT1, 3, GL_FLOAT, False, D3_DRAW_VERT_SIZE,
      @LVertex.Tangents[1, 0]);
    FDevice.VertexAttribPointer(D3_ATTRIBUTE_TANGENT0, 3, GL_FLOAT, False, D3_DRAW_VERT_SIZE,
      @LVertex.Tangents[0, 0]);
    FDevice.VertexAttribPointer(D3_ATTRIBUTE_ST, 2, GL_FLOAT, False, D3_DRAW_VERT_SIZE, @LVertex.St[0]);
    FDevice.VertexPointer(3, GL_FLOAT, D3_DRAW_VERT_SIZE, @LVertex.Xyz[0]);

    // this may cause DrawInteraction to be exacuted multiple
    // times with different colors and images if the surface or light have multiple layers
    FSingle.CreateInteractions(ALight, ASurfaces[LIndex], DrawInteraction);
  end;

  FDevice.DisableVertexAttribArray(D3_ATTRIBUTE_ST);
  FDevice.DisableVertexAttribArray(D3_ATTRIBUTE_TANGENT0);
  FDevice.DisableVertexAttribArray(D3_ATTRIBUTE_TANGENT1);
  FDevice.DisableVertexAttribArray(D3_ATTRIBUTE_NORMAL);
  FDevice.DisableClientState(GL_COLOR_ARRAY);

  // disable features
  for LUnit := D3_UNIT_SPECULAR_TABLE downto D3_UNIT_BUMP do
  begin
    FState.SelectTextureNoClient(LUnit);
    FImages.BindNull;
  end;

  FState.ForgetTextureUnit;
  FState.SelectTexture(0);

  FDevice.Disable(GL_VERTEX_PROGRAM_ARB);
  FDevice.Disable(GL_FRAGMENT_PROGRAM_ARB);
end;

procedure TD3InteractionPass.CreateDrawInteractions(const AView: TD3BackendView; const ALightIndex: Integer;
  const AList: TD3DrawPassList);
begin
  if (ALightIndex < 0) or (ALightIndex > High(AView.Lights)) then
    raise ED3BackendException.CreateFmt(SInteractionLightIndex, [ALightIndex, Length(AView.Lights)]);
  // a NULL chain returns before any call
  case AList of
    TD3DrawPassList.LocalInteractions:
      if Length(AView.Lights[ALightIndex].LocalInteractions) > 0 then
        DrawSurfaces(AView.Lights[ALightIndex], AView.Lights[ALightIndex].LocalInteractions);
    TD3DrawPassList.GlobalInteractions:
      if Length(AView.Lights[ALightIndex].GlobalInteractions) > 0 then
        DrawSurfaces(AView.Lights[ALightIndex], AView.Lights[ALightIndex].GlobalInteractions);
    TD3DrawPassList.TranslucentInteractions:
      if Length(AView.Lights[ALightIndex].TranslucentInteractions) > 0 then
        DrawSurfaces(AView.Lights[ALightIndex], AView.Lights[ALightIndex].TranslucentInteractions);
  end;
end;

end.
