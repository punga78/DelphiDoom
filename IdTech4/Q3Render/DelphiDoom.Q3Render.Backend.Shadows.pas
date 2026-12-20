{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL - the stencil shadows         }
{                                                                              }
{  R_AddEdgeDef, R_RenderShadowEdges, RB_ShadowTessEnd and RB_ShadowFinish of  }
{  renderer\tr_shadows.c (cg_shadows 2), down to the stream of GL calls        }
{  (IQ3GlSink). RB_ProjectionShadowDeform (cg_shadows 3) is TQ3ShadowDeform of }
{  IdTech4\Decl. Based on the Quake III Arena GPL Source Code (id Software).   }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Backend.Shadows;
{$I DelphiDoom.Q3Render.inc}

// every partial result is a float, as the C (the oracle runs with the x87 at 24 bits)
{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Collision.Q3.Types, DelphiDoom.Decl.Q3Shader.Calc.Types,
  DelphiDoom.Q3Render.Backend.Gl;

type
  /// <summary>What the stencil shadows drew and what they left out</summary>
  TQ3StencilShadowStats = record
    /// <summary>The calls of RB_ShadowTessEnd (one per batch of the shadow shader)</summary>
    TessEnds: Integer;
    /// <summary>The batches left out: SHADER_MAX_VERTEXES / 2 vertexes or more, or fewer than 4 stencil bits</summary>
    SkippedVertexes: Integer;
    SkippedStencil: Integer;
    /// <summary>The silhouette edges drawn (two strips each: one per side of the stencil) and those rejected</summary>
    SilhouetteEdges: Integer;
    RejectedEdges: Integer;
    /// <summary>The edges R_AddEdgeDef dropped (MAX_EDGE_DEFS on a vertex)</summary>
    OverflowEdges: Integer;
    /// <summary>The darkening quads of RB_ShadowFinish</summary>
    Finishes: Integer;
  end;

  /// <summary>The input of RB_ShadowTessEnd: tess, the light direction of the entity and the mirror flag</summary>
  TQ3ShadowTessEvent = reference to procedure(const ATess: TQ3ShaderTess; const ALightDirection: TQ3Vec3;
    AIsMirror: Boolean);

  /// <summary>
  ///   The stencil shadows of Quake III: the silhouette of a batch of tess seen from the light of the entity is
  ///   extruded away from it and drawn into the stencil (front faces add, back faces subtract), and at the end of the
  ///   view every pixel whose stencil is not zero is darkened. The statics of the original are the fields: an object
  ///   draws the shadows of one backend
  /// </summary>
  /// <remarks>
  ///   The calls of RB_ShadowTessEnd and RB_ShadowFinish that enable the face culling, choose the face and disable it
  ///   go to the sink and not through GL_Cull, as in the C: the cache of the culling of the backend does not know
  ///   them. GL_Bind of the white image and GL_State are the two procedures given to the constructor. An index of tess
  ///   that is not a vertex of tess is left out (the C writes beyond its tables)
  /// </remarks>
  // stile-ok: S05 record dei contatori e tipo dell'evento usati solo da questa classe
  TQ3StencilShadows = class
  strict private
    type
      // edgeDef_t
      TEdgeDef = record
        I2: Integer;
        Facing: Integer;
      end;
    const
      SHADER_MAX_VERTEXES = 1000;
      SHADER_MAX_INDEXES = 6 * SHADER_MAX_VERTEXES;
      MAX_EDGE_DEFS = 32;
  strict private
    FSink: IQ3GlSink;
    FBindWhiteImage: TProc;
    FState: TProc<Cardinal>;
    FEdgeDefs: array[0..SHADER_MAX_VERTEXES - 1, 0..MAX_EDGE_DEFS - 1] of TEdgeDef;
    FNumEdgeDefs: array[0..SHADER_MAX_VERTEXES - 1] of Integer;
    FFacing: array[0..SHADER_MAX_INDEXES div 3 - 1] of Integer;
    FStats: TQ3StencilShadowStats;
    FOnTessEnd: TQ3ShadowTessEvent;
    procedure AddEdgeDef(AFirst, ASecond, AFacing: Integer);
    procedure RenderShadowEdges(const ATess: TQ3ShaderTess);
    procedure Enable(ACapability: Cardinal);
    procedure Disable(ACapability: Cardinal);
  public
    /// <summary>
    ///   The shadows over the sink of the backend; ABindWhiteImage is GL_Bind( tr.whiteImage ) and AState is GL_State
    /// </summary>
    constructor Create(const ASink: IQ3GlSink; const ABindWhiteImage: TProc; const AState: TProc<Cardinal>);
    /// <summary>
    ///   RB_ShadowTessEnd: the second half of the vertexes of ATess gets the vertexes pushed 512 units away from the
    ///   light, and the silhouette edges are drawn twice into the stencil. Nothing with SHADER_MAX_VERTEXES / 2
    ///   vertexes or more, or with fewer than 4 stencil bits (glConfig.stencilBits)
    /// </summary>
    procedure TessEnd(var ATess: TQ3ShaderTess; const ALightDirection: TQ3Vec3; AIsMirror: Boolean;
      AStencilBits: Integer);
    /// <summary>RB_ShadowFinish: the darkening of the view, only with r_shadows 2 and 4 stencil bits or more</summary>
    procedure Finish(AShadows, AStencilBits: Integer);
    /// <summary>What was drawn since the start</summary>
    property Stats: TQ3StencilShadowStats read FStats;
    /// <summary>Called at the start of every TessEnd with its input (the tests take their cases here)</summary>
    property OnTessEnd: TQ3ShadowTessEvent read FOnTessEnd write FOnTessEnd;
  end;

implementation

uses
  DelphiDoom.Collision.Q3.VectorMath, DelphiDoom.Decl.Q3Shader.Types;

const
  // the colours of the C, float literals
  SilhouetteGrey: Single = 0.2;
  DarkGrey: Single = 0.6;
  // how far the vertexes are pushed from the light
  PROJECTION_DISTANCE = -512;
  // the darkening quad of RB_ShadowFinish, in the coordinates of the eye
  QUAD_SIZE = 100;
  QUAD_DEPTH = -10;

constructor TQ3StencilShadows.Create(const ASink: IQ3GlSink; const ABindWhiteImage: TProc;
  const AState: TProc<Cardinal>);
begin
  inherited Create;
  if not Assigned(ASink) then
    raise EArgumentNilException.Create('ASink');
  if not Assigned(ABindWhiteImage) then
    raise EArgumentNilException.Create('ABindWhiteImage');
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  FSink := ASink;
  FBindWhiteImage := ABindWhiteImage;
  FState := AState;
end;

procedure TQ3StencilShadows.Enable(ACapability: Cardinal);
begin
  FSink.Call('glEnable', [TQ3GlArg.FromEnum(ACapability)]);
end;

procedure TQ3StencilShadows.Disable(ACapability: Cardinal);
begin
  FSink.Call('glDisable', [TQ3GlArg.FromEnum(ACapability)]);
end;

procedure TQ3StencilShadows.AddEdgeDef(AFirst, ASecond, AFacing: Integer);
var
  LCount: Integer;
begin
  if (AFirst < 0) or (AFirst >= SHADER_MAX_VERTEXES) then
    Exit;
  LCount := FNumEdgeDefs[AFirst];
  if LCount = MAX_EDGE_DEFS then
  begin
    // overflow
    Inc(FStats.OverflowEdges);
    Exit;
  end;
  FEdgeDefs[AFirst][LCount].I2 := ASecond;
  FEdgeDefs[AFirst][LCount].Facing := AFacing;
  Inc(FNumEdgeDefs[AFirst]);
end;

procedure TQ3StencilShadows.RenderShadowEdges(const ATess: TQ3ShaderTess);
var
  LVertex, LEdge, LOther, LCount, LOtherCount, LSecond: Integer;
  LHit: array[0..1] of Integer;

  procedure Vertex(AIndex: Integer);
  begin
    FSink.Call('glVertex3fv', [TQ3GlArg.FromSingle(ATess.Xyz[AIndex * 4]),
      TQ3GlArg.FromSingle(ATess.Xyz[AIndex * 4 + 1]), TQ3GlArg.FromSingle(ATess.Xyz[AIndex * 4 + 2])]);
  end;

begin
  // an edge is NOT a silhouette edge if its face doesn't face the light, or if it has a reverse paired edge that
  // also faces the light (lots of models have dangling edges or overfanned edges)
  for LVertex := 0 to ATess.NumVertexes - 1 do
  begin
    LCount := FNumEdgeDefs[LVertex];
    for LEdge := 0 to LCount - 1 do
    begin
      if FEdgeDefs[LVertex][LEdge].Facing = 0 then
        Continue;
      LHit[0] := 0;
      LHit[1] := 0;
      LSecond := FEdgeDefs[LVertex][LEdge].I2;
      if (LSecond < 0) or (LSecond >= SHADER_MAX_VERTEXES) then
        Continue;
      LOtherCount := FNumEdgeDefs[LSecond];
      for LOther := 0 to LOtherCount - 1 do
        if FEdgeDefs[LSecond][LOther].I2 = LVertex then
          Inc(LHit[FEdgeDefs[LSecond][LOther].Facing]);
      // if it doesn't share the edge with another front facing triangle, it is a silhouette edge
      if LHit[1] = 0 then
      begin
        FSink.Call('glBegin', [TQ3GlArg.FromEnum(GL_TRIANGLE_STRIP)]);
        Vertex(LVertex);
        Vertex(LVertex + ATess.NumVertexes);
        Vertex(LSecond);
        Vertex(LSecond + ATess.NumVertexes);
        FSink.Call('glEnd', []);
        Inc(FStats.SilhouetteEdges);
      end
      else
        Inc(FStats.RejectedEdges);
    end;
  end;
end;

procedure TQ3StencilShadows.TessEnd(var ATess: TQ3ShaderTess; const ALightDirection: TQ3Vec3; AIsMirror: Boolean;
  AStencilBits: Integer);
var
  LVertex, LAxis, LTriangle, LTriangles, LFirst, LSecond, LThird: Integer;
  LTerm, LDot: Single;
  LFirstPoint, LSecondPoint, LThirdPoint, LFirstSide, LSecondSide, LNormal: TQ3Vec3;
begin
  if Assigned(FOnTessEnd) then
    FOnTessEnd(ATess, ALightDirection, AIsMirror);
  Inc(FStats.TessEnds);
  // we can only do this if we have enough space in the vertex buffers
  if ATess.NumVertexes >= SHADER_MAX_VERTEXES div 2 then
  begin
    Inc(FStats.SkippedVertexes);
    Exit;
  end;
  if AStencilBits < 4 then
  begin
    Inc(FStats.SkippedStencil);
    Exit;
  end;
  // project vertexes away from light direction: VectorMA, a float product and a float sum
  for LVertex := 0 to ATess.NumVertexes - 1 do
    for LAxis := 0 to 2 do
    begin
      LTerm := ALightDirection[LAxis] * PROJECTION_DISTANCE;
      ATess.Xyz[(LVertex + ATess.NumVertexes) * 4 + LAxis] := ATess.Xyz[LVertex * 4 + LAxis] + LTerm;
    end;
  // decide which triangles face the light (Com_Memset of the first numVertexes counters only)
  for LVertex := 0 to ATess.NumVertexes - 1 do
    FNumEdgeDefs[LVertex] := 0;
  LTriangles := ATess.NumIndexes div 3;
  for LTriangle := 0 to LTriangles - 1 do
  begin
    LFirst := ATess.Indexes[LTriangle * 3];
    LSecond := ATess.Indexes[LTriangle * 3 + 1];
    LThird := ATess.Indexes[LTriangle * 3 + 2];
    for LAxis := 0 to 2 do
    begin
      LFirstPoint[LAxis] := ATess.Xyz[LFirst * 4 + LAxis];
      LSecondPoint[LAxis] := ATess.Xyz[LSecond * 4 + LAxis];
      LThirdPoint[LAxis] := ATess.Xyz[LThird * 4 + LAxis];
    end;
    LFirstSide := TQ3VectorMath.Subtract(LSecondPoint, LFirstPoint);
    LSecondSide := TQ3VectorMath.Subtract(LThirdPoint, LFirstPoint);
    LNormal := TQ3VectorMath.Cross(LFirstSide, LSecondSide);
    LDot := TQ3VectorMath.Dot(LNormal, ALightDirection);
    if LDot > 0 then
      FFacing[LTriangle] := 1
    else
      FFacing[LTriangle] := 0;
    // create the edges
    AddEdgeDef(LFirst, LSecond, FFacing[LTriangle]);
    AddEdgeDef(LSecond, LThird, FFacing[LTriangle]);
    AddEdgeDef(LThird, LFirst, FFacing[LTriangle]);
  end;
  // draw the silhouette edges
  FBindWhiteImage();
  Enable(GL_CULL_FACE);
  FState(GLS_SRCBLEND_ONE or GLS_DSTBLEND_ZERO);
  FSink.Call('glColor3f', [TQ3GlArg.FromSingle(SilhouetteGrey), TQ3GlArg.FromSingle(SilhouetteGrey),
    TQ3GlArg.FromSingle(SilhouetteGrey)]);
  // don't write to the color buffer
  FSink.Call('glColorMask', [TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(0)]);
  Enable(GL_STENCIL_TEST);
  FSink.Call('glStencilFunc', [TQ3GlArg.FromEnum(GL_ALWAYS), TQ3GlArg.FromInt(1), TQ3GlArg.FromInt(255)]);
  // mirrors have the culling order reversed
  if AIsMirror then
  begin
    FSink.Call('glCullFace', [TQ3GlArg.FromEnum(GL_FRONT)]);
    FSink.Call('glStencilOp', [TQ3GlArg.FromEnum(GL_KEEP), TQ3GlArg.FromEnum(GL_KEEP), TQ3GlArg.FromEnum(GL_INCR)]);
    RenderShadowEdges(ATess);
    FSink.Call('glCullFace', [TQ3GlArg.FromEnum(GL_BACK)]);
    FSink.Call('glStencilOp', [TQ3GlArg.FromEnum(GL_KEEP), TQ3GlArg.FromEnum(GL_KEEP), TQ3GlArg.FromEnum(GL_DECR)]);
    RenderShadowEdges(ATess);
  end
  else
  begin
    FSink.Call('glCullFace', [TQ3GlArg.FromEnum(GL_BACK)]);
    FSink.Call('glStencilOp', [TQ3GlArg.FromEnum(GL_KEEP), TQ3GlArg.FromEnum(GL_KEEP), TQ3GlArg.FromEnum(GL_INCR)]);
    RenderShadowEdges(ATess);
    FSink.Call('glCullFace', [TQ3GlArg.FromEnum(GL_FRONT)]);
    FSink.Call('glStencilOp', [TQ3GlArg.FromEnum(GL_KEEP), TQ3GlArg.FromEnum(GL_KEEP), TQ3GlArg.FromEnum(GL_DECR)]);
    RenderShadowEdges(ATess);
  end;
  // reenable writing to the color buffer
  FSink.Call('glColorMask', [TQ3GlArg.FromInt(1), TQ3GlArg.FromInt(1), TQ3GlArg.FromInt(1), TQ3GlArg.FromInt(1)]);
end;

procedure TQ3StencilShadows.Finish(AShadows, AStencilBits: Integer);
begin
  if AShadows <> 2 then
    Exit;
  if AStencilBits < 4 then
    Exit;
  Inc(FStats.Finishes);
  Enable(GL_STENCIL_TEST);
  FSink.Call('glStencilFunc', [TQ3GlArg.FromEnum(GL_NOTEQUAL), TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(255)]);
  Disable(GL_CLIP_PLANE0);
  Disable(GL_CULL_FACE);
  FBindWhiteImage();
  FSink.Call('glLoadIdentity', []);
  FSink.Call('glColor3f', [TQ3GlArg.FromSingle(DarkGrey), TQ3GlArg.FromSingle(DarkGrey),
    TQ3GlArg.FromSingle(DarkGrey)]);
  FState(GLS_DEPTHMASK_TRUE or GLS_SRCBLEND_DST_COLOR or GLS_DSTBLEND_ZERO);
  FSink.Call('glBegin', [TQ3GlArg.FromEnum(GL_QUADS)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(-QUAD_SIZE), TQ3GlArg.FromSingle(QUAD_SIZE),
    TQ3GlArg.FromSingle(QUAD_DEPTH)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(QUAD_SIZE), TQ3GlArg.FromSingle(QUAD_SIZE),
    TQ3GlArg.FromSingle(QUAD_DEPTH)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(QUAD_SIZE), TQ3GlArg.FromSingle(-QUAD_SIZE),
    TQ3GlArg.FromSingle(QUAD_DEPTH)]);
  FSink.Call('glVertex3f', [TQ3GlArg.FromSingle(-QUAD_SIZE), TQ3GlArg.FromSingle(-QUAD_SIZE),
    TQ3GlArg.FromSingle(QUAD_DEPTH)]);
  FSink.Call('glEnd', []);
  FSink.Call('glColor4f', [TQ3GlArg.FromSingle(1), TQ3GlArg.FromSingle(1), TQ3GlArg.FromSingle(1),
    TQ3GlArg.FromSingle(1)]);
  Disable(GL_STENCIL_TEST);
end;

end.
