{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the light flares                           }
{                                                                              }
{  Port of renderer\tr_flares.c of the Quake III Arena GPL Source Code (id     }
{  Software): R_ClearFlares, RB_AddFlare, RB_AddDlightFlares, RB_TestFlare,    }
{  RB_RenderFlare and RB_RenderFlares. Copyright (C) 1999-2005 Id Software,    }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Backend.Flares;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Collision.Q3.Types, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Backend.Gl;

const
  /// <summary>MAX_FLARES</summary>
  Q3_MAX_FLARES = 128;

type
  /// <summary>What the flares read of backEnd and tr for the view that is drawn</summary>
  TQ3FlareView = record
    FrameCount: Integer;
    SceneNumber: Integer;
    IsPortal: Boolean;
    ViewportX: Integer;
    ViewportY: Integer;
    ViewportWidth: Integer;
    ViewportHeight: Integer;
    /// <summary>backEnd.refdef.time, in milliseconds</summary>
    Time: Integer;
    /// <summary>tr.identityLight</summary>
    IdentityLight: Single;
    /// <summary>backEnd.viewParms.or.origin</summary>
    ViewOrigin: TQ3Vec3;
    /// <summary>backEnd.or.modelMatrix (of the entity in use)</summary>
    ModelMatrix: array[0..15] of Single;
    ProjectionMatrix: array[0..15] of Single;
  end;

  /// <summary>The square of RB_RenderFlare, in window coordinates: z is not written, as in the C</summary>
  // stile-ok: S05 record dei dati di TQ3Flares, unica classe della unit
  TQ3FlareQuad = record
    FogNumber: Integer;
    Corners: array[0..3] of array[0..1] of Single;
    TexCoords: array[0..3] of array[0..1] of Single;
    /// <summary>Red, green and blue (the alpha is 255)</summary>
    Color: array[0..2] of Byte;
  end;

  /// <summary>RB_BeginSurface with tr.flareShader, the four vertexes and RB_EndSurface</summary>
  TQ3FlareDraw = reference to procedure(const AQuad: TQ3FlareQuad);

  /// <summary>flare_t, as the chain of the active flares holds it</summary>
  TQ3Flare = record
    /// <summary>What the C keeps as a pointer: it says which surface or light the flare belongs to</summary>
    Surface: Int64;
    AddedFrame: Integer;
    InPortal: Boolean;
    SceneNumber: Integer;
    FogNumber: Integer;
    FadeTime: Integer;
    Visible: Boolean;
    DrawIntensity: Single;
    WindowX: Integer;
    WindowY: Integer;
    EyeZ: Single;
    Color: TQ3Vec3;
  end;

  /// <summary>backEnd.pc.c_flareAdds, c_flareTests and c_flareRenders</summary>
  TQ3FlareStats = record
    Adds: Integer;
    Tests: Integer;
    Renders: Integer;
  end;

  /// <summary>
  ///   The flares, with the state that goes from a frame to the next one (the fade). The depth under a flare is read
  ///   from the sink after the opaque surfaces of the view
  /// </summary>
  /// <remarks>
  ///   As in the C nothing in the renderer adds a flare: RB_SurfaceFlare is empty and the call of RB_AddDlightFlares
  ///   is commented out in RB_RenderFlares, so r_flares 1 draws none unless the caller adds them
  /// </remarks>
  TQ3Flares = class
  strict private
    type
      TNode = record
        Flare: TQ3Flare;
        // the index of the next one of the chain, -1 for none
        Next: Integer;
      end;
    var
      FSink: IQ3GlSink;
      FDraw: TQ3FlareDraw;
      FSettings: TQ3FlareSettings;
      FNodes: array[0..Q3_MAX_FLARES - 1] of TNode;
      FActive: Integer;
      FInactive: Integer;
      FStats: TQ3FlareStats;
    function AddNew(const AView: TQ3FlareView; ASurface: Int64; AFogNumber: Integer; const APoint,
      AColor: TQ3Vec3): Integer;
    procedure Release(AIndex, APrevious: Integer);
    procedure Test(const AView: TQ3FlareView; var AFlare: TQ3Flare);
    procedure RenderFlare(const AView: TQ3FlareView; const AFlare: TQ3Flare);
    procedure CallMatrixMode(AMode: Cardinal);
  public
    /// <summary>The sink of the GL calls and the depth, and who draws the square of a flare</summary>
    constructor Create(const ASink: IQ3GlSink; const ADraw: TQ3FlareDraw);
    /// <summary>r_flares, r_flareSize and r_flareFade</summary>
    procedure SetSettings(const ASettings: TQ3FlareSettings);
    /// <summary>R_ClearFlares: no flare is left</summary>
    procedure Clear;
    /// <summary>
    ///   RB_AddFlare of a surface or a light seen from the view: a point out of the view or a full list add nothing
    /// </summary>
    procedure AddFlare(const AView: TQ3FlareView; ASurface: Int64; AFogNumber: Integer; const APoint,
      AColor: TQ3Vec3); overload;
    /// <summary>RB_AddFlare with a normal: the colour fades as the surface turns away from the viewer</summary>
    procedure AddFlare(const AView: TQ3FlareView; ASurface: Int64; AFogNumber: Integer; const APoint, AColor,
      ANormal: TQ3Vec3); overload;
    /// <summary>
    ///   RB_AddDlightFlares: a flare for each dynamic light, in the fog volume that holds it (nothing with r_flares 0).
    ///   AFogs are the fogs of the world, entry 0 being "no fog"
    /// </summary>
    procedure AddDlightFlares(const AView: TQ3FlareView; const ADlights: TArray<TQ3DynamicLight>;
      const AFogs: TArray<TQ3WorldFog>);
    /// <summary>
    ///   RB_RenderFlares at the end of a view (nothing with r_flares 0); the number of flares whose depth was read
    /// </summary>
    function Render(const AView: TQ3FlareView): Integer;
    /// <summary>The active flares, in the order of the chain</summary>
    function ActiveFlares: TArray<TQ3Flare>;
    /// <summary>What was done since the start</summary>
    property Stats: TQ3FlareStats read FStats;
  end;

