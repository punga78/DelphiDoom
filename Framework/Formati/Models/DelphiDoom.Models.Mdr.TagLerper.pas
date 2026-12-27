{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: the tags   }
{  (R_GetAnimTag and the MOD_MDR branch of R_LerpTag of                        }
{  renderergl1\tr_model.c). Based on ioquake3, itself based on the Quake III   }
{  Arena GPL Source Code. Copyright (C) 1999-2005 Id Software, Inc. and the    }
{  ioquake3 contributors. This unit is derived from that source code and is    }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Mdr.TagLerper;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  DelphiDoom.Models.Mdr.Types, DelphiDoom.Models.Mdr.Intf, DelphiDoom.Models.MdrTagLerper.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>
  ///   R_GetAnimTag: the tag is the matrix of its bone in the frame, transposed into the axes, its fourth column the
  ///   origin; R_LerpTag lerps two of them and normalizes the axes (VectorNormalize). No state
  /// </summary>
  TMdrTagLerper = class(TInterfacedObject, IMdrTagLerper)
  strict private
    class function GetAnimTag(const AModel: IMdrModel; AFrame: Integer; const ATagName: AnsiString;
      out ATag: TQ3Orientation): Boolean; static;
  public
    /// <inheritdoc/>
    function LerpTag(const AModel: IMdrModel; AStartFrame, AEndFrame: Integer; AFraction: Single;
      const ATagName: AnsiString; out ATag: TQ3Orientation): Boolean;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Patch.VertexMath, DelphiDoom.Models.Q3Player.FloatMath;

class function TMdrTagLerper.GetAnimTag(const AModel: IMdrModel; AFrame: Integer; const ATagName: AnsiString;
  out ATag: TQ3Orientation): Boolean;
var
  LIndex, LRow, LColumn, LBase: Integer;
  LFrame: TMdrFrame;
  LTag: TMdrTag;
begin
  Result := False;
  ATag := Default(TQ3Orientation);
  // it is possible to have a bad frame while changing models, so don't error
  if AFrame >= AModel.NumFrames then
    AFrame := AModel.NumFrames - 1;
  if AFrame < 0 then
    Exit;
  for LIndex := 0 to AModel.NumTags - 1 do
  begin
    LTag := AModel.Tags[LIndex];
    if LTag.Name = ATagName then
    begin
      LFrame := AModel.Frames[AFrame];
      LBase := LTag.BoneIndex * MDR_BONE_FLOATS;
      for LRow := 0 to 2 do
      begin
        for LColumn := 0 to 2 do
          ATag.Axis[LRow][LColumn] := LFrame.Bones[LBase + LColumn * 4 + LRow];
        ATag.Origin[LRow] := LFrame.Bones[LBase + LRow * 4 + 3];
      end;
      Exit(True);
    end;
  end;
end;

function TMdrTagLerper.LerpTag(const AModel: IMdrModel; AStartFrame, AEndFrame: Integer; AFraction: Single;
  const ATagName: AnsiString; out ATag: TQ3Orientation): Boolean;
var
  LStart, LEnd: TQ3Orientation;
  LFrontLerp, LBackLerp, LFirst, LSecond: Single;
  LComponent, LAxis: Integer;
begin
  Result := False;
  TQ3FloatMath.AxisClear(ATag.Axis);
  ATag.Origin.Zero;
  if not Assigned(AModel) then
    Exit;
  if not GetAnimTag(AModel, AStartFrame, ATagName, LStart) or not GetAnimTag(AModel, AEndFrame, ATagName, LEnd) then
    Exit;
  LFrontLerp := AFraction;
  LBackLerp := 1.0 - AFraction;
  for LComponent := 0 to 2 do
  begin
    LFirst := LStart.Origin[LComponent] * LBackLerp;
    LSecond := LEnd.Origin[LComponent] * LFrontLerp;
    ATag.Origin[LComponent] := LFirst + LSecond;
    for LAxis := 0 to 2 do
    begin
      LFirst := LStart.Axis[LAxis][LComponent] * LBackLerp;
      LSecond := LEnd.Axis[LAxis][LComponent] * LFrontLerp;
      ATag.Axis[LAxis][LComponent] := LFirst + LSecond;
    end;
  end;
  TPatchVertexMath.Normalize(ATag.Axis[0]);
  TPatchVertexMath.Normalize(ATag.Axis[1]);
  TPatchVertexMath.Normalize(ATag.Axis[2]);
  Result := True;
end;

end.
