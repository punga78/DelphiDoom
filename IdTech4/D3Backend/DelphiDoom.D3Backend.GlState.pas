{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the GL state machine                           }
{                                                                              }
{  Port of RB_SetDefaultGLState, GL_SelectTexture, GL_Cull, GL_TexEnv,         }
{  GL_ClearStateDelta, GL_State and RB_SetGL2D (tr_backend.cpp), of the GL     }
{  part of idImage::Bind (Image_load.cpp) and idImageManager::BindNull         }
{  (Image_init.cpp) and of glstate_t (tr_local.h) of the Doom 3 GPL Source     }
{  Code. Copyright (C)                                                         }
{  1999-2011 id Software LLC, a ZeniMax Media company.                         }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlState;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.GlState.Intf;

type
  /// <summary>
  ///   The state vector of the backend (glstate_t) and the calls that change it. The vector starts zero, as the global
  ///   backEnd of the original: front sided culling, unit 0, no state bits, not forced, no texture kind and the
  ///   texture 0 bound on every unit. The texture kinds and the bound textures of tmu_t are here from slice 2 (the
  ///   GL part of idImage::Bind and BindNull)
  /// </summary>
  TD3GlState = class(TInterfacedObject, ID3GlState)
  strict private
    type
      /// <summary>
      ///   The members of tmu_t that idImage::Bind keeps: the bound texture of each kind (GLuint, as the comparison
      ///   with texnum in the original) and the kind enabled
      /// </summary>
      TUnitTextures = record
        Current2DMap: Cardinal;
        Current3DMap: Cardinal;
        CurrentCubeMap: Cardinal;
        TextureType: TD3TextureType;
      end;
  strict private
    FDevice: ID3GlDevice;
    FSettings: ID3BackendSettings;
    FLog: ILog;
    FConfig: TD3GlConfig;
    FTextureEnvironments: array[0..MAX_MULTITEXTURE_UNITS - 1] of Integer;
    FUnitTextures: array[0..MAX_MULTITEXTURE_UNITS - 1] of TUnitTextures;
    FCullInvalid: Boolean;
    FCurrentTextureUnit: Integer;
    FFaceCulling: TMaterialCullType;
    FStateBits: Integer;
    FForceState: Boolean;
    FMirrorView: Boolean;
    procedure SetBlendFunction(const AStateBits: Integer);
    procedure SetAlphaTest(const AStateBits: Integer);
    procedure CheckUnitTextures;
    class function TextureTarget(const AType: TD3TextureType): Cardinal; static;
  public
    /// <summary>
    ///   The state calls go to the device; the cvars are read from the settings at every call; the warnings go to the
    ///   log. EArgumentNilException if a dependency is nil, EArgumentOutOfRangeException if AConfig.MaxTextureUnits is
    ///   not in 1..MAX_MULTITEXTURE_UNITS (the original clamps it when it makes the context)
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendSettings; const ALog: ILog;
      const AConfig: TD3GlConfig);
    /// <summary>
    ///   RB_SetDefaultGLState. The vector is cleared after the first calls (glClearDepth, glColor4f, the client
    ///   arrays), as in the original: the culling is then front sided although glCullFace(GL_FRONT_AND_BACK) is set
    /// </summary>
    procedure SetDefaultState;
    /// <summary>
    ///   GL_SelectTexture: nothing if the unit is the current one; a warning and nothing if AUnit &lt; 0 or AUnit is
    ///   at least both MaxTextureUnits and MaxTextureImageUnits
    /// </summary>
    procedure SelectTexture(const AUnit: Integer);
    /// <summary>GL_Cull: nothing if the type is the current one</summary>
    procedure Cull(const ACullType: TMaterialCullType);
    /// <summary>
    ///   GL_TexEnv: GL_COMBINE_EXT, GL_MODULATE, GL_REPLACE, GL_DECAL or GL_ADD. Another value is stored as the
    ///   environment of the unit and then raises ED3BackendException, as the common->Error of the original; on a unit
    ///   without state (MAX_MULTITEXTURE_UNITS or more, which the original writes past its array) ED3BackendException
    /// </summary>
    procedure TexEnv(const AEnvironment: Integer);
    /// <summary>GL_ClearStateDelta</summary>
    procedure ClearStateDelta;
    /// <summary>
    ///   GL_State. With r_useStateCaching and no forced state only the items whose bits changed are set. Invalid blend
    ///   bits raise ED3BackendException after the depth function: StateBits keeps the old value. An alpha test with
    ///   more than one GLS_ATEST_* bit makes no call (the assert of the original, not in its release build)
    /// </summary>
    procedure State(const AStateBits: Integer);
    /// <summary>
    ///   RB_SetGL2D: viewport and scissor of the window, 640x480 orthographic projection, blending, no depth test
    /// </summary>
    procedure SetGl2D;
    /// <summary>The view being drawn is a mirror</summary>
    procedure SetMirrorView(const AValue: Boolean);
    /// <summary>glState.currenttmu</summary>
    function CurrentTextureUnit: Integer;
    /// <summary>glState.faceCulling</summary>
    function FaceCulling: TMaterialCullType;
    /// <summary>glState.glStateBits</summary>
    function StateBits: Integer;
    /// <summary>glState.forceGlState</summary>
    function ForceState: Boolean;
    /// <summary>glState.tmu[AUnit].texEnv; EArgumentOutOfRangeException out of 0..MAX_MULTITEXTURE_UNITS - 1</summary>
    function TextureEnvironment(const AUnit: Integer): Integer;
    /// <summary>
    ///   glState.faceCulling = -1: not a cull type, so the next Cull runs (and does not enable the culling)
    /// </summary>
    procedure InvalidateCull;
    /// <summary>
    ///   The GL part of idImage::Bind. ED3BackendException on a unit without state (MAX_MULTITEXTURE_UNITS or more:
    ///   the original writes past tmu[8])
    /// </summary>
    procedure BindImage(const AType: TD3TextureType; const ATexture: Cardinal);
    /// <summary>idImageManager::BindNull; ED3BackendException on a unit without state</summary>
    procedure BindNullImage;
    /// <summary>glBindTexture(GL_TEXTURE_2D, 0), and tmu[0].current2DMap = -1</summary>
    procedure UnbindTexture2D;
    /// <summary>
    ///   glState.tmu[AUnit].textureType; EArgumentOutOfRangeException out of 0..MAX_MULTITEXTURE_UNITS - 1
    /// </summary>
    function TextureType(const AUnit: Integer): TD3TextureType;
    /// <summary>The bound textures of every unit forgotten (-1), the end of idImage::PurgeImage</summary>
    procedure ForgetTextureBindings;
    /// <summary>GL_SelectTextureNoClient: glActiveTextureARB of AUnit, always</summary>
    procedure SelectTextureNoClient(const AUnit: Integer);
    /// <summary>currenttmu = -1</summary>
    procedure ForgetTextureUnit;
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL;

