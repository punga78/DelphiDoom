{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the lighting of the entities               }
{                                                                              }
{  R_SetupEntityLighting and R_SetupEntityLightingGrid of renderer\tr_light.c  }
{  of Quake III Arena (id Software, GPL v2 or later). Based on the Quake III   }
{  Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id Software,   }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Scene.EntityLighting;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Collision.Q3.Types, DelphiDoom.Decl.Q3Shader.Calc.Types, DelphiDoom.MapFile.Bsp.RenderTypes,
  DelphiDoom.Q3Render.Scene.Types;

type
  /// <summary>
  ///   The light that the models of a scene take from the world: the light grid of the map (or a fixed light when
  ///   there is none, or the scene has no world), a minimum add, the dynamic lights and the direction in the space of
  ///   the model. Without it <c>rgbGen lightingDiffuse</c> (the implicit shader of every skin of a model) is black
  /// </summary>
  TQ3EntityLighting = class
  strict private
    FSinTable: TQ3FuncTable;
    FGrid: TBspLightGrid;
    FSunDirection: TQ3Vec3;
    FIdentityLight: Single;
    FIdentityLightByte: Byte;
    FAmbientScale: Single;
    FDirectedScale: Single;
    procedure SampleGrid(const AOrigin: TQ3Vec3; out AAmbient, ADirected, ADirection: TQ3Vec3);
  public
    /// <summary>ASinTable is tr.sinTable (the directions of the grid are two angles)</summary>
    constructor Create(const ASinTable: TQ3FuncTable);
    /// <summary>The identity light (from the overbright bits) and r_ambientScale, r_directedScale</summary>
    procedure SetSettings(const ASettings: TQ3RenderSettings);
    /// <summary>The light grid of a loaded world; the sun takes the default direction of R_LoadEntities</summary>
    procedure SetGrid(const AGrid: TBspLightGrid);
    /// <summary>No world: no grid and, as tr before the first map, no sun</summary>
    procedure ClearGrid;
    /// <summary>
    ///   R_SetupEntityLighting: fills AmbientLight, AmbientLightInt, DirectedLight and LightDirection (in the space of
    ///   the entity) of AShading; the other fields are not touched
    /// </summary>
    procedure Compute(const ARefDef: TQ3RefDef; const AEntity: TQ3RefEntity;
      const ADlights: TArray<TQ3DynamicLight>; var AShading: TQ3EntityShading);
    /// <summary>
    ///   R_LightForPoint: R_SetupEntityLightingGrid of an entity at APoint (the ambient and the directed light with
    ///   r_ambientScale and r_directedScale, the direction in the world, normalized). False, and the vectors zero,
    ///   when there is no light grid (tr.world->lightGridData == NULL)
    /// </summary>
    function LightForPoint(const APoint: TQ3Vec3; out AAmbient, ADirected, ADirection: TQ3Vec3): Boolean;
  end;

implementation

uses
  DelphiDoom.Collision.Q3.VectorMath;

const
  DlightAtRadius = 16;
  DlightMinimumRadius = 16;
  // the fixed light of a scene without a grid and the minimum add, both times the identity light
  NoWorldLight = 150;
  MinimumLight = 32;
  CellBytes = 8;

constructor TQ3EntityLighting.Create(const ASinTable: TQ3FuncTable);
begin
  inherited Create;
  FSinTable := ASinTable;
  SetSettings(TQ3RenderSettings.Defaults);
  ClearGrid;
end;

procedure TQ3EntityLighting.SetSettings(const ASettings: TQ3RenderSettings);
begin
  FIdentityLight := 1 / (1 shl ASettings.OverBrightBits);
  FIdentityLightByte := Trunc(255 * FIdentityLight);
  FAmbientScale := ASettings.AmbientScale;
  FDirectedScale := ASettings.DirectedScale;
end;

procedure TQ3EntityLighting.SetGrid(const AGrid: TBspLightGrid);
begin
  FGrid := AGrid;
  FSunDirection[0] := 0.45;
  FSunDirection[1] := 0.3;
  FSunDirection[2] := 0.9;
  TQ3VectorMath.Normalize(FSunDirection);
end;