implementation

uses
  DelphiDoom.Decl.Q3Shader.Calc.Types, DelphiDoom.Q3Render.View.Portal;

const
  // RB_TestFlare: how far behind the point the depth buffer may be
  VISIBLE_RANGE = 24;
  // RB_RenderFlares: the depth range of its ortho
  ORTHO_DEPTH = 99999;

constructor TQ3Flares.Create(const ASink: IQ3GlSink; const ADraw: TQ3FlareDraw);
begin
  inherited Create;
  if not Assigned(ASink) then
    raise EArgumentNilException.Create('ASink');
  if not Assigned(ADraw) then
    raise EArgumentNilException.Create('ADraw');
  FSink := ASink;
  FDraw := ADraw;
  FSettings := TQ3FlareSettings.Defaults;
  Clear;
end;

procedure TQ3Flares.SetSettings(const ASettings: TQ3FlareSettings);
begin
  FSettings := ASettings;
end;

procedure TQ3Flares.Clear;
var
  LIndex: Integer;
begin
  FActive := -1;
  FInactive := -1;
  for LIndex := 0 to Q3_MAX_FLARES - 1 do
  begin
    FNodes[LIndex].Flare := Default(TQ3Flare);
    FNodes[LIndex].Next := FInactive;
    FInactive := LIndex;
  end;
end;

function TQ3Flares.ActiveFlares: TArray<TQ3Flare>;
var
  LIndex: Integer;
begin
  Result := nil;
  LIndex := FActive;
  while LIndex >= 0 do
  begin
    Result := Result + [FNodes[LIndex].Flare];
    LIndex := FNodes[LIndex].Next;
  end;
end;

// the part of RB_AddFlare before the normal: -1 when nothing is added
function TQ3Flares.AddNew(const AView: TQ3FlareView; ASurface: Int64; AFogNumber: Integer; const APoint,
  AColor: TQ3Vec3): Integer;
var
  LEye, LClip: array[0..3] of Single;
  LAxis, LIndex: Integer;
  LNormalized, LWindow: array[0..1] of Single;
  LHalf, LSum: Single;