resourcestring
  SGlStateDeviceNil = 'The GL state needs a device';
  SGlStateSettingsNil = 'The GL state needs the settings of the backend';
  SGlStateLogNil = 'The GL state needs a log';
  SGlStateTextureUnits = 'The texture units must be 1..%d, not %d';
  SGlStateUnitRange = 'The texture unit must be 0..%d, not %d';
  // the texts of common->Warning and common->Error in tr_backend.cpp
  SGlStateSelectTexture = 'GL_SelectTexture: unit = %d';
  SGlStateInvalidEnvironment = 'GL_TexEnv: invalid env ''%d'' passed';
  SGlStateEnvironmentUnit = 'GL_TexEnv: unit %d has no texture environment';
  SGlStateTextureUnit = 'idImage::Bind: unit %d has no texture state';
  SGlStateInvalidSource = 'GL_State: invalid src blend state bits';
  SGlStateInvalidDestination = 'GL_State: invalid dst blend state bits';

{ TD3GlState }

constructor TD3GlState.Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendSettings; const ALog: ILog;
  const AConfig: TD3GlConfig);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SGlStateDeviceNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SGlStateSettingsNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SGlStateLogNil);
  if (AConfig.MaxTextureUnits < 1) or (AConfig.MaxTextureUnits > MAX_MULTITEXTURE_UNITS) then
    raise EArgumentOutOfRangeException.CreateFmt(SGlStateTextureUnits, [MAX_MULTITEXTURE_UNITS,
      AConfig.MaxTextureUnits]);
  FDevice := ADevice;
  FSettings := ASettings;
  FLog := ALog;
  FConfig := AConfig;
