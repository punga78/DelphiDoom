{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: the        }
{  skinning (RB_MDRSurfaceAnim of renderergl1\tr_animation.c). Based on        }
{  ioquake3, itself based on the Quake III Arena GPL Source Code. Copyright    }
{  (C) 1999-2005 Id Software, Inc. and the ioquake3 contributors. This unit is }
{  derived from that source code and is therefore available under the GNU     }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Mdr.Skinner;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Models.Mdr.Types, DelphiDoom.Models.Mdr.Intf, DelphiDoom.Models.MdrSkinner.Intf;

type
  /// <summary>
  ///   RB_MDRSurfaceAnim: lerp of the bone matrices and weighted sum of the vertexes. Every intermediate result is a
  ///   Single, as with the SSE of the C that made the golden. The work array of the lerped bones grows with the model
  ///   (the C has MDR_MAX_BONES on the stack and writes past it for a larger model), so one instance belongs to one
  ///   thread
  /// </summary>
  TMdrSkinner = class(TInterfacedObject, IMdrSkinner)
  strict private
    FBones: TArray<Single>;
    procedure LerpBones(const ABones, AOldBones: TArray<Single>; ABackLerp: Single);
    class function Dot(AMatrix: PSingle; const AVector: TMdrVector): Single; static;
  public
    /// <inheritdoc/>
    procedure Skin(const AModel: IMdrModel; ALod, ASurface, AFrame, AOldFrame: Integer; ABackLerp: Single;
      var AXyz, ANormal: array of Single; AFirstVertex: Integer);
  end;

implementation

procedure TMdrSkinner.LerpBones(const ABones, AOldBones: TArray<Single>; ABackLerp: Single);
var
  LIndex: Integer;
  LFrontLerp, LNew, LOld: Single;
begin
  if Length(FBones) < Length(ABones) then
    SetLength(FBones, Length(ABones));
  LFrontLerp := 1.0 - ABackLerp;
  for LIndex := 0 to High(ABones) do
  begin
    LNew := LFrontLerp * ABones[LIndex];
    LOld := ABackLerp * AOldBones[LIndex];
    FBones[LIndex] := LNew + LOld;
  end;
end;

class function TMdrSkinner.Dot(AMatrix: PSingle; const AVector: TMdrVector): Single;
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

procedure TMdrSkinner.Skin(const AModel: IMdrModel; ALod, ASurface, AFrame, AOldFrame: Integer; ABackLerp: Single;
  var AXyz, ANormal: array of Single; AFirstVertex: Integer);
var
  LLod: TMdrLod;
  LSurface: TMdrSurface;
  LFrame: TMdrFrame;
  LBones, LRow: PSingle;
  LVertex, LWeight, LAxis, LBase: Integer;
  LPosition, LDirection: TMdrVector;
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
  // don't lerp if lerping off, or this is the only frame, or the last frame
  if AOldFrame = AFrame then
    ABackLerp := 0;
  LFrame := AModel.Frames[AFrame];
  LBones := PSingle(LFrame.Bones);
  if ABackLerp <> 0 then
  begin
    LerpBones(LFrame.Bones, AModel.Frames[AOldFrame].Bones, ABackLerp);
    LBones := PSingle(FBones);
  end;
  for LVertex := 0 to High(LSurface.Vertexes) do
  begin
    LPosition := Default(TMdrVector);
    LDirection := Default(TMdrVector);
    for LWeight := LSurface.Vertexes[LVertex].FirstWeight to LSurface.Vertexes[LVertex].FirstWeight +
      LSurface.Vertexes[LVertex].NumWeights - 1 do
    begin
      LRow := LBones;
      Inc(LRow, LSurface.Weights[LWeight].BoneIndex * MDR_BONE_FLOATS);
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
