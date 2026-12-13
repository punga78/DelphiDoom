{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - TIdAngles, the Euler angles         }
{                                                                              }
{  Port of idAngles (idlib\math\Angles.h and Angles.cpp) of the Doom 3 GPL     }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. Based on the Doom 3 GPL Source Code (id Software).                 }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit DelphiDoom.MathCore.Float.Angles;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>
  ///   Euler angles in degrees (idAngles): pitch (up and down), yaw (left and right) and roll
  ///   (fall over), three Single, 12 bytes. The conversions to matrix, quaternion and rotation
  ///   are in <c>TIdRotationConversions</c> (the types refer to each other, which units cannot).
  /// </summary>
  TIdAngles = record
    Pitch: Single;
    Yaw: Single;
    Roll: Single;
  private
    function GetItem(const AIndex: Integer): Single;
    procedure SetItem(const AIndex: Integer; const AValue: Single);
  public
    /// <summary>The angles from pitch, yaw and roll in degrees</summary>
    class function Create(const APitch, AYaw, ARoll: Single): TIdAngles; static;
    /// <summary>idAngles( const idVec3 &amp; ): the three components of the vector</summary>
    class function FromVec3(const AVector: TIdVec3): TIdAngles; static;
    /// <summary>Sets pitch, yaw and roll</summary>
    procedure SetValues(const APitch, AYaw, ARoll: Single);
    /// <summary>Sets every component to zero</summary>
    procedure Zero;
    /// <summary>Component 0 (pitch), 1 (yaw) or 2 (roll)</summary>
    property Items[const AIndex: Integer]: Single read GetItem write SetItem; default;
    /// <summary>Negates the angles; in general this is not the inverse rotation</summary>
    class operator Negative(const AValue: TIdAngles): TIdAngles;
    /// <summary>The sum ALeft + ARight, component by component</summary>
    class operator Add(const ALeft, ARight: TIdAngles): TIdAngles;
    /// <summary>The difference ALeft - ARight, component by component</summary>
    class operator Subtract(const ALeft, ARight: TIdAngles): TIdAngles;
    /// <summary>ALeft scaled by ARight</summary>
    class operator Multiply(const ALeft: TIdAngles; const ARight: Single): TIdAngles;
    /// <summary>ARight scaled by ALeft</summary>
    class operator Multiply(const ALeft: Single; const ARight: TIdAngles): TIdAngles;
    /// <summary>Multiplies by the reciprocal, as the original (not a division per component)</summary>
    class operator Divide(const ALeft: TIdAngles; const ARight: Single): TIdAngles;
    /// <summary>True if the two values are exactly equal</summary>
    class operator Equal(const ALeft, ARight: TIdAngles): Boolean;
    /// <summary>True if the two values differ</summary>
    class operator NotEqual(const ALeft, ARight: TIdAngles): Boolean;
    /// <summary>True if no component differs from the one of AOther by more than AEpsilon</summary>
    function Compare(const AOther: TIdAngles; const AEpsilon: Single): Boolean;
    /// <summary>Normalises to [0, 360)</summary>
    procedure Normalize360;
    /// <summary>Normalises to (-180, 180]</summary>
    procedure Normalize180;
    /// <summary>Limits each angle to the range AMin to AMax</summary>
    procedure Clamp(const AMin, AMax: TIdAngles);
    /// <summary>The number of Single components of the value</summary>
    function GetDimension: Integer;
    /// <summary>The forward, right and up vectors (idAngles::ToVectors)</summary>
    procedure ToVectors(out AForward, ARight, AUp: TIdVec3);
    /// <summary>The unit vector pointing forward with these angles</summary>
    function ToForward: TIdVec3;
    /// <summary>The components as text, with APrecision decimals</summary>
    function ToString(const APrecision: Integer = 2): AnsiString;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Text.Strings;

{ TIdAngles }

class function TIdAngles.Create(const APitch, AYaw, ARoll: Single): TIdAngles;
begin
  Result.Pitch := APitch;
  Result.Yaw := AYaw;
  Result.Roll := ARoll;
end;

class function TIdAngles.FromVec3(const AVector: TIdVec3): TIdAngles;
begin
  Result.Pitch := AVector.X;
  Result.Yaw := AVector.Y;
  Result.Roll := AVector.Z;
end;

procedure TIdAngles.SetValues(const APitch, AYaw, ARoll: Single);
begin
  Pitch := APitch;
  Yaw := AYaw;
  Roll := ARoll;
end;

procedure TIdAngles.Zero;
begin
  Pitch := 0.0;
  Yaw := 0.0;
  Roll := 0.0;
end;

function TIdAngles.GetItem(const AIndex: Integer): Single;
begin
  Result := PSingle(PByte(@Pitch) + AIndex * SizeOf(Single))^;
end;

procedure TIdAngles.SetItem(const AIndex: Integer; const AValue: Single);
begin
  PSingle(PByte(@Pitch) + AIndex * SizeOf(Single))^ := AValue;
end;

class operator TIdAngles.Negative(const AValue: TIdAngles): TIdAngles;
begin
  Result.Pitch := -AValue.Pitch;
  Result.Yaw := -AValue.Yaw;
  Result.Roll := -AValue.Roll;
end;

class operator TIdAngles.Add(const ALeft, ARight: TIdAngles): TIdAngles;
begin
  Result.Pitch := ALeft.Pitch + ARight.Pitch;
  Result.Yaw := ALeft.Yaw + ARight.Yaw;
  Result.Roll := ALeft.Roll + ARight.Roll;
end;