end;

procedure TD3GlState.SetDefaultState;
var
  LUnit: Integer;
begin
  FDevice.ClearDepth(1.0);
  FDevice.Color4f(1, 1, 1, 1);

  // the vertex array is always enabled
  FDevice.EnableClientState(GL_VERTEX_ARRAY);
  FDevice.EnableClientState(GL_TEXTURE_COORD_ARRAY);
  FDevice.DisableClientState(GL_COLOR_ARRAY);

  // the memset of backEnd.glState: everything zero, then forced
  FillChar(FTextureEnvironments, SizeOf(FTextureEnvironments), 0);
  FillChar(FUnitTextures, SizeOf(FUnitTextures), 0);
  FCullInvalid := False;
  FCurrentTextureUnit := 0;
  FFaceCulling := TMaterialCullType.FrontSided;
  FStateBits := 0;
  FForceState := True;

  FDevice.ColorMask(True, True, True, True);

  FDevice.Enable(GL_DEPTH_TEST);
  FDevice.Enable(GL_BLEND);
  FDevice.Enable(GL_SCISSOR_TEST);
  FDevice.Enable(GL_CULL_FACE);
  FDevice.Disable(GL_LIGHTING);
  FDevice.Disable(GL_LINE_STIPPLE);
  FDevice.Disable(GL_STENCIL_TEST);

  FDevice.PolygonMode(GL_FRONT_AND_BACK, GL_FILL);
  FDevice.DepthMask(True);
  FDevice.DepthFunc(GL_ALWAYS);

  FDevice.CullFace(GL_FRONT_AND_BACK);
  FDevice.ShadeModel(GL_SMOOTH);

  if FSettings.UseScissor then
    FDevice.Scissor(0, 0, FConfig.VidWidth, FConfig.VidHeight);

  for LUnit := FConfig.MaxTextureUnits - 1 downto 0 do
  begin
    SelectTexture(LUnit);

    // object linear texgen is our default
    FDevice.TexGenf(GL_S, GL_TEXTURE_GEN_MODE, GL_OBJECT_LINEAR);
    FDevice.TexGenf(GL_T, GL_TEXTURE_GEN_MODE, GL_OBJECT_LINEAR);
    FDevice.TexGenf(GL_R, GL_TEXTURE_GEN_MODE, GL_OBJECT_LINEAR);
    FDevice.TexGenf(GL_Q, GL_TEXTURE_GEN_MODE, GL_OBJECT_LINEAR);

    TexEnv(GL_MODULATE);
    FDevice.Disable(GL_TEXTURE_2D);
    if FConfig.Texture3DAvailable then
      FDevice.Disable(GL_TEXTURE_3D);
    if FConfig.CubeMapAvailable then
      FDevice.Disable(GL_TEXTURE_CUBE_MAP_EXT);
  end;
end;

procedure TD3GlState.SelectTexture(const AUnit: Integer);
begin
  if FCurrentTextureUnit = AUnit then
    Exit;

  // the original: unit < 0 || unit >= maxTextureUnits && unit >= maxTextureImageUnits
  if (AUnit < 0) or ((AUnit >= FConfig.MaxTextureUnits) and (AUnit >= FConfig.MaxTextureImageUnits)) then
  begin
    FLog.Warning(Format(SGlStateSelectTexture, [AUnit]));
    Exit;
  end;

  FDevice.ActiveTexture(GL_TEXTURE0_ARB + Cardinal(AUnit));
  FDevice.ClientActiveTexture(GL_TEXTURE0_ARB + Cardinal(AUnit));
  FCurrentTextureUnit := AUnit;
end;

procedure TD3GlState.Cull(const ACullType: TMaterialCullType);
begin
  if not FCullInvalid and (FFaceCulling = ACullType) then
    Exit;

  if ACullType = TMaterialCullType.TwoSided then
    FDevice.Disable(GL_CULL_FACE)
  else
  begin
    // -1 is not CT_TWO_SIDED: the culling is not enabled again
    if not FCullInvalid and (FFaceCulling = TMaterialCullType.TwoSided) then
      FDevice.Enable(GL_CULL_FACE);

    if ACullType = TMaterialCullType.BackSided then
    begin
      if FMirrorView then
        FDevice.CullFace(GL_FRONT)
      else
        FDevice.CullFace(GL_BACK);
    end
    else if FMirrorView then
      FDevice.CullFace(GL_BACK)
    else
      FDevice.CullFace(GL_FRONT);
  end;

  FFaceCulling := ACullType;
  FCullInvalid := False;