procedure TQ3EntityLighting.ClearGrid;
begin
  FGrid := Default(TBspLightGrid);
  FSunDirection := Default(TQ3Vec3);
end;

procedure TQ3EntityLighting.SampleGrid(const AOrigin: TQ3Vec3; out AAmbient, ADirected, ADirection: TQ3Vec3);
var
  LAxis, LSample, LData, LOffset, LLatitude, LLongitude, LQuarter: Integer;
  LPosition: array[0..2] of Integer;
  LStep: array[0..2] of Integer;
  LFraction: array[0..2] of Single;
  LValue, LRelative, LFactor, LTotal, LTerm: Single;
  LNormal, LDirection: TQ3Vec3;
begin
  for LAxis := 0 to 2 do
  begin
    LRelative := AOrigin[LAxis] - FGrid.Origin[LAxis];
    LValue := LRelative * FGrid.InverseSize[LAxis];
    LPosition[LAxis] := TQ3CMath.FloatToInt(TQ3CMath.FloorValue(LValue));
    LFraction[LAxis] := LValue - LPosition[LAxis];
    if LPosition[LAxis] < 0 then
      LPosition[LAxis] := 0
    else if LPosition[LAxis] >= FGrid.Bounds[LAxis] - 1 then
      LPosition[LAxis] := FGrid.Bounds[LAxis] - 1;
  end;

  AAmbient := Default(TQ3Vec3);
  ADirected := Default(TQ3Vec3);
  LDirection := Default(TQ3Vec3);

  // trilerp of the eight cells around the point
  LStep[0] := CellBytes;
  LStep[1] := CellBytes * FGrid.Bounds[0];
  LStep[2] := CellBytes * FGrid.Bounds[0] * FGrid.Bounds[1];
  LData := LPosition[0] * LStep[0] + LPosition[1] * LStep[1] + LPosition[2] * LStep[2];

  LTotal := 0;
  LQuarter := Q3_FUNCTABLE_SIZE div 4;
  for LSample := 0 to 7 do
  begin
    LFactor := 1.0;
    LOffset := LData;
    for LAxis := 0 to 2 do
    begin
      if (LSample and (1 shl LAxis)) <> 0 then
      begin
        LFactor := LFactor * LFraction[LAxis];
        Inc(LOffset, LStep[LAxis]);
      end
      else
      begin
        LTerm := 1.0 - LFraction[LAxis];
        LFactor := LFactor * LTerm;
      end;
    end;
    // past the last cell of the grid the C reads out of the lump: that sample counts as one in a wall
    if LOffset + CellBytes > Length(FGrid.Data) then
      Continue;
    // samples in walls are black
    if FGrid.Data[LOffset] + FGrid.Data[LOffset + 1] + FGrid.Data[LOffset + 2] = 0 then
      Continue;
    LTotal := LTotal + LFactor;
    for LAxis := 0 to 2 do
    begin
      LTerm := LFactor * FGrid.Data[LOffset + LAxis];
      AAmbient[LAxis] := AAmbient[LAxis] + LTerm;
      LTerm := LFactor * FGrid.Data[LOffset + 3 + LAxis];
      ADirected[LAxis] := ADirected[LAxis] + LTerm;
    end;

    // two angles, each a byte of the turn
    LLatitude := FGrid.Data[LOffset + 7] * (Q3_FUNCTABLE_SIZE div 256);
    LLongitude := FGrid.Data[LOffset + 6] * (Q3_FUNCTABLE_SIZE div 256);
    LNormal[0] := FSinTable[(LLatitude + LQuarter) and Q3_FUNCTABLE_MASK] * FSinTable[LLongitude];
    LNormal[1] := FSinTable[LLatitude] * FSinTable[LLongitude];
    LNormal[2] := FSinTable[(LLongitude + LQuarter) and Q3_FUNCTABLE_MASK];
    LDirection := TQ3VectorMath.MultiplyAdd(LDirection, LFactor, LNormal);
  end;

  if (LTotal > 0) and (LTotal < 0.99) then
  begin
    LTotal := 1.0 / LTotal;
    AAmbient := TQ3VectorMath.Scale(AAmbient, LTotal);
    ADirected := TQ3VectorMath.Scale(ADirected, LTotal);
  end;

  AAmbient := TQ3VectorMath.Scale(AAmbient, FAmbientScale);
  ADirected := TQ3VectorMath.Scale(ADirected, FDirectedScale);

  TQ3VectorMath.Normalize(LDirection);
  ADirection := LDirection;