begin
  Result := -1;
  Inc(FStats.Adds);
  TQ3PortalView.TransformModelToClip(APoint, AView.ModelMatrix, AView.ProjectionMatrix, LEye, LClip);
  // completely off screen
  for LAxis := 0 to 2 do
    if (LClip[LAxis] >= LClip[3]) or (LClip[LAxis] <= -LClip[3]) then
      Exit;
  // R_TransformClipToWindow, one operation at a time in float
  for LAxis := 0 to 1 do
  begin
    LNormalized[LAxis] := LClip[LAxis] / LClip[3];
    LSum := 1 + LNormalized[LAxis];
    LHalf := 0.5 * LSum;
    if LAxis = 0 then
      LWindow[LAxis] := LHalf * AView.ViewportWidth
    else
      LWindow[LAxis] := LHalf * AView.ViewportHeight;
    LSum := LWindow[LAxis] + 0.5;
    LWindow[LAxis] := TQ3CMath.FloatToInt(LSum);
  end;
  // shouldn't happen, but for the rounding
  if (LWindow[0] < 0) or (LWindow[0] >= AView.ViewportWidth) or (LWindow[1] < 0) or
    (LWindow[1] >= AView.ViewportHeight) then
    Exit;
  LIndex := FActive;
  while LIndex >= 0 do
  begin
    if (FNodes[LIndex].Flare.Surface = ASurface) and (FNodes[LIndex].Flare.SceneNumber = AView.SceneNumber) and
      (FNodes[LIndex].Flare.InPortal = AView.IsPortal) then
      Break;
    LIndex := FNodes[LIndex].Next;
  end;
  if LIndex < 0 then
  begin
    // the list is completely full
    if FInactive < 0 then
      Exit;
    LIndex := FInactive;
    FInactive := FNodes[LIndex].Next;
    FNodes[LIndex].Next := FActive;
    FActive := LIndex;
    // a flare that is taken again keeps what the previous one left: the C does not clear it
    FNodes[LIndex].Flare.Surface := ASurface;
    FNodes[LIndex].Flare.SceneNumber := AView.SceneNumber;
    FNodes[LIndex].Flare.InPortal := AView.IsPortal;
    FNodes[LIndex].Flare.AddedFrame := -1;
  end;
  if FNodes[LIndex].Flare.AddedFrame <> AView.FrameCount - 1 then
  begin
    FNodes[LIndex].Flare.Visible := False;
    FNodes[LIndex].Flare.FadeTime := AView.Time - 2000;
  end;
  FNodes[LIndex].Flare.AddedFrame := AView.FrameCount;
  FNodes[LIndex].Flare.FogNumber := AFogNumber;
  FNodes[LIndex].Flare.Color := AColor;
  // where to test
  LSum := AView.ViewportX + LWindow[0];
  FNodes[LIndex].Flare.WindowX := TQ3CMath.FloatToInt(LSum);
  LSum := AView.ViewportY + LWindow[1];
  FNodes[LIndex].Flare.WindowY := TQ3CMath.FloatToInt(LSum);
  FNodes[LIndex].Flare.EyeZ := LEye[2];
  Result := LIndex;
end;

procedure TQ3Flares.AddFlare(const AView: TQ3FlareView; ASurface: Int64; AFogNumber: Integer; const APoint,
  AColor: TQ3Vec3);
begin
  AddNew(AView, ASurface, AFogNumber, APoint, AColor);
end;

procedure TQ3Flares.AddFlare(const AView: TQ3FlareView; ASurface: Int64; AFogNumber: Integer; const APoint, AColor,
  ANormal: TQ3Vec3);
var
  LIndex, LAxis: Integer;
  LLocal: TQ3Vec3;
  LDot, LTerm, LScale: Single;