end;

procedure TD3GlState.TexEnv(const AEnvironment: Integer);
begin
  if (FCurrentTextureUnit < 0) or (FCurrentTextureUnit >= MAX_MULTITEXTURE_UNITS) then
    raise ED3BackendException.CreateFmt(SGlStateEnvironmentUnit, [FCurrentTextureUnit]);
  if AEnvironment = FTextureEnvironments[FCurrentTextureUnit] then
    Exit;

  FTextureEnvironments[FCurrentTextureUnit] := AEnvironment;

  case AEnvironment of
    GL_COMBINE_EXT, GL_MODULATE, GL_REPLACE, GL_DECAL, GL_ADD:
      FDevice.TexEnvi(GL_TEXTURE_ENV, GL_TEXTURE_ENV_MODE, AEnvironment);
  else
    raise ED3BackendException.CreateFmt(SGlStateInvalidEnvironment, [AEnvironment]);
  end;
end;

procedure TD3GlState.ClearStateDelta;
begin
  FForceState := True;
end;

procedure TD3GlState.SetBlendFunction(const AStateBits: Integer);
var
  LSource: Cardinal;
  LDestination: Cardinal;
begin
  case AStateBits and GLS_SRCBLEND_BITS of
    GLS_SRCBLEND_ZERO: LSource := GL_ZERO;
    GLS_SRCBLEND_ONE: LSource := GL_ONE;
    GLS_SRCBLEND_DST_COLOR: LSource := GL_DST_COLOR;
    GLS_SRCBLEND_ONE_MINUS_DST_COLOR: LSource := GL_ONE_MINUS_DST_COLOR;
    GLS_SRCBLEND_SRC_ALPHA: LSource := GL_SRC_ALPHA;
    GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA: LSource := GL_ONE_MINUS_SRC_ALPHA;
    GLS_SRCBLEND_DST_ALPHA: LSource := GL_DST_ALPHA;
    GLS_SRCBLEND_ONE_MINUS_DST_ALPHA: LSource := GL_ONE_MINUS_DST_ALPHA;
    GLS_SRCBLEND_ALPHA_SATURATE: LSource := GL_SRC_ALPHA_SATURATE;
  else
    raise ED3BackendException.Create(SGlStateInvalidSource);
  end;

  case AStateBits and GLS_DSTBLEND_BITS of
    GLS_DSTBLEND_ZERO: LDestination := GL_ZERO;
    GLS_DSTBLEND_ONE: LDestination := GL_ONE;
    GLS_DSTBLEND_SRC_COLOR: LDestination := GL_SRC_COLOR;
    GLS_DSTBLEND_ONE_MINUS_SRC_COLOR: LDestination := GL_ONE_MINUS_SRC_COLOR;
    GLS_DSTBLEND_SRC_ALPHA: LDestination := GL_SRC_ALPHA;
    GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA: LDestination := GL_ONE_MINUS_SRC_ALPHA;
    GLS_DSTBLEND_DST_ALPHA: LDestination := GL_DST_ALPHA;
    GLS_DSTBLEND_ONE_MINUS_DST_ALPHA: LDestination := GL_ONE_MINUS_DST_ALPHA;
  else
    raise ED3BackendException.Create(SGlStateInvalidDestination);
  end;

  FDevice.BlendFunc(LSource, LDestination);
end;

procedure TD3GlState.SetAlphaTest(const AStateBits: Integer);
begin
  case AStateBits and GLS_ATEST_BITS of
    0:
      FDevice.Disable(GL_ALPHA_TEST);
    GLS_ATEST_EQ_255:
      begin
        FDevice.Enable(GL_ALPHA_TEST);
        FDevice.AlphaFunc(GL_EQUAL, 1);
      end;
    GLS_ATEST_LT_128:
      begin
        FDevice.Enable(GL_ALPHA_TEST);
        FDevice.AlphaFunc(GL_LESS, 0.5);
      end;
    GLS_ATEST_GE_128:
      begin
        FDevice.Enable(GL_ALPHA_TEST);
        FDevice.AlphaFunc(GL_GEQUAL, 0.5);
      end;
  end;
  // more than one bit: the assert( 0 ) of the original, nothing in its release build
