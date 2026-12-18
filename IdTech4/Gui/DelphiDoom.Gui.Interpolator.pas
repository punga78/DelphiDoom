{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - the interpolation of a transition                 }
{                                                                              }
{  Port of idlib (id Software, Doom 3, GPL v3): math\Interpolate.h             }
{  (idInterpolateAccelDecelLinear<idVec4>) and math\Extrapolate.h              }
{  (idExtrapolate<idVec4>, the none, linear, accel and decel modes).           }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Interpolator;

interface

uses
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.Gui.SaveStream;

type
  /// <summary>EXTRAPOLATION_NONE, LINEAR, ACCELLINEAR and DECELLINEAR (the sine modes are not used by the GUI)</summary>
  TGuiExtrapolation = (exNone, exLinear, exAccelLinear, exDecelLinear);

  /// <summary>
  ///   idInterpolateAccelDecelLinear of idVec4: a value that goes from a start to an end value in a
  ///   duration, with an acceleration and a deceleration time. It keeps the state of the original
  ///   (the current phase), so <c>GetCurrentValue</c> is not a pure function of the time.
  /// </summary>
  TGuiInterpolator = class
  strict private
    FStartTime: Single;
    FAccelTime: Single;
    FLinearTime: Single;
    FDecelTime: Single;
    FStartValue: TIdVec4;
    FEndValue: TIdVec4;
    // idExtrapolate
    FExtrapolation: TGuiExtrapolation;
    FExStartTime: Single;
    FExDuration: Single;
    FExStartValue: TIdVec4;
    FExBaseSpeed: TIdVec4;
    FExSpeed: TIdVec4;
    FCurrentTime: Single;
    FCurrentValue: TIdVec4;
    procedure ExtrapolateInit(const AStartTime, ADuration: Single; const AStartValue, ABaseSpeed, ASpeed: TIdVec4;
      const AExtrapolation: TGuiExtrapolation);
    function ExtrapolateValue(ATime: Single): TIdVec4;
    procedure SetPhase(const ATime: Single);
  public
    /// <summary>
    ///   Creates an interpolator with zero values and no extrapolation; call <c>Init</c> before reading it.
    /// </summary>
    constructor Create;
    /// <summary>Init: a duration of zero or less leaves the times as given and no extrapolation</summary>
    procedure Init(const AStartTime, AAccelTime, ADecelTime, ADuration: Single; const AStartValue,
      AEndValue: TIdVec4);
    /// <summary>
    ///   The value at <c>ATime</c> (milliseconds, the same clock as <c>Init</c>): the start value before the
    ///   start, the end value after the end. It moves to the phase (accelerate, linear, decelerate) that
    ///   contains the time and caches the last answer, so it is not a pure function of time.
    /// </summary>
    function GetCurrentValue(const ATime: Single): TIdVec4;
    /// <summary>
    ///   True when <c>ATime</c> has reached the start time plus the acceleration, linear and deceleration
    ///   times.
    /// </summary>
    function IsDone(const ATime: Single): Boolean;
    /// <summary>The state of the interpolation (the interpolator and the extrapolation inside it) to the save game</summary>
    procedure WriteToSaveGame(const AWriter: TGuiSaveWriter);
    /// <summary>
    ///   Reads the state written by <c>WriteToSaveGame</c>, in the same order. Raises
    ///   <c>EGuiSaveException</c> if the extrapolation mode is not one of the four known.
    /// </summary>
    procedure ReadFromSaveGame(const AReader: TGuiSaveReader);
    /// <summary>Copies the whole state of another interpolator</summary>
    procedure Assign(const AOther: TGuiInterpolator);
    /// <summary>The value the interpolation ends at, as passed to <c>Init</c>.</summary>
    property EndValue: TIdVec4 read FEndValue;
    /// <summary>The value the interpolation starts from, as passed to <c>Init</c>.</summary>
    property StartValue: TIdVec4 read FStartValue;
  end;

implementation

const
  STheSaveGameHasAnExtrapolation = 'the save game has an extrapolation of %d';

constructor TGuiInterpolator.Create;
begin
  inherited Create;
  FExtrapolation := exNone;
  FStartValue.Zero;
  FEndValue.Zero;
  FExStartValue.Zero;
  FExBaseSpeed.Zero;
  FExSpeed.Zero;
  FCurrentTime := -1;
  FCurrentValue.Zero;