begin
  LIndex := AddNew(AView, ASurface, AFogNumber, APoint, AColor);
  if LIndex < 0 then
    Exit;
  for LAxis := 0 to 2 do
    LLocal[LAxis] := AView.ViewOrigin[LAxis] - APoint[LAxis];
  // VectorNormalizeFast
  LDot := LLocal[0] * LLocal[0];
  LTerm := LLocal[1] * LLocal[1];
  LDot := LDot + LTerm;
  LTerm := LLocal[2] * LLocal[2];
  LDot := LDot + LTerm;
  LScale := TQ3CMath.Rsqrt(LDot);
  for LAxis := 0 to 2 do
    LLocal[LAxis] := LLocal[LAxis] * LScale;
  LDot := LLocal[0] * ANormal[0];
  LTerm := LLocal[1] * ANormal[1];
  LDot := LDot + LTerm;
  LTerm := LLocal[2] * ANormal[2];
  LDot := LDot + LTerm;
  for LAxis := 0 to 2 do
    FNodes[LIndex].Flare.Color[LAxis] := FNodes[LIndex].Flare.Color[LAxis] * LDot;
end;

procedure TQ3Flares.AddDlightFlares(const AView: TQ3FlareView; const ADlights: TArray<TQ3DynamicLight>;
  const AFogs: TArray<TQ3WorldFog>);
var
  LLight, LFog, LAxis, LFound: Integer;
  LOutside: Boolean;
begin
  if not FSettings.Enabled then
    Exit;
  for LLight := 0 to High(ADlights) do
  begin
    // the first fog volume that holds the light, 0 for none
    LFound := 0;
    for LFog := 1 to High(AFogs) do
    begin
      LOutside := False;
      for LAxis := 0 to 2 do
        if (ADlights[LLight].Origin[LAxis] < AFogs[LFog].Mins[LAxis]) or
          (ADlights[LLight].Origin[LAxis] > AFogs[LFog].Maxs[LAxis]) then
          LOutside := True;
      if not LOutside then
      begin
        LFound := LFog;
        Break;
      end;
    end;
    AddFlare(AView, LLight, LFound, ADlights[LLight].Origin, ADlights[LLight].Color);
  end;
end;

procedure TQ3Flares.Release(AIndex, APrevious: Integer);
begin
  if APrevious < 0 then
    FActive := FNodes[AIndex].Next
  else
    FNodes[APrevious].Next := FNodes[AIndex].Next;
  FNodes[AIndex].Next := FInactive;
  FInactive := AIndex;
end;

procedure TQ3Flares.Test(const AView: TQ3FlareView; var AFlare: TQ3Flare);
var
  LDepth, LDoubled, LDivisor, LScreenZ, LDistance, LElapsed, LSeconds, LFade: Single;
  LVisible: Boolean;
begin
  Inc(FStats.Tests);
  LDepth := FSink.ReadDepth(AFlare.WindowX, AFlare.WindowY);
  LDoubled := 2 * LDepth;
  LDoubled := LDoubled - 1;
  LDivisor := LDoubled * AView.ProjectionMatrix[11];
  LDivisor := LDivisor - AView.ProjectionMatrix[10];
  LScreenZ := AView.ProjectionMatrix[14] / LDivisor;
  // ( -f->eyeZ - -screenZ ) < 24
  LDistance := -AFlare.EyeZ - (-LScreenZ);
  LVisible := LDistance < VISIBLE_RANGE;
  if LVisible <> AFlare.Visible then
  begin
    AFlare.Visible := LVisible;
    AFlare.FadeTime := AView.Time - 1;
  end;
  LElapsed := AView.Time - AFlare.FadeTime;
  LSeconds := LElapsed / 1000;
  LFade := LSeconds * FSettings.Fade;
  if not LVisible then
    LFade := 1 - LFade;
  if LFade < 0 then
    LFade := 0;
  if LFade > 1 then
    LFade := 1;
  AFlare.DrawIntensity := LFade;
end;

procedure TQ3Flares.RenderFlare(const AView: TQ3FlareView; const AFlare: TQ3Flare);
const
  CORNERS: array[0..3] of array[0..1] of Integer = ((-1, -1), (-1, 1), (1, 1), (1, -1));
var
  LQuad: TQ3FlareQuad;
  LScale, LColor, LBase, LNear, LSize: Single;
  LAxis, LCorner: Integer;
