{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MD4 skeletal models: the skinning           }
{  Based on the Quake III Arena GPL Source Code (id Software).                 }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md4.Skinner;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Models.Md4.Types, DelphiDoom.Models.Md4.Intf,
  DelphiDoom.Models.Md4Skinner.Intf;

type
  /// <summary>
  ///   RB_SurfaceAnim: lerp of the bone matrices and weighted sum of the vertexes. Every intermediate result is a
  ///   Single, as with the SSE of the C that made the golden. Keeps only the work array of the lerped bones, so one
  ///   instance belongs to one thread
  /// </summary>
  TMd4Skinner = class(TInterfacedObject, IMd4Skinner)
  strict private
    FBones: array[0..MD4_MAX_BONES * MD4_BONE_FLOATS - 1] of Single;
    procedure LerpBones(const ABones, AOldBones: TArray<Single>; ABackLerp: Single);
    class function Dot(AMatrix: PSingle; const AVector: TMd4Vector): Single; static;
  public
    /// <inheritdoc/>
    procedure Skin(const AModel: IMd4Model; ALod, ASurface, AFrame, AOldFrame: Integer; ABackLerp: Single;
      var AXyz, ANormal: array of Single; AFirstVertex: Integer);
  end;

implementation

procedure TMd4Skinner.LerpBones(const ABones, AOldBones: TArray<Single>; ABackLerp: Single);
var
  LIndex: Integer;
  LFrontLerp, LNew, LOld: Single;
begin
  LFrontLerp := 1.0 - ABackLerp;
  for LIndex := 0 to High(ABones) do
  begin
    LNew := LFrontLerp * ABones[LIndex];
    LOld := ABackLerp * AOldBones[LIndex];
    FBones[LIndex] := LNew + LOld;
  end;
end;

class function TMd4Skinner.Dot(AMatrix: PSingle; const AVector: TMd4Vector): Single;
var
  LFirst, LSecond, LThird, LSum: Single;
  LElement: PSingle;
begin
  LElement := AMatrix;
  LFirst := LElement^ * AVector[0];
  Inc(LElement);
  LSecond := LElement^ * AVector[1];
  Inc(LElement);
  LThird := LElement^ * AVector[2];
  LSum := LFirst + LSecond;
  Result := LSum + LThird;
end;

procedure TMd4Skinner.Skin(const AModel: IMd4Model; ALod, ASurface, AFrame, AOldFrame: Integer; ABackLerp: Single;
  var AXyz, ANormal: array of Single; AFirstVertex: Integer);
var
  LLod: TMd4Lod;
  LSurface: TMd4Surface;
  LFrame: TMd4Frame;
  LBones, LRow: PSingle;
  LVertex, LWeight, LAxis, LBase: Integer;
  LPosition, LDirection: TMd4Vector;
  LDot, LMoved, LProduct: Single;
begin
  if not Assigned(AModel) then
    raise EArgumentNilException.Create('AModel');
  LLod := AModel.Lods[ALod];
  if (ASurface < 0) or (ASurface > High(LLod.Surfaces)) then
    raise EArgumentOutOfRangeException.Create('ASurface');
  LSurface := LLod.Surfaces[ASurface];
  if (AFirstVertex < 0) or ((AFirstVertex + Length(LSurface.Vertexes)) * 4 > Length(AXyz)) or
    ((AFirstVertex + Length(LSurface.Vertexes)) * 4 > Length(ANormal)) then
    raise EArgumentOutOfRangeException.Create('AFirstVertex');
  if AOldFrame = AFrame then
    ABackLerp := 0;
  LFrame := AModel.Frames[AFrame];
  LBones := PSingle(LFrame.Bones);
  if ABackLerp <> 0 then
  begin
    LerpBones(LFrame.Bones, AModel.Frames[AOldFrame].Bones, ABackLerp);
    LBones := @FBones[0];
  end;
  for LVertex := 0 to High(LSurface.Vertexes) do
  begin
    LPosition := Default(TMd4Vector);
    LDirection := Default(TMd4Vector);
    for LWeight := LSurface.Vertexes[LVertex].FirstWeight to LSurface.Vertexes[LVertex].FirstWeight +
      LSurface.Vertexes[LVertex].NumWeights - 1 do
    begin
      LRow := LBones;
      Inc(LRow, LSurface.Weights[LWeight].BoneIndex * MD4_BONE_FLOATS);
      for LAxis := 0 to 2 do
      begin
        LDot := Dot(LRow, LSurface.Weights[LWeight].Offset);
        Inc(LRow, 3);
        LMoved := LDot + LRow^;
        LProduct := LSurface.Weights[LWeight].BoneWeight * LMoved;
        LPosition[LAxis] := LPosition[LAxis] + LProduct;
        Dec(LRow, 3);
        LDot := Dot(LRow, LSurface.Vertexes[LVertex].Normal);
        LProduct := LSurface.Weights[LWeight].BoneWeight * LDot;
        LDirection[LAxis] := LDirection[LAxis] + LProduct;
        Inc(LRow, 4);
      end;
    end;
    LBase := (AFirstVertex + LVertex) * 4;
    for LAxis := 0 to 2 do
    begin
      AXyz[LBase + LAxis] := LPosition[LAxis];
      ANormal[LBase + LAxis] := LDirection[LAxis];
    end;
  end;
end;

end.
