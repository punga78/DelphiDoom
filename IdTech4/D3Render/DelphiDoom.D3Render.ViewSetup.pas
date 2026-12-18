{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the matrices and planes of a view        }
{                                                                              }
{  Port of R_SetViewMatrix, R_SetupProjection (without jitter),                }
{  R_SetupViewFrustum, R_GlobalToNormalizedDeviceCoordinates (tr_main.cpp)     }
{  and idRenderWorldLocal::ScreenRectFromWinding (RenderWorld_portals.cpp)     }
{  of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a   }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ViewSetup;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Winding, DelphiDoom.Geometry.Frustum,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ScreenRect;

type
  /// <summary>
  ///   What a view derives from its <c>TD3RenderView</c> before the portals are flowed: the five planes of the view
  ///   frustum (left, right, up, down, near; the positive side is out), the world to eye matrix, the projection with
  ///   the far plane at infinity, the scissor (the whole viewport, local to it) and the idFrustum of the view
  /// </summary>
  TD3ViewSetup = class
  strict private
    FView: TD3RenderView;
    FFrustum: array[0..4] of TGeoPlane;
    FModelViewMatrix: TD3Matrix4;
    FProjectionMatrix: TD3Matrix4;
    FScissor: TD3ScreenRect;
    FViewFrustum: TGeoFrustum;
    procedure SetViewMatrix;
    procedure SetupProjection;
    procedure SetupViewFrustum;
    function ZNear: Single;
    function GetFrustumPlane(AIndex: Integer): TGeoPlane;
  public
    /// <summary>The setup of a view (R_SetViewMatrix, R_SetupViewFrustum, R_SetupProjection)</summary>
    constructor Create(const AView: TD3RenderView);
    /// <summary>The view</summary>
    property View: TD3RenderView read FView;
    /// <summary>A plane of the view frustum, 0..4</summary>
    property FrustumPlanes[AIndex: Integer]: TGeoPlane read GetFrustumPlane;
    /// <summary>The five planes of the frustum in an array</summary>
    function FrustumPlaneArray: TArray<TGeoPlane>;
    /// <summary>The scissor of the view: 0, 0 to the size of the viewport</summary>
    property Scissor: TD3ScreenRect read FScissor;
    /// <summary>The world to eye matrix (worldSpace.modelViewMatrix)</summary>
    property ModelViewMatrix: TD3Matrix4 read FModelViewMatrix;
    /// <summary>The projection matrix</summary>
    property ProjectionMatrix: TD3Matrix4 read FProjectionMatrix;
    /// <summary>The idFrustum of the view (viewFrustum)</summary>
    property ViewFrustum: TGeoFrustum read FViewFrustum;
    /// <summary>viewDef->floatTime: the time of the view in seconds, in single precision (renderView.time * 0.001f)</summary>
    function FloatTime: Single;
    /// <summary>A point of the world to -1..1 in x, y and z (R_GlobalToNormalizedDeviceCoordinates)</summary>
    function GlobalToNormalizedDeviceCoordinates(const APoint: TGeoVec3): TGeoVec3;
    /// <summary>The pixels the winding covers, one more on each side (ScreenRectFromWinding of the identity space)</summary>
    function ScreenRectFromWinding(const AWinding: TGeoWinding): TD3ScreenRect;
  end;

implementation

uses
  System.Math, DelphiDoom.Geometry.Types;

const
  // idMath::M_DEG2RAD
  DEG2RAD: Single = Pi / 180.0;

{ TD3ViewSetup }

constructor TD3ViewSetup.Create(const AView: TD3RenderView);
begin
  inherited Create;
  FView := AView;
  // the scissor of a subview may be smaller than its viewport (a mirror seen through part of the screen)
  if FView.HasScissor then
    FScissor := FView.Scissor
  else
    FScissor := TD3ScreenRect.Make(0, 0, FView.Viewport.X2 - FView.Viewport.X1,
      FView.Viewport.Y2 - FView.Viewport.Y1);
  SetViewMatrix;
  SetupViewFrustum;
  SetupProjection;
end;

function TD3ViewSetup.GetFrustumPlane(AIndex: Integer): TGeoPlane;
begin
  Result := FFrustum[AIndex];
end;