end;

function TQ3EntityLighting.LightForPoint(const APoint: TQ3Vec3; out AAmbient, ADirected,
  ADirection: TQ3Vec3): Boolean;
begin
  AAmbient := Default(TQ3Vec3);
  ADirected := Default(TQ3Vec3);
  ADirection := Default(TQ3Vec3);
  // "this segfaults with -nolight maps": the C answers qfalse without a grid
  if Length(FGrid.Data) = 0 then
    Exit(False);
  SampleGrid(APoint, AAmbient, ADirected, ADirection);
  Result := True;
end;

procedure TQ3EntityLighting.Compute(const ARefDef: TQ3RefDef; const AEntity: TQ3RefEntity;
  const ADlights: TArray<TQ3DynamicLight>; var AShading: TQ3EntityShading);
var
  LOrigin, LAmbient, LDirected, LSampled, LDirection, LToLight: TQ3Vec3;
  LAxis, LIndex: Integer;
  LDistance, LPower, LAdd, LSquare: Single;
begin
  // separate lighting origins: an object that sinks into the floor, or the parts of a model lit alike
  if (AEntity.RenderFx and RF_LIGHTING_ORIGIN) <> 0 then
    LOrigin := AEntity.LightingOrigin
  else
    LOrigin := AEntity.Origin;

  // without a world (menus, the icons of the HUD) only the dynamic lights are added to a fixed light
  if ((ARefDef.RdFlags and RDF_NOWORLDMODEL) = 0) and (Length(FGrid.Data) > 0) then
    SampleGrid(LOrigin, LAmbient, LDirected, LSampled)
  else
  begin
    LAdd := FIdentityLight * NoWorldLight;
    for LAxis := 0 to 2 do
    begin
      LAmbient[LAxis] := LAdd;
      LDirected[LAxis] := LAdd;
    end;
    LSampled := FSunDirection;
  end;

  LAdd := FIdentityLight * MinimumLight;
  for LAxis := 0 to 2 do
    LAmbient[LAxis] := LAmbient[LAxis] + LAdd;

  // the dynamic lights turn the direction towards themselves
  LDistance := TQ3VectorMath.Length(LDirected);
  LDirection := TQ3VectorMath.Scale(LSampled, LDistance);
  for LIndex := 0 to High(ADlights) do
  begin
    LToLight := TQ3VectorMath.Subtract(ADlights[LIndex].Origin, LOrigin);
    LDistance := TQ3VectorMath.Normalize(LToLight);
    LSquare := ADlights[LIndex].Radius * ADlights[LIndex].Radius;
    LPower := DlightAtRadius * LSquare;
    if LDistance < DlightMinimumRadius then
      LDistance := DlightMinimumRadius;
    LSquare := LDistance * LDistance;
    LAdd := LPower / LSquare;
    LDirected := TQ3VectorMath.MultiplyAdd(LDirected, LAdd, ADlights[LIndex].Color);
    LDirection := TQ3VectorMath.MultiplyAdd(LDirection, LAdd, LToLight);
  end;

  for LAxis := 0 to 2 do
    if LAmbient[LAxis] > FIdentityLightByte then
      LAmbient[LAxis] := FIdentityLightByte;

  AShading.AmbientLight := LAmbient;
  AShading.DirectedLight := LDirected;
  // the alpha is opaque: it is what the vertices that face away take
  AShading.AmbientLightInt := $FF000000;
  for LAxis := 0 to 2 do
    AShading.AmbientLightInt := AShading.AmbientLightInt or
      (Cardinal(TQ3CMath.FloatToInt(LAmbient[LAxis]) and $FF) shl (LAxis * 8));

  TQ3VectorMath.Normalize(LDirection);
  for LAxis := 0 to 2 do
    AShading.LightDirection[LAxis] := TQ3VectorMath.Dot(LDirection, AEntity.Axis[LAxis]);
end;

end.