class operator TIdAngles.Subtract(const ALeft, ARight: TIdAngles): TIdAngles;
begin
  Result.Pitch := ALeft.Pitch - ARight.Pitch;
  Result.Yaw := ALeft.Yaw - ARight.Yaw;
  Result.Roll := ALeft.Roll - ARight.Roll;
end;

class operator TIdAngles.Multiply(const ALeft: TIdAngles; const ARight: Single): TIdAngles;
begin
  Result.Pitch := ALeft.Pitch * ARight;
  Result.Yaw := ALeft.Yaw * ARight;
  Result.Roll := ALeft.Roll * ARight;
end;

class operator TIdAngles.Multiply(const ALeft: Single; const ARight: TIdAngles): TIdAngles;
begin
  Result.Pitch := ALeft * ARight.Pitch;
  Result.Yaw := ALeft * ARight.Yaw;
  Result.Roll := ALeft * ARight.Roll;
end;

class operator TIdAngles.Divide(const ALeft: TIdAngles; const ARight: Single): TIdAngles;
var
  LInverse: Single;
begin
  LInverse := 1.0 / ARight;
  Result.Pitch := ALeft.Pitch * LInverse;
  Result.Yaw := ALeft.Yaw * LInverse;
  Result.Roll := ALeft.Roll * LInverse;
end;

class operator TIdAngles.Equal(const ALeft, ARight: TIdAngles): Boolean;
begin
  Result := (ALeft.Pitch = ARight.Pitch) and (ALeft.Yaw = ARight.Yaw) and (ALeft.Roll = ARight.Roll);
end;

class operator TIdAngles.NotEqual(const ALeft, ARight: TIdAngles): Boolean;
begin
  Result := not (ALeft = ARight);
end;

function TIdAngles.Compare(const AOther: TIdAngles; const AEpsilon: Single): Boolean;
begin
  Result := False;
  if TIdMath.Fabs(Pitch - AOther.Pitch) > AEpsilon then
    Exit;
  if TIdMath.Fabs(Yaw - AOther.Yaw) > AEpsilon then
    Exit;
  if TIdMath.Fabs(Roll - AOther.Roll) > AEpsilon then
    Exit;
  Result := True;
end;

procedure TIdAngles.Normalize360;
var
  LIndex: Integer;
  LValue: Single;
begin
  for LIndex := 0 to 2 do
  begin
    LValue := Items[LIndex];
    if (LValue >= 360.0) or (LValue < 0.0) then
    begin
      LValue := LValue - TIdMath.Floor(LValue / 360.0) * 360.0;
      if LValue >= 360.0 then
        LValue := LValue - 360.0;
      if LValue < 0.0 then
        LValue := LValue + 360.0;
      Items[LIndex] := LValue;
    end;
  end;
end;

procedure TIdAngles.Normalize180;
begin
  Normalize360;
  if Pitch > 180.0 then
    Pitch := Pitch - 360.0;
  if Yaw > 180.0 then
    Yaw := Yaw - 360.0;
  if Roll > 180.0 then
    Roll := Roll - 360.0;
end;

procedure TIdAngles.Clamp(const AMin, AMax: TIdAngles);
begin
  if Pitch < AMin.Pitch then
    Pitch := AMin.Pitch
  else if Pitch > AMax.Pitch then
    Pitch := AMax.Pitch;
  if Yaw < AMin.Yaw then
    Yaw := AMin.Yaw
  else if Yaw > AMax.Yaw then
    Yaw := AMax.Yaw;
  if Roll < AMin.Roll then
    Roll := AMin.Roll
  else if Roll > AMax.Roll then
    Roll := AMax.Roll;
end;

function TIdAngles.GetDimension: Integer;
begin
  Result := 3;
end;

procedure TIdAngles.ToVectors(out AForward, ARight, AUp: TIdVec3);
var
  LSinRoll, LSinPitch, LSinYaw, LCosRoll, LCosPitch, LCosYaw: Single;
begin
  TIdMath.SinCos(Yaw * ID_DEG2RAD, LSinYaw, LCosYaw);
  TIdMath.SinCos(Pitch * ID_DEG2RAD, LSinPitch, LCosPitch);
  TIdMath.SinCos(Roll * ID_DEG2RAD, LSinRoll, LCosRoll);
  AForward.SetValues(LCosPitch * LCosYaw, LCosPitch * LSinYaw, -LSinPitch);
  ARight.SetValues(
    -LSinRoll * LSinPitch * LCosYaw + LCosRoll * LSinYaw,
    -LSinRoll * LSinPitch * LSinYaw + -LCosRoll * LCosYaw,
    -LSinRoll * LCosPitch);
  AUp.SetValues(
    LCosRoll * LSinPitch * LCosYaw + -LSinRoll * -LSinYaw,
    LCosRoll * LSinPitch * LSinYaw + -LSinRoll * LCosYaw,
    LCosRoll * LCosPitch);
end;

function TIdAngles.ToForward: TIdVec3;
var
  LSinPitch, LSinYaw, LCosPitch, LCosYaw: Single;
begin
  TIdMath.SinCos(Yaw * ID_DEG2RAD, LSinYaw, LCosYaw);
  TIdMath.SinCos(Pitch * ID_DEG2RAD, LSinPitch, LCosPitch);
  Result.SetValues(LCosPitch * LCosYaw, LCosPitch * LSinYaw, -LSinPitch);
end;

function TIdAngles.ToString(const APrecision: Integer): AnsiString;
begin
  Result := TIdStrings.FloatArrayToString([Pitch, Yaw, Roll], APrecision);
end;

end.