begin
  Inc(FStats.Renders);
  LScale := AFlare.DrawIntensity * AView.IdentityLight;
  for LAxis := 0 to 2 do
  begin
    LColor := AFlare.Color[LAxis] * LScale;
    LColor := LColor * 255;
    // the int of the C goes into a byte: the low eight bits
    LQuad.Color[LAxis] := TQ3CMath.FloatToInt(LColor) and $FF;
  end;
  LBase := FSettings.Size / 640;
  LNear := 8 / -AFlare.EyeZ;
  LBase := LBase + LNear;
  LSize := AView.ViewportWidth * LBase;
  LQuad.FogNumber := AFlare.FogNumber;
  for LCorner := 0 to 3 do
  begin
    for LAxis := 0 to 1 do
    begin
      if LAxis = 0 then
        LColor := AFlare.WindowX
      else
        LColor := AFlare.WindowY;
      if CORNERS[LCorner][LAxis] < 0 then
        LQuad.Corners[LCorner][LAxis] := LColor - LSize
      else
        LQuad.Corners[LCorner][LAxis] := LColor + LSize;
      LQuad.TexCoords[LCorner][LAxis] := Ord(CORNERS[LCorner][LAxis] > 0);
    end;
  end;
  FDraw(LQuad);
end;

procedure TQ3Flares.CallMatrixMode(AMode: Cardinal);
begin
  FSink.Call('glMatrixMode', [TQ3GlArg.FromEnum(AMode)]);
end;

function TQ3Flares.Render(const AView: TQ3FlareView): Integer;
var
  LIndex, LPrevious, LNext: Integer;
  LDraw, LOfView: Boolean;
begin
  Result := 0;
  if not FSettings.Enabled then
    Exit;
  // the depth under each flare of this view
  LDraw := False;
  LPrevious := -1;
  LIndex := FActive;
  while LIndex >= 0 do
  begin
    LNext := FNodes[LIndex].Next;
    // thrown out: not added the last frame
    if FNodes[LIndex].Flare.AddedFrame < AView.FrameCount - 1 then
    begin
      Release(LIndex, LPrevious);
      LIndex := LNext;
      Continue;
    end;
    FNodes[LIndex].Flare.DrawIntensity := 0;
    LOfView := (FNodes[LIndex].Flare.SceneNumber = AView.SceneNumber) and
      (FNodes[LIndex].Flare.InPortal = AView.IsPortal);
    if LOfView then
    begin
      Test(AView, FNodes[LIndex].Flare);
      Inc(Result);
      if FNodes[LIndex].Flare.DrawIntensity <> 0 then
        LDraw := True
      else
      begin
        // completely faded out
        Release(LIndex, LPrevious);
        LIndex := LNext;
        Continue;
      end;
    end;
    LPrevious := LIndex;
    LIndex := LNext;
  end;
  if not LDraw then
    Exit;
  if AView.IsPortal then
    FSink.Call('glDisable', [TQ3GlArg.FromEnum(GL_CLIP_PLANE0)]);
  FSink.Call('glPushMatrix', []);
  FSink.Call('glLoadIdentity', []);
  CallMatrixMode(GL_PROJECTION);
  FSink.Call('glPushMatrix', []);
  FSink.Call('glLoadIdentity', []);
  FSink.Call('glOrtho', [TQ3GlArg.FromDouble(AView.ViewportX),
    TQ3GlArg.FromDouble(AView.ViewportX + AView.ViewportWidth), TQ3GlArg.FromDouble(AView.ViewportY),
    TQ3GlArg.FromDouble(AView.ViewportY + AView.ViewportHeight), TQ3GlArg.FromDouble(-ORTHO_DEPTH),
    TQ3GlArg.FromDouble(ORTHO_DEPTH)]);
  LIndex := FActive;
  while LIndex >= 0 do
  begin
    if (FNodes[LIndex].Flare.SceneNumber = AView.SceneNumber) and
      (FNodes[LIndex].Flare.InPortal = AView.IsPortal) and (FNodes[LIndex].Flare.DrawIntensity <> 0) then
      RenderFlare(AView, FNodes[LIndex].Flare);
    LIndex := FNodes[LIndex].Next;
  end;
  FSink.Call('glPopMatrix', []);
  CallMatrixMode(GL_MODELVIEW);
  FSink.Call('glPopMatrix', []);
end;

end.