end;

procedure TD3GlState.State(const AStateBits: Integer);
var
  LDiff: Integer;
begin
  if not FSettings.UseStateCaching or FForceState then
  begin
    // make sure everything is set all the time, so we can see if our delta checking is screwing up
    LDiff := -1;
    FForceState := False;
  end
  else
  begin
    LDiff := AStateBits xor FStateBits;
    if LDiff = 0 then
      Exit;
  end;

  if LDiff and (GLS_DEPTHFUNC_EQUAL or GLS_DEPTHFUNC_LESS or GLS_DEPTHFUNC_ALWAYS) <> 0 then
  begin
    if AStateBits and GLS_DEPTHFUNC_EQUAL <> 0 then
      FDevice.DepthFunc(GL_EQUAL)
    else if AStateBits and GLS_DEPTHFUNC_ALWAYS <> 0 then
      FDevice.DepthFunc(GL_ALWAYS)
    else
      FDevice.DepthFunc(GL_LEQUAL);
  end;

  if LDiff and (GLS_SRCBLEND_BITS or GLS_DSTBLEND_BITS) <> 0 then
    SetBlendFunction(AStateBits);

  if LDiff and GLS_DEPTHMASK <> 0 then
    FDevice.DepthMask(AStateBits and GLS_DEPTHMASK = 0);

  if LDiff and (GLS_REDMASK or GLS_GREENMASK or GLS_BLUEMASK or GLS_ALPHAMASK) <> 0 then
    FDevice.ColorMask(AStateBits and GLS_REDMASK = 0, AStateBits and GLS_GREENMASK = 0,
      AStateBits and GLS_BLUEMASK = 0, AStateBits and GLS_ALPHAMASK = 0);

  if LDiff and GLS_POLYMODE_LINE <> 0 then
  begin
    if AStateBits and GLS_POLYMODE_LINE <> 0 then
      FDevice.PolygonMode(GL_FRONT_AND_BACK, GL_LINE)
    else
      FDevice.PolygonMode(GL_FRONT_AND_BACK, GL_FILL);
  end;

  if LDiff and GLS_ATEST_BITS <> 0 then
    SetAlphaTest(AStateBits);

  FStateBits := AStateBits;
end;

procedure TD3GlState.SetGl2D;
begin
  // set 2D virtual screen size
  FDevice.Viewport(0, 0, FConfig.VidWidth, FConfig.VidHeight);
  if FSettings.UseScissor then
    FDevice.Scissor(0, 0, FConfig.VidWidth, FConfig.VidHeight);
  FDevice.MatrixMode(GL_PROJECTION);
  FDevice.LoadIdentity;
  // always assume 640x480 virtual coordinates
  FDevice.Ortho(0, 640, 480, 0, 0, 1);
  FDevice.MatrixMode(GL_MODELVIEW);
  FDevice.LoadIdentity;

  State(GLS_DEPTHFUNC_ALWAYS or GLS_SRCBLEND_SRC_ALPHA or GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA);

  Cull(TMaterialCullType.TwoSided);

  FDevice.Disable(GL_DEPTH_TEST);
  FDevice.Disable(GL_STENCIL_TEST);
end;

procedure TD3GlState.SetMirrorView(const AValue: Boolean);
begin
  FMirrorView := AValue;
end;

function TD3GlState.CurrentTextureUnit: Integer;
begin
  Result := FCurrentTextureUnit;
end;

function TD3GlState.FaceCulling: TMaterialCullType;
begin
  Result := FFaceCulling;
end;

function TD3GlState.StateBits: Integer;
begin
  Result := FStateBits;
end;

function TD3GlState.ForceState: Boolean;
begin
  Result := FForceState;
end;

function TD3GlState.TextureEnvironment(const AUnit: Integer): Integer;
begin
  if (AUnit < 0) or (AUnit >= MAX_MULTITEXTURE_UNITS) then
    raise EArgumentOutOfRangeException.CreateFmt(SGlStateUnitRange, [MAX_MULTITEXTURE_UNITS - 1, AUnit]);
  Result := FTextureEnvironments[AUnit];
end;

procedure TD3GlState.InvalidateCull;
begin
  FCullInvalid := True;
end;

