{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - drawing with OpenGL                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Gl.Renderer;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Math, System.Generics.Collections, dglOpenGL, DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.Scene, DelphiDoom.Doom3.View.Batch;

type
  /// <summary>
  ///   Draws the scene with the fixed pipeline: one display list for each batch, both sides of every face, no
  ///   light. Every method wants the context current, the destructor too
  /// </summary>
  TD3ViewGlRenderer = class
  strict private
    FTextures: TList<GLuint>;
    FFirstList: GLuint;
    FListCount: Integer;
    FFarDistance: Single;
    class function SourceFactor(const ABits: Integer): GLenum; static;
    class function DestinationFactor(const ABits: Integer): GLenum; static;
    procedure CompileBatch(const ABatch: TD3ViewBatch);
    procedure DeleteLists;
  public
    /// <summary>A renderer without textures and geometry</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>A texture with its mipmaps; returns its handle</summary>
    function UploadTexture(const AImage: TImagingRgbaImage; const AClamp: Boolean): Integer;
    /// <summary>Copies the geometry to the card</summary>
    procedure SetScene(const AScene: TD3ViewScene);
    /// <summary>A frame of the given size seen from the pose</summary>
    procedure Draw(const APose: TD3ViewPose; const AWidth, AHeight: Integer);
  end;

implementation

uses
  DelphiDoom.Decl.Material.Types;

const
  NEAR_DISTANCE = 2;
  MINIMUM_FAR_DISTANCE = 4096;

constructor TD3ViewGlRenderer.Create;
begin
  inherited Create;
  FTextures := TList<GLuint>.Create;
  FFarDistance := MINIMUM_FAR_DISTANCE;
end;

destructor TD3ViewGlRenderer.Destroy;
var
  LTexture: GLuint;
begin
  DeleteLists;
  if Assigned(FTextures) then
    for LTexture in FTextures do
      glDeleteTextures(1, @LTexture);
  FTextures.Free;
  inherited Destroy;
end;

procedure TD3ViewGlRenderer.DeleteLists;
begin
  if FListCount > 0 then
    glDeleteLists(FFirstList, FListCount);
  FListCount := 0;
end;

class function TD3ViewGlRenderer.SourceFactor(const ABits: Integer): GLenum;
begin
  case ABits and GLS_SRCBLEND_BITS of
    GLS_SRCBLEND_ZERO: Result := GL_ZERO;
    GLS_SRCBLEND_DST_COLOR: Result := GL_DST_COLOR;
    GLS_SRCBLEND_ONE_MINUS_DST_COLOR: Result := GL_ONE_MINUS_DST_COLOR;
    GLS_SRCBLEND_SRC_ALPHA: Result := GL_SRC_ALPHA;
    GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA: Result := GL_ONE_MINUS_SRC_ALPHA;
    GLS_SRCBLEND_DST_ALPHA: Result := GL_DST_ALPHA;
    GLS_SRCBLEND_ONE_MINUS_DST_ALPHA: Result := GL_ONE_MINUS_DST_ALPHA;
    GLS_SRCBLEND_ALPHA_SATURATE: Result := GL_SRC_ALPHA_SATURATE;
  else
    Result := GL_ONE;
  end;
end;

class function TD3ViewGlRenderer.DestinationFactor(const ABits: Integer): GLenum;
begin
  case ABits and GLS_DSTBLEND_BITS of
    GLS_DSTBLEND_ONE: Result := GL_ONE;
    GLS_DSTBLEND_SRC_COLOR: Result := GL_SRC_COLOR;
    GLS_DSTBLEND_ONE_MINUS_SRC_COLOR: Result := GL_ONE_MINUS_SRC_COLOR;
    GLS_DSTBLEND_SRC_ALPHA: Result := GL_SRC_ALPHA;
    GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA: Result := GL_ONE_MINUS_SRC_ALPHA;
    GLS_DSTBLEND_DST_ALPHA: Result := GL_DST_ALPHA;
    GLS_DSTBLEND_ONE_MINUS_DST_ALPHA: Result := GL_ONE_MINUS_DST_ALPHA;
  else
    Result := GL_ZERO;
  end;
end;

function TD3ViewGlRenderer.UploadTexture(const AImage: TImagingRgbaImage; const AClamp: Boolean): Integer;
var
  LTexture: GLuint;
  LWrap: GLint;
begin
  glGenTextures(1, @LTexture);
  glBindTexture(GL_TEXTURE_2D, LTexture);
  if AClamp then
    LWrap := GL_CLAMP_TO_EDGE
  else
    LWrap := GL_REPEAT;
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, LWrap);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, LWrap);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_GENERATE_MIPMAP, 1);
  // the first row of the image is t = 0, as Doom 3 uploads it
  glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, AImage.Width, AImage.Height, 0, GL_RGBA, GL_UNSIGNED_BYTE,
    @AImage.Pixels[0]);
  FTextures.Add(LTexture);
  Result := LTexture;
end;

