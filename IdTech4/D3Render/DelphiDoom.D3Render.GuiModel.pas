{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the gui model                             }
{                                                                              }
{  Port of idGuiModel (GuiModel.h, GuiModel.cpp) of the Doom 3 GPL Source      }
{  Code, without the demo files: the 2D draw calls of a gui collected into     }
{  surfaces of one material and one color. Copyright (C) 1999-2011 id Software }
{  LLC, a ZeniMax Media company.                                               }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.GuiModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.Models.Static.Types, DelphiDoom.Geometry.TexturedWinding,
  DelphiDoom.Gui.Material.Intf, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.GuiModel.Types;

type
  /// <summary>
  ///   idGuiModel: the draw calls of the renderer (SetColor, DrawStretchPic, DrawStretchTri) between two
  ///   <c>Clear</c> become surfaces; a new surface starts when the material changes, or the color changes after some
  ///   vertexes. As if the renderer were initialized (glConfig.isInitialized: the original draws nothing without
  ///   one); EnsureNotPurged has nothing to do here. The constructor clears the model (the original waits for the
  ///   renderer to do it)
  /// </summary>
  TD3GuiModel = class
  strict private
    FDefaultMaterial: IGuiMaterial;
    FSurfaces: TArray<TD3GuiModelSurface>;
    FNumSurfaces: Integer;
    FVerts: TArray<TStaticDrawVert>;
    FNumVerts: Integer;
    FIndexes: TArray<Integer>;
    FNumIndexes: Integer;
    FWinding: TGeoTexturedWinding;
    procedure AdvanceSurf;
    procedure ChangeMaterial(const AMaterial: IGuiMaterial);
    procedure GrowVerts(const ACount: Integer);
    procedure AppendIndex(const AIndex: Integer);
    procedure ClipToRectangle(const AMinX, AMinY, AMaxX, AMaxY: Single);
    function GetSurface(const AIndex: Integer): TD3GuiModelSurface;
    function GetVert(const AIndex: Integer): TStaticDrawVert;
    function GetIndex(const AIndex: Integer): Integer;
    class function GuiVert(const AX, AY, ASCoord, ATCoord: Single): TStaticDrawVert; static;
  public
    /// <summary>
    ///   A cleared model; ADefaultMaterial is tr.defaultMaterial, the material of the first surface (nil is allowed:
    ///   the first draw call then always sets its own)
    /// </summary>
    constructor Create(const ADefaultMaterial: IGuiMaterial);
    destructor Destroy; override;
    /// <summary>Clear: no surface but an empty one, white, with the default material</summary>
    procedure Clear;
    /// <summary>SetColor: a color different from the current one starts a surface if the current has vertexes</summary>
    procedure SetColor(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>
    ///   DrawStretchPic of vertexes and indexes: nothing without vertexes, indexes or material. With AClip every
    ///   triangle goes through a winding (a triangle inside the rectangle stays three new vertexes), cut by the four
    ///   sides when a vertex is out of it, and is added as a fan; without AClip the vertexes are copied as they are
    /// </summary>
    procedure DrawStretchPic(const AVerts: array of TStaticDrawVert; const AIndexes: array of Integer;
      const AMaterial: IGuiMaterial; const AClip: Boolean = True; const AMinX: Single = 0;
      const AMinY: Single = 0; const AMaxX: Single = D3_GUI_SCREEN_WIDTH;
      const AMaxY: Single = D3_GUI_SCREEN_HEIGHT); overload;
    /// <summary>
    ///   DrawStretchPic of a rectangle in the 0..640 by 0..480 range: clipped to the edges (the texture coordinates
    ///   follow), nothing if it is clipped away, otherwise a quad of indexes 3 0 2 2 0 1 without clipping
    /// </summary>
    procedure DrawStretchPic(AX, AY, AW, AH, AS1, AT1, AS2, AT2: Single; const AMaterial: IGuiMaterial); overload;
    /// <summary>DrawStretchTri: a triangle of indexes 1 0 2, never clipped; nothing without material</summary>
    procedure DrawStretchTri(const AP1, AP2, AP3, AT1, AT2, AT3: TIdVec2; const AMaterial: IGuiMaterial);
    /// <summary>
    ///   EmitToCurrentView without R_AddDrawSurf: every surface with vertexes, with a copy of its vertexes and indexes,
    ///   its color as shader parameters and the space of the gui (AModelMatrix, and AModelMatrix times
    ///   AWorldModelView, the model view matrix of the world space of the view)
    /// </summary>
    function EmitToView(const AModelMatrix, AWorldModelView: TD3Matrix4;
      const ADepthHack: Boolean): TArray<TD3GuiEmittedSurface>;
    /// <summary>The number of surfaces (at least one after Clear)</summary>
    property NumSurfaces: Integer read FNumSurfaces;
    /// <summary>A surface, 0 .. NumSurfaces - 1</summary>
    property Surfaces[const AIndex: Integer]: TD3GuiModelSurface read GetSurface;
    /// <summary>The number of vertexes of all the surfaces</summary>
    property NumVerts: Integer read FNumVerts;
    /// <summary>A vertex, 0 .. NumVerts - 1</summary>
    property Verts[const AIndex: Integer]: TStaticDrawVert read GetVert;
    /// <summary>The number of indexes of all the surfaces</summary>
    property NumIndexes: Integer read FNumIndexes;
    /// <summary>An index (from the first vertex of its surface), 0 .. NumIndexes - 1</summary>
    property Indexes[const AIndex: Integer]: Integer read GetIndex;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.TexturedPoint,
  DelphiDoom.D3Render.MatrixProduct;

const
  // idList granularity of the vertexes and the indexes
  LIST_GRANULARITY = 1000;
  // the quad of DrawStretchPic( x, y, w, h... ) and the triangle of DrawStretchTri
  QUAD_INDEXES: array[0..5] of Integer = (3, 0, 2, 2, 0, 1);
  TRI_INDEXES: array[0..2] of Integer = (1, 0, 2);

{ TD3GuiModel }

constructor TD3GuiModel.Create(const ADefaultMaterial: IGuiMaterial);
begin
  inherited Create;
  FDefaultMaterial := ADefaultMaterial;
  FWinding := TGeoTexturedWinding.Create;
  Clear;
end;

destructor TD3GuiModel.Destroy;
begin
  FWinding.Free;
  inherited Destroy;
end;

function TD3GuiModel.GetSurface(const AIndex: Integer): TD3GuiModelSurface;
begin
  Result := FSurfaces[AIndex];
end;

function TD3GuiModel.GetVert(const AIndex: Integer): TStaticDrawVert;
begin
  Result := FVerts[AIndex];
end;

function TD3GuiModel.GetIndex(const AIndex: Integer): Integer;
begin
  Result := FIndexes[AIndex];
end;

procedure TD3GuiModel.Clear;
var
  LIndex: Integer;
begin
  // the materials of the surfaces are interfaces: they are let go
  for LIndex := 0 to FNumSurfaces - 1 do
    FSurfaces[LIndex].Material := nil;
  FNumSurfaces := 0;
  FNumVerts := 0;
  FNumIndexes := 0;
  AdvanceSurf;
end;

procedure TD3GuiModel.AdvanceSurf;
var
  LSurface: TD3GuiModelSurface;
begin
  if FNumSurfaces > 0 then
  begin
    LSurface.Color := FSurfaces[FNumSurfaces - 1].Color;
    LSurface.Material := FSurfaces[FNumSurfaces - 1].Material;
  end
  else
  begin
    LSurface.Color[0] := 1;
    LSurface.Color[1] := 1;
    LSurface.Color[2] := 1;
    LSurface.Color[3] := 1;
    LSurface.Material := FDefaultMaterial;
  end;
  LSurface.NumIndexes := 0;
  LSurface.FirstIndex := FNumIndexes;
  LSurface.NumVerts := 0;
  LSurface.FirstVert := FNumVerts;
  if FNumSurfaces = Length(FSurfaces) then
    SetLength(FSurfaces, FNumSurfaces + 16);
  FSurfaces[FNumSurfaces] := LSurface;
  Inc(FNumSurfaces);
end;

procedure TD3GuiModel.SetColor(const ARed, AGreen, ABlue, AAlpha: Single);
var
  LSurface: Integer;
begin
  LSurface := FNumSurfaces - 1;
  if (ARed = FSurfaces[LSurface].Color[0]) and (AGreen = FSurfaces[LSurface].Color[1]) and
    (ABlue = FSurfaces[LSurface].Color[2]) and (AAlpha = FSurfaces[LSurface].Color[3]) then
    Exit; // no change
  if FSurfaces[LSurface].NumVerts > 0 then
    AdvanceSurf;
  LSurface := FNumSurfaces - 1;
  FSurfaces[LSurface].Color[0] := ARed;
  FSurfaces[LSurface].Color[1] := AGreen;
  FSurfaces[LSurface].Color[2] := ABlue;
  FSurfaces[LSurface].Color[3] := AAlpha;
end;

procedure TD3GuiModel.ChangeMaterial(const AMaterial: IGuiMaterial);
begin
  // break the current surface if we are changing to a new material (the original compares the pointers)
  if AMaterial <> FSurfaces[FNumSurfaces - 1].Material then
  begin
    if FSurfaces[FNumSurfaces - 1].NumVerts > 0 then
      AdvanceSurf;
    FSurfaces[FNumSurfaces - 1].Material := AMaterial;
  end;
end;

procedure TD3GuiModel.GrowVerts(const ACount: Integer);
begin
  if FNumVerts + ACount > Length(FVerts) then
    SetLength(FVerts, ((FNumVerts + ACount + LIST_GRANULARITY - 1) div LIST_GRANULARITY) * LIST_GRANULARITY);
end;

procedure TD3GuiModel.AppendIndex(const AIndex: Integer);
begin
  if FNumIndexes = Length(FIndexes) then
    SetLength(FIndexes, FNumIndexes + LIST_GRANULARITY);
  FIndexes[FNumIndexes] := AIndex;
  Inc(FNumIndexes);
end;

procedure TD3GuiModel.ClipToRectangle(const AMinX, AMinY, AMaxX, AMaxY: Single);
var
  LPlane: TGeoPlane;
begin
  // idPlane::SetDist( x ) keeps d = -x: the side kept is x >= min_x, x <= max_x, y >= min_y, y <= max_y
  LPlane := TGeoPlane.Make(1, 0, 0, 0);
  LPlane.SetDist(AMinX);
  FWinding.ClipInPlace(LPlane);
  LPlane := TGeoPlane.Make(-1, 0, 0, 0);
  LPlane.SetDist(-AMaxX);
  FWinding.ClipInPlace(LPlane);
  LPlane := TGeoPlane.Make(0, 1, 0, 0);
  LPlane.SetDist(AMinY);
  FWinding.ClipInPlace(LPlane);
  LPlane := TGeoPlane.Make(0, -1, 0, 0);
  LPlane.SetDist(-AMaxY);
  FWinding.ClipInPlace(LPlane);
end;

procedure TD3GuiModel.DrawStretchPic(const AVerts: array of TStaticDrawVert; const AIndexes: array of Integer;
  const AMaterial: IGuiMaterial; const AClip: Boolean; const AMinX, AMinY, AMaxX, AMaxY: Single);
var
  LTriangle, LCorner, LPoint, LFirstNew, LSurface: Integer;
  LVert: TStaticDrawVert;
  LWindingPoint: TGeoTexturedPoint;
begin
  if (Length(AVerts) = 0) or (Length(AIndexes) = 0) or not Assigned(AMaterial) then
    Exit;
  ChangeMaterial(AMaterial);
  LSurface := FNumSurfaces - 1;

  if AClip then
  begin
    // the original reads three indexes per step up to indexCount: a last incomplete triangle is not drawn here
    LTriangle := 0;
    while LTriangle + 2 < Length(AIndexes) do
    begin
      FWinding.Clear;
      for LCorner := 0 to 2 do
      begin
        LVert := AVerts[AIndexes[LTriangle + LCorner]];
        FWinding.AddPoint(TGeoTexturedPoint.Make(TIdVec3.Create(LVert.Xyz.X, LVert.Xyz.Y, LVert.Xyz.Z), LVert.St.X,
          LVert.St.Y));
      end;
      for LCorner := 0 to 2 do
      begin
        LWindingPoint := FWinding[LCorner];
        if (LWindingPoint.Xyz.X < AMinX) or (LWindingPoint.Xyz.X > AMaxX) or (LWindingPoint.Xyz.Y < AMinY) or
          (LWindingPoint.Xyz.Y > AMaxY) then
        begin
          ClipToRectangle(AMinX, AMinY, AMaxX, AMaxY);
          Break;
        end;
      end;

      LFirstNew := FNumVerts;
      GrowVerts(FWinding.NumPoints);
      for LPoint := 0 to FWinding.NumPoints - 1 do
      begin
        LWindingPoint := FWinding[LPoint];
        FVerts[LFirstNew + LPoint] := GuiVert(LWindingPoint.Xyz.X, LWindingPoint.Xyz.Y, LWindingPoint.S,
          LWindingPoint.T);
        FVerts[LFirstNew + LPoint].Xyz.Z := LWindingPoint.Xyz.Z;
      end;
      Inc(FNumVerts, FWinding.NumPoints);
      Inc(FSurfaces[LSurface].NumVerts, FWinding.NumPoints);

      for LPoint := 2 to FWinding.NumPoints - 1 do
      begin
        AppendIndex(LFirstNew - FSurfaces[LSurface].FirstVert);
        AppendIndex(LFirstNew + LPoint - 1 - FSurfaces[LSurface].FirstVert);
        AppendIndex(LFirstNew + LPoint - FSurfaces[LSurface].FirstVert);
        Inc(FSurfaces[LSurface].NumIndexes, 3);
      end;
      Inc(LTriangle, 3);
    end;
  end
  else
  begin
    LFirstNew := FNumVerts;
    GrowVerts(Length(AVerts));
    Inc(FSurfaces[LSurface].NumVerts, Length(AVerts));
    Inc(FSurfaces[LSurface].NumIndexes, Length(AIndexes));
    for LPoint := 0 to High(AIndexes) do
      AppendIndex(LFirstNew + AIndexes[LPoint] - FSurfaces[LSurface].FirstVert);
    for LPoint := 0 to High(AVerts) do
      FVerts[LFirstNew + LPoint] := AVerts[LPoint];
    Inc(FNumVerts, Length(AVerts));
  end;
end;

procedure TD3GuiModel.DrawStretchPic(AX, AY, AW, AH, AS1, AT1, AS2, AT2: Single; const AMaterial: IGuiMaterial);
var
  LVerts: array[0..3] of TStaticDrawVert;
  LStep: Single;
begin
  if not Assigned(AMaterial) then
    Exit;
  // clip to edges, because the pic may be going into a guiShader instead of full screen; every operation is
  // rounded to a float
  if AX < 0 then
  begin
    LStep := (AS2 - AS1) * -AX;
    LStep := LStep / AW;
    AS1 := AS1 + LStep;
    AW := AW + AX;
    AX := 0;
  end;
  if AY < 0 then
  begin
    LStep := (AT2 - AT1) * -AY;
    LStep := LStep / AH;
    AT1 := AT1 + LStep;
    AH := AH + AY;
    AY := 0;
  end;
  LStep := AX + AW;
  if LStep > D3_GUI_SCREEN_WIDTH then
  begin
    LStep := LStep - D3_GUI_SCREEN_WIDTH;
    LStep := (AS2 - AS1) * LStep;
    LStep := LStep / AW;
    AS2 := AS2 - LStep;
    AW := D3_GUI_SCREEN_WIDTH - AX;
  end;
  LStep := AY + AH;
  if LStep > D3_GUI_SCREEN_HEIGHT then
  begin
    LStep := LStep - D3_GUI_SCREEN_HEIGHT;
    LStep := (AT2 - AT1) * LStep;
    LStep := LStep / AH;
    AT2 := AT2 - LStep;
    AH := D3_GUI_SCREEN_HEIGHT - AY;
  end;
  if (AW <= 0) or (AH <= 0) then
    Exit; // completely clipped away

  LVerts[0] := GuiVert(AX, AY, AS1, AT1);
  LStep := AX + AW;
  LVerts[1] := GuiVert(LStep, AY, AS2, AT1);
  LVerts[2] := GuiVert(LStep, AY + AH, AS2, AT2);
  LVerts[3] := GuiVert(AX, AY + AH, AS1, AT2);
  DrawStretchPic(LVerts, QUAD_INDEXES, AMaterial, False, 0, 0, D3_GUI_SCREEN_WIDTH, D3_GUI_SCREEN_HEIGHT);
end;

procedure TD3GuiModel.DrawStretchTri(const AP1, AP2, AP3, AT1, AT2, AT3: TIdVec2; const AMaterial: IGuiMaterial);
var
  LVerts: array[0..2] of TStaticDrawVert;
  LPoint, LFirstNew, LSurface: Integer;
begin
  if not Assigned(AMaterial) then
    Exit;
  LVerts[0] := GuiVert(AP1.X, AP1.Y, AT1.X, AT1.Y);
  LVerts[1] := GuiVert(AP2.X, AP2.Y, AT2.X, AT2.Y);
  LVerts[2] := GuiVert(AP3.X, AP3.Y, AT3.X, AT3.Y);
  ChangeMaterial(AMaterial);
  LSurface := FNumSurfaces - 1;
  LFirstNew := FNumVerts;
  GrowVerts(3);
  Inc(FSurfaces[LSurface].NumVerts, 3);
  Inc(FSurfaces[LSurface].NumIndexes, 3);
  for LPoint := 0 to 2 do
    AppendIndex(LFirstNew + TRI_INDEXES[LPoint] - FSurfaces[LSurface].FirstVert);
  for LPoint := 0 to 2 do
    FVerts[LFirstNew + LPoint] := LVerts[LPoint];
  Inc(FNumVerts, 3);
end;

function TD3GuiModel.EmitToView(const AModelMatrix, AWorldModelView: TD3Matrix4;
  const ADepthHack: Boolean): TArray<TD3GuiEmittedSurface>;
var
  LModelView: TD3Matrix4;
  LIndex, LCount: Integer;
  LSurface: TD3GuiModelSurface;
begin
  LModelView := TD3MatrixProduct.Multiply(AModelMatrix, AWorldModelView);
  SetLength(Result, FNumSurfaces);
  LCount := 0;
  for LIndex := 0 to FNumSurfaces - 1 do
  begin
    LSurface := FSurfaces[LIndex];
    if LSurface.NumVerts = 0 then
      Continue; // nothing in the surface
    Result[LCount].Material := LSurface.Material;
    Result[LCount].ShaderParms := LSurface.Color;
    Result[LCount].Verts := Copy(FVerts, LSurface.FirstVert, LSurface.NumVerts);
    Result[LCount].Indexes := Copy(FIndexes, LSurface.FirstIndex, LSurface.NumIndexes);
    Result[LCount].ModelMatrix := AModelMatrix;
    Result[LCount].ModelViewMatrix := LModelView;
    Result[LCount].WeaponDepthHack := ADepthHack;
    Inc(LCount);
  end;
  SetLength(Result, LCount);
end;

class function TD3GuiModel.GuiVert(const AX, AY, ASCoord, ATCoord: Single): TStaticDrawVert;
begin
  Result.Clear;
  Result.Xyz.X := AX;
  Result.Xyz.Y := AY;
  Result.Xyz.Z := 0;
  Result.St.X := ASCoord;
  Result.St.Y := ATCoord;
  Result.Normal.SetValues(0, 0, 1);
  Result.Tangents[0].SetValues(1, 0, 0);
  Result.Tangents[1].SetValues(0, 1, 0);
end;

end.