class function TD3GlState.TextureTarget(const AType: TD3TextureType): Cardinal;
begin
  case AType of
    TD3TextureType.Texture2D: Result := GL_TEXTURE_2D;
    TD3TextureType.Texture3D: Result := GL_TEXTURE_3D;
    TD3TextureType.Cubic: Result := GL_TEXTURE_CUBE_MAP_EXT;
  else
    Result := 0;
  end;
end;

procedure TD3GlState.CheckUnitTextures;
begin
  if (FCurrentTextureUnit < 0) or (FCurrentTextureUnit >= MAX_MULTITEXTURE_UNITS) then
    raise ED3BackendException.CreateFmt(SGlStateTextureUnit, [FCurrentTextureUnit]);
end;

procedure TD3GlState.BindImage(const AType: TD3TextureType; const ATexture: Cardinal);
var
  LUnit: ^TUnitTextures;
  LTarget: Cardinal;
begin
  CheckUnitTextures;
  LUnit := @FUnitTextures[FCurrentTextureUnit];

  // enable or disable apropriate texture modes
  if (LUnit.TextureType <> AType) and (FCurrentTextureUnit < FConfig.MaxTextureUnits) then
  begin
    LTarget := TextureTarget(LUnit.TextureType);
    if LTarget <> 0 then
      FDevice.Disable(LTarget);
    LTarget := TextureTarget(AType);
    if LTarget <> 0 then
      FDevice.Enable(LTarget);
    LUnit.TextureType := AType;
  end;

  // bind the texture (a rectangle texture is never bound, as in the original)
  case AType of
    TD3TextureType.Texture2D:
      if LUnit.Current2DMap <> ATexture then
      begin
        LUnit.Current2DMap := ATexture;
        FDevice.BindTexture(GL_TEXTURE_2D, ATexture);
      end;
    TD3TextureType.Cubic:
      if LUnit.CurrentCubeMap <> ATexture then
      begin
        LUnit.CurrentCubeMap := ATexture;
        FDevice.BindTexture(GL_TEXTURE_CUBE_MAP_EXT, ATexture);
      end;
    TD3TextureType.Texture3D:
      if LUnit.Current3DMap <> ATexture then
      begin
        LUnit.Current3DMap := ATexture;
        FDevice.BindTexture(GL_TEXTURE_3D, ATexture);
      end;
  end;
end;

procedure TD3GlState.BindNullImage;
var
  LTarget: Cardinal;
begin
  CheckUnitTextures;
  LTarget := TextureTarget(FUnitTextures[FCurrentTextureUnit].TextureType);
  if LTarget <> 0 then
    FDevice.Disable(LTarget);
  FUnitTextures[FCurrentTextureUnit].TextureType := TD3TextureType.Disabled;
end;

procedure TD3GlState.UnbindTexture2D;
begin
  // go back to the default texture so the editor doesn't mess up a bound image
  FDevice.BindTexture(GL_TEXTURE_2D, 0);
  FUnitTextures[0].Current2DMap := Cardinal(-1);
end;

function TD3GlState.TextureType(const AUnit: Integer): TD3TextureType;
begin
  if (AUnit < 0) or (AUnit >= MAX_MULTITEXTURE_UNITS) then
    raise EArgumentOutOfRangeException.CreateFmt(SGlStateUnitRange, [MAX_MULTITEXTURE_UNITS - 1, AUnit]);
  Result := FUnitTextures[AUnit].TextureType;
end;

procedure TD3GlState.ForgetTextureBindings;
var
  LUnit: Integer;
begin
  // clear all the current binding caches, so the next bind will do a real one
  for LUnit := 0 to MAX_MULTITEXTURE_UNITS - 1 do
  begin
    FUnitTextures[LUnit].Current2DMap := Cardinal(-1);
    FUnitTextures[LUnit].Current3DMap := Cardinal(-1);
    FUnitTextures[LUnit].CurrentCubeMap := Cardinal(-1);
  end;
end;

procedure TD3GlState.SelectTextureNoClient(const AUnit: Integer);
begin
  FCurrentTextureUnit := AUnit;
  FDevice.ActiveTexture(GL_TEXTURE0_ARB + Cardinal(AUnit));
end;

procedure TD3GlState.ForgetTextureUnit;
begin
  FCurrentTextureUnit := -1;
end;

end.