function TD3ViewSetup.FrustumPlaneArray: TArray<TGeoPlane>;
var
  LIndex: Integer;
begin
  SetLength(Result, 5);
  for LIndex := 0 to 4 do
    Result[LIndex] := FFrustum[LIndex];
end;

function TD3ViewSetup.FloatTime: Single;
const
  MS_TO_SECONDS: Single = 0.001;
var
  LTime: Single;
begin
  LTime := FView.Time;
  Result := LTime * MS_TO_SECONDS;
end;

function TD3ViewSetup.ZNear: Single;
begin
  Result := FView.ZNear;
  if FView.CramZNear then
    Result := Result * 0.25;
end;

procedure TD3ViewSetup.SetViewMatrix;
const
  // from our coordinate system (looking down X) to the one of OpenGL (looking down -Z)
  FLIP: TD3Matrix4 = (0, 0, -1, 0, -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1);
var
  LViewer: TD3Matrix4;
  LOrigin: TGeoVec3;
  LRow, LColumn: Integer;
begin
  LOrigin := FView.ViewOrigin;
  LViewer[0] := FView.ViewAxis.Rows[0].X;
  LViewer[4] := FView.ViewAxis.Rows[0].Y;
  LViewer[8] := FView.ViewAxis.Rows[0].Z;
  LViewer[12] := -LOrigin.X * LViewer[0] + -LOrigin.Y * LViewer[4] + -LOrigin.Z * LViewer[8];

  LViewer[1] := FView.ViewAxis.Rows[1].X;
  LViewer[5] := FView.ViewAxis.Rows[1].Y;
  LViewer[9] := FView.ViewAxis.Rows[1].Z;
  LViewer[13] := -LOrigin.X * LViewer[1] + -LOrigin.Y * LViewer[5] + -LOrigin.Z * LViewer[9];

  LViewer[2] := FView.ViewAxis.Rows[2].X;
  LViewer[6] := FView.ViewAxis.Rows[2].Y;
  LViewer[10] := FView.ViewAxis.Rows[2].Z;
  LViewer[14] := -LOrigin.X * LViewer[2] + -LOrigin.Y * LViewer[6] + -LOrigin.Z * LViewer[10];

  LViewer[3] := 0;
  LViewer[7] := 0;
  LViewer[11] := 0;
  LViewer[15] := 1;

  // myGlMultMatrix( viewerMatrix, s_flipMatrix, modelViewMatrix )
  for LRow := 0 to 3 do
    for LColumn := 0 to 3 do
      FModelViewMatrix[LRow * 4 + LColumn] := LViewer[LRow * 4 + 0] * FLIP[0 * 4 + LColumn] +
        LViewer[LRow * 4 + 1] * FLIP[1 * 4 + LColumn] + LViewer[LRow * 4 + 2] * FLIP[2 * 4 + LColumn] +
        LViewer[LRow * 4 + 3] * FLIP[3 * 4 + LColumn];
end;

procedure TD3ViewSetup.SetupProjection;
var
  LXMin, LXMax, LYMin, LYMax, LWidth, LHeight, LZNear: Single;
begin
  // r_jitter is not ported: no jittering
  LZNear := ZNear;
  LYMax := LZNear * Tan(FView.FovY * Pi / 360.0);
  LYMin := -LYMax;
  LXMax := LZNear * Tan(FView.FovX * Pi / 360.0);
  LXMin := -LXMax;
  LWidth := LXMax - LXMin;
  LHeight := LYMax - LYMin;

  FProjectionMatrix[0] := 2 * LZNear / LWidth;
  FProjectionMatrix[4] := 0;
  FProjectionMatrix[8] := (LXMax + LXMin) / LWidth; // normally 0
  FProjectionMatrix[12] := 0;

  FProjectionMatrix[1] := 0;
  FProjectionMatrix[5] := 2 * LZNear / LHeight;
  FProjectionMatrix[9] := (LYMax + LYMin) / LHeight; // normally 0
  FProjectionMatrix[13] := 0;

  // the far plane at infinity, with the Z range crunched slightly so w = 0 vertexes do not rasterize right at the
  // wraparound point
  FProjectionMatrix[2] := 0;
  FProjectionMatrix[6] := 0;
  FProjectionMatrix[10] := -0.999;
  FProjectionMatrix[14] := -2.0 * LZNear;

  FProjectionMatrix[3] := 0;
  FProjectionMatrix[7] := 0;
  FProjectionMatrix[11] := -1;
  FProjectionMatrix[15] := 0;