procedure TD3ViewGlRenderer.CompileBatch(const ABatch: TD3ViewBatch);
begin
  if ABatch.Texture <> 0 then
  begin
    glEnable(GL_TEXTURE_2D);
    glBindTexture(GL_TEXTURE_2D, ABatch.Texture);
  end
  else
    glDisable(GL_TEXTURE_2D);
  if (ABatch.Material.Mode = vdmAlphaTest) and (ABatch.Texture <> 0) then
    glEnable(GL_ALPHA_TEST)
  else
    glDisable(GL_ALPHA_TEST);
  if ABatch.Material.Mode = vdmBlended then
  begin
    glEnable(GL_BLEND);
    // a flat color has no alpha of an image: it is seen through by its own
    if ABatch.Texture <> 0 then
      glBlendFunc(SourceFactor(ABatch.Material.BlendBits), DestinationFactor(ABatch.Material.BlendBits))
    else
      glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
    glDepthMask(False);
  end
  else
  begin
    glDisable(GL_BLEND);
    glDepthMask(True);
  end;
  if ABatch.Material.PolygonOffset then
    glEnable(GL_POLYGON_OFFSET_FILL)
  else
    glDisable(GL_POLYGON_OFFSET_FILL);
  glDrawElements(GL_TRIANGLES, ABatch.IndexCount, GL_UNSIGNED_INT, @ABatch.Indexes[0]);
end;

procedure TD3ViewGlRenderer.SetScene(const AScene: TD3ViewScene);
var
  LOrder: TArray<TD3ViewBatch>;
  LIndex: Integer;
  LBatch: TD3ViewBatch;
begin
  DeleteLists;
  FFarDistance := Max(MINIMUM_FAR_DISTANCE, AScene.Diagonal * 2);
  LOrder := AScene.DrawOrder;
  if Length(LOrder) = 0 then
    Exit;
  FFirstList := glGenLists(Length(LOrder));
  FListCount := Length(LOrder);
  glEnableClientState(GL_VERTEX_ARRAY);
  glEnableClientState(GL_TEXTURE_COORD_ARRAY);
  glEnableClientState(GL_COLOR_ARRAY);
  for LIndex := 0 to High(LOrder) do
  begin
    LBatch := LOrder[LIndex];
    // the arrays are read while the list is compiled: it keeps its own copy of them
    if LBatch.IndexCount > 0 then
    begin
      glVertexPointer(3, GL_FLOAT, SizeOf(TD3ViewVertex), @LBatch.Vertices[0].Position);
      glTexCoordPointer(2, GL_FLOAT, SizeOf(TD3ViewVertex), @LBatch.Vertices[0].S);
      glColorPointer(4, GL_UNSIGNED_BYTE, SizeOf(TD3ViewVertex), @LBatch.Vertices[0].Color);
    end;
    glNewList(FFirstList + GLuint(LIndex), GL_COMPILE);
    if LBatch.IndexCount > 0 then
      CompileBatch(LBatch);
    glEndList;
  end;
  glDisableClientState(GL_COLOR_ARRAY);
  glDisableClientState(GL_TEXTURE_COORD_ARRAY);
  glDisableClientState(GL_VERTEX_ARRAY);
end;

procedure TD3ViewGlRenderer.Draw(const APose: TD3ViewPose; const AWidth, AHeight: Integer);
var
  LRight: Double;
  LTop: Double;
  LIndex: Integer;
begin
  if (AWidth <= 0) or (AHeight <= 0) then
    Exit;
  glViewport(0, 0, AWidth, AHeight);
  glClearColor(0.1, 0.1, 0.12, 1);
  glDepthMask(True);
  glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT);
  glEnable(GL_DEPTH_TEST);
  glDepthFunc(GL_LEQUAL);
  glDisable(GL_CULL_FACE);
  glAlphaFunc(GL_GREATER, 0.5);
  glPolygonOffset(-1, -2);
  glTexEnvi(GL_TEXTURE_ENV, GL_TEXTURE_ENV_MODE, GL_MODULATE);
  // 90 degrees from side to side
  LRight := NEAR_DISTANCE;
  LTop := LRight * AHeight / AWidth;
  glMatrixMode(GL_PROJECTION);
  glLoadIdentity;
  glFrustum(-LRight, LRight, -LTop, LTop, NEAR_DISTANCE, FFarDistance);
  glMatrixMode(GL_MODELVIEW);
  glLoadIdentity;
  // Doom has X forward, Y left and Z up; OpenGL looks along -Z with Y up
  glRotatef(-90, 1, 0, 0);
  glRotatef(90, 0, 0, 1);
  glRotatef(APose.Pitch, 0, 1, 0);
  glRotatef(-APose.Yaw, 0, 0, 1);
  glTranslatef(-APose.Position.X, -APose.Position.Y, -APose.Position.Z);
  for LIndex := 0 to FListCount - 1 do
    glCallList(FFirstList + GLuint(LIndex));
  glDepthMask(True);
end;

end.