end;

procedure TGuiInterpolator.ExtrapolateInit(const AStartTime, ADuration: Single; const AStartValue, ABaseSpeed,
  ASpeed: TIdVec4; const AExtrapolation: TGuiExtrapolation);
begin
  FExtrapolation := AExtrapolation;
  FExStartTime := AStartTime;
  FExDuration := ADuration;
  FExStartValue := AStartValue;
  FExBaseSpeed := ABaseSpeed;
  FExSpeed := ASpeed;
  FCurrentTime := -1;
  FCurrentValue := AStartValue;
end;

function TGuiInterpolator.ExtrapolateValue(ATime: Single): TIdVec4;
var
  LDelta: Single;
  LS: Single;
begin
  if ATime = FCurrentTime then
    Exit(FCurrentValue);
  FCurrentTime := ATime;
  if ATime < FExStartTime then
    Exit(FExStartValue);
  if ATime > FExStartTime + FExDuration then
    ATime := FExStartTime + FExDuration;
  case FExtrapolation of
    exNone:
      begin
        LDelta := (ATime - FExStartTime) * 0.001;
        FCurrentValue := FExStartValue + FExBaseSpeed * LDelta;
      end;
    exLinear:
      begin
        LDelta := (ATime - FExStartTime) * 0.001;
        FCurrentValue := FExStartValue + (FExBaseSpeed + FExSpeed) * LDelta;
      end;
    exAccelLinear:
      begin
        if FExDuration = 0 then
          FCurrentValue := FExStartValue
        else
        begin
          LDelta := (ATime - FExStartTime) / FExDuration;
          LS := (0.5 * LDelta * LDelta) * (FExDuration * 0.001);
          FCurrentValue := FExStartValue + FExBaseSpeed * LDelta + FExSpeed * LS;
        end;
      end;
    exDecelLinear:
      begin
        if FExDuration = 0 then
          FCurrentValue := FExStartValue
        else
        begin
          LDelta := (ATime - FExStartTime) / FExDuration;
          LS := (LDelta - (0.5 * LDelta * LDelta)) * (FExDuration * 0.001);
          FCurrentValue := FExStartValue + FExBaseSpeed * LDelta + FExSpeed * LS;
        end;
      end;
  end;
  Result := FCurrentValue;
end;

procedure TGuiInterpolator.Init(const AStartTime, AAccelTime, ADecelTime, ADuration: Single; const AStartValue,
  AEndValue: TIdVec4);
var
  LSpeed: TIdVec4;
  LZero: TIdVec4;
begin
  FStartTime := AStartTime;
  FAccelTime := AAccelTime;
  FDecelTime := ADecelTime;
  FStartValue := AStartValue;
  FEndValue := AEndValue;
  if ADuration <= 0.0 then
    Exit;
  if FAccelTime + FDecelTime > ADuration then
  begin
    FAccelTime := FAccelTime * ADuration / (FAccelTime + FDecelTime);
    FDecelTime := ADuration - FAccelTime;
  end;
  FLinearTime := ADuration - FAccelTime - FDecelTime;
  LSpeed := (AEndValue - AStartValue) * (1000.0 / (FLinearTime + (FAccelTime + FDecelTime) * 0.5));
  LZero.Zero;
  if FAccelTime <> 0 then
    ExtrapolateInit(AStartTime, FAccelTime, AStartValue, LZero, LSpeed, exAccelLinear)
  else if FLinearTime <> 0 then
    ExtrapolateInit(AStartTime, FLinearTime, AStartValue, LZero, LSpeed, exLinear)
  else
    ExtrapolateInit(AStartTime, FDecelTime, AStartValue, LZero, LSpeed, exDecelLinear);
end;

procedure TGuiInterpolator.SetPhase(const ATime: Single);
var
  LDelta: Single;