end;

procedure TD3ViewSetup.SetupViewFrustum;
var
  LIndex: Integer;
  LAngle, LSin, LCos, LFar, LLeft, LUp: Single;
  LNormal: TGeoVec3;
begin
  LAngle := FView.FovX * DEG2RAD * 0.5;
  LSin := Sin(LAngle);
  LCos := Cos(LAngle);
  FFrustum[0].SetNormal(LSin * FView.ViewAxis.Rows[0] + LCos * FView.ViewAxis.Rows[1]);
  FFrustum[1].SetNormal(LSin * FView.ViewAxis.Rows[0] - LCos * FView.ViewAxis.Rows[1]);

  LAngle := FView.FovY * DEG2RAD * 0.5;
  LSin := Sin(LAngle);
  LCos := Cos(LAngle);
  FFrustum[2].SetNormal(LSin * FView.ViewAxis.Rows[0] + LCos * FView.ViewAxis.Rows[2]);
  FFrustum[3].SetNormal(LSin * FView.ViewAxis.Rows[0] - LCos * FView.ViewAxis.Rows[2]);

  // plane four is the front clipping plane
  FFrustum[4].SetNormal(FView.ViewAxis.Rows[0]);

  for LIndex := 0 to 4 do
  begin
    // flip direction so positive side faces out
    LNormal := -FFrustum[LIndex].Normal;
    FFrustum[LIndex].SetNormal(LNormal);
    FFrustum[LIndex].D := -FView.ViewOrigin.Dot(LNormal);
  end;

  LFar := MAX_WORLD_SIZE;
  LLeft := LFar * Tan(FView.FovX * 0.5 * DEG2RAD);
  LUp := LFar * Tan(FView.FovY * 0.5 * DEG2RAD);
  FViewFrustum := TGeoFrustum.Make;
  FViewFrustum.SetOrigin(FView.ViewOrigin);
  FViewFrustum.SetAxis(FView.ViewAxis);
  FViewFrustum.SetSize(ZNear, LFar, LLeft, LUp);
end;

function TD3ViewSetup.GlobalToNormalizedDeviceCoordinates(const APoint: TGeoVec3): TGeoVec3;
var
  LView, LClip: array[0..3] of Single;
  LIndex: Integer;
begin
  for LIndex := 0 to 3 do
    LView[LIndex] := APoint.X * FModelViewMatrix[LIndex + 0 * 4] + APoint.Y * FModelViewMatrix[LIndex + 1 * 4] +
      APoint.Z * FModelViewMatrix[LIndex + 2 * 4] + FModelViewMatrix[LIndex + 3 * 4];
  for LIndex := 0 to 3 do
    LClip[LIndex] := LView[0] * FProjectionMatrix[LIndex + 0 * 4] + LView[1] * FProjectionMatrix[LIndex + 1 * 4] +
      LView[2] * FProjectionMatrix[LIndex + 2 * 4] + LView[3] * FProjectionMatrix[LIndex + 3 * 4];
  Result.X := LClip[0] / LClip[3];
  Result.Y := LClip[1] / LClip[3];
  Result.Z := (LClip[2] + LClip[3]) / (2 * LClip[3]);
end;

function TD3ViewSetup.ScreenRectFromWinding(const AWinding: TGeoWinding): TD3ScreenRect;
var
  LIndex: Integer;
  LNdc: TGeoVec3;
  LWindowX, LWindowY: Single;
begin
  Result.Clear;
  for LIndex := 0 to AWinding.NumPoints - 1 do
  begin
    // the identity space: the point is already global
    LNdc := GlobalToNormalizedDeviceCoordinates(AWinding[LIndex]);
    LWindowX := 0.5 * (1.0 + LNdc.X) * (FView.Viewport.X2 - FView.Viewport.X1);
    LWindowY := 0.5 * (1.0 + LNdc.Y) * (FView.Viewport.Y2 - FView.Viewport.Y1);
    Result.AddPoint(LWindowX, LWindowY);
  end;
  Result.Expand;
end;

end.