begin
  LDelta := ATime - FStartTime;
  if LDelta < FAccelTime then
  begin
    if FExtrapolation <> exAccelLinear then
      ExtrapolateInit(FStartTime, FAccelTime, FStartValue, FExBaseSpeed, FExSpeed, exAccelLinear);
  end
  else if LDelta < FAccelTime + FLinearTime then
  begin
    if FExtrapolation <> exLinear then
      ExtrapolateInit(FStartTime + FAccelTime, FLinearTime, FStartValue + FExSpeed * (FAccelTime * 0.001 * 0.5),
        FExBaseSpeed, FExSpeed, exLinear);
  end
  else if FExtrapolation <> exDecelLinear then
    ExtrapolateInit(FStartTime + FAccelTime + FLinearTime, FDecelTime,
      FEndValue - (FExSpeed * (FDecelTime * 0.001 * 0.5)), FExBaseSpeed, FExSpeed, exDecelLinear);
end;

function TGuiInterpolator.GetCurrentValue(const ATime: Single): TIdVec4;
begin
  SetPhase(ATime);
  Result := ExtrapolateValue(ATime);
end;

procedure TGuiInterpolator.WriteToSaveGame(const AWriter: TGuiSaveWriter);
  procedure PutVec(const AValue: TIdVec4);
  begin
    AWriter.WriteFloat(AValue.X);
    AWriter.WriteFloat(AValue.Y);
    AWriter.WriteFloat(AValue.Z);
    AWriter.WriteFloat(AValue.W);
  end;
begin
  AWriter.WriteFloat(FStartTime);
  AWriter.WriteFloat(FAccelTime);
  AWriter.WriteFloat(FLinearTime);
  AWriter.WriteFloat(FDecelTime);
  PutVec(FStartValue);
  PutVec(FEndValue);
  AWriter.WriteInt(Ord(FExtrapolation));
  AWriter.WriteFloat(FExStartTime);
  AWriter.WriteFloat(FExDuration);
  PutVec(FExStartValue);
  PutVec(FExBaseSpeed);
  PutVec(FExSpeed);
  AWriter.WriteFloat(FCurrentTime);
  PutVec(FCurrentValue);
end;

procedure TGuiInterpolator.Assign(const AOther: TGuiInterpolator);
begin
  FStartTime := AOther.FStartTime;
  FAccelTime := AOther.FAccelTime;
  FLinearTime := AOther.FLinearTime;
  FDecelTime := AOther.FDecelTime;
  FStartValue := AOther.FStartValue;
  FEndValue := AOther.FEndValue;
  FExtrapolation := AOther.FExtrapolation;
  FExStartTime := AOther.FExStartTime;
  FExDuration := AOther.FExDuration;
  FExStartValue := AOther.FExStartValue;
  FExBaseSpeed := AOther.FExBaseSpeed;
  FExSpeed := AOther.FExSpeed;
  FCurrentTime := AOther.FCurrentTime;
  FCurrentValue := AOther.FCurrentValue;
end;

procedure TGuiInterpolator.ReadFromSaveGame(const AReader: TGuiSaveReader);
  function GetVec: TIdVec4;
  begin
    Result.X := AReader.ReadFloat;
    Result.Y := AReader.ReadFloat;
    Result.Z := AReader.ReadFloat;
    Result.W := AReader.ReadFloat;
  end;
var
  LMode: Integer;
begin
  FStartTime := AReader.ReadFloat;
  FAccelTime := AReader.ReadFloat;
  FLinearTime := AReader.ReadFloat;
  FDecelTime := AReader.ReadFloat;
  FStartValue := GetVec;
  FEndValue := GetVec;
  LMode := AReader.ReadInt;
  if (LMode < Ord(Low(TGuiExtrapolation))) or (LMode > Ord(High(TGuiExtrapolation))) then
    raise EGuiSaveException.CreateFmt(STheSaveGameHasAnExtrapolation, [LMode]);
  FExtrapolation := TGuiExtrapolation(LMode);
  FExStartTime := AReader.ReadFloat;
  FExDuration := AReader.ReadFloat;
  FExStartValue := GetVec;
  FExBaseSpeed := GetVec;
  FExSpeed := GetVec;
  FCurrentTime := AReader.ReadFloat;
  FCurrentValue := GetVec;
end;

function TGuiInterpolator.IsDone(const ATime: Single): Boolean;
begin
  Result := ATime >= FStartTime + FAccelTime + FLinearTime + FDecelTime;
end;

end.
