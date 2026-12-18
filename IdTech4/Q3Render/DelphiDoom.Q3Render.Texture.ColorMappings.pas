{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the brightness tables                      }
{                                                                              }
{  R_SetColorMappings of renderer\tr_image.c without the ramp of the screen.   }
{  Based on the Quake III Arena GPL Source Code (id Software). Copyright (C)   }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public        }
{  License, version 2 or (at your option) any later version.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Texture.ColorMappings;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Q3Render.Texture.Types;

type
  /// <summary>s_gammatable or s_intensitytable: a byte for each byte</summary>
  TQ3ColorTable = array[Byte] of Byte;

  /// <summary>What R_SetColorMappings leaves: tr.overbrightBits, the identity light, the cvars and the tables</summary>
  TQ3ColorMappingsResult = record
    /// <summary>tr.overbrightBits</summary>
    OverBrightBits: Integer;
    /// <summary>tr.identityLight</summary>
    IdentityLight: Single;
    /// <summary>tr.identityLightByte (truncated)</summary>
    IdentityLightByte: Integer;
    /// <summary>r_gamma after the limits (0.5..3)</summary>
    Gamma: Single;
    /// <summary>r_intensity after the limit (at least 1)</summary>
    Intensity: Single;
    /// <summary>The text of Cvar_Set("r_gamma"), empty when the value was inside the limits</summary>
    GammaText: AnsiString;
    /// <summary>Cvar_Set("r_intensity", "1"): the C does it whenever the value is not above 1</summary>
    IntensityReset: Boolean;
    /// <summary>GLimp_SetGamma would be called (the card has a ramp); this library never calls it</summary>
    SetsRamp: Boolean;
    /// <summary>s_gammatable, shifted by the overbright bits</summary>
    GammaTable: TQ3ColorTable;
    /// <summary>s_intensitytable</summary>
    IntensityTable: TQ3ColorTable;
  end;

  /// <summary>R_SetColorMappings as data: the caller writes the cvars back and keeps the tables</summary>
  // stile-ok: S05 record del risultato usato solo da questa classe
  TQ3ColorMappings = class sealed
  public
    const
      /// <summary>The limits of r_gamma</summary>
      MIN_GAMMA = 0.5;
      MAX_GAMMA = 3.0;
    /// <summary>R_SetColorMappings</summary>
    class function Compute(const AInput: TQ3ColorMappingsInput): TQ3ColorMappingsResult; static;
    /// <summary>s_gammatable of a gamma already inside its limits, shifted left by AShift and clamped to 255</summary>
    class function GammaTable(AGamma: Single; AShift: Integer): TQ3ColorTable; static;
    /// <summary>s_intensitytable of an intensity already at least 1</summary>
    class function IntensityTable(AIntensity: Single): TQ3ColorTable; static;
  end;

implementation

uses
  System.Math;

class function TQ3ColorMappings.GammaTable(AGamma: Single; AShift: Integer): TQ3ColorTable;
var
  LValue, LMapped: Integer;
  LBase, LExponent: Single;
begin
  for LValue := 0 to High(Byte) do
  begin
    if AGamma = 1 then
      LMapped := LValue
    else
    begin
      // i/255.0f and 1.0f/g are floats in the C, pow works in double
      LBase := LValue / High(Byte);
      LExponent := 1 / AGamma;
      LMapped := Trunc(High(Byte) * Power(Double(LBase), Double(LExponent)) + 0.5);
    end;
    LMapped := LMapped shl AShift;
    Result[LValue] := EnsureRange(LMapped, 0, High(Byte));
  end;
end;

class function TQ3ColorMappings.IntensityTable(AIntensity: Single): TQ3ColorTable;
var
  LValue: Integer;
  LScaled: Double;
begin
  for LValue := 0 to High(Byte) do
  begin
    // j = i * r_intensity->value is truncated straight from the register of the x87 (MSVC and bcc32c alike), never
    // rounded to a float: 10 * 1.3f is 12.9999995, so 12. A double holds the product exactly
    LScaled := LValue * Double(AIntensity);
    Result[LValue] := Min(High(Byte), Trunc(LScaled));
  end;
end;

class function TQ3ColorMappings.Compute(const AInput: TQ3ColorMappingsInput): TQ3ColorMappingsResult;
var
  LBits: Integer;
begin
  Result := Default(TQ3ColorMappingsResult);
  LBits := AInput.OverBrightBits;
  // overbright needs the ramp of the card, and a window never has it
  if not AInput.DeviceSupportsGamma or not AInput.Fullscreen then
    LBits := 0;
  // 2 bits in 24 bit colour, 1 in 16 bit
  if AInput.ColorBits > 16 then
    LBits := Min(LBits, 2)
  else
    LBits := Min(LBits, 1);
  LBits := Max(LBits, 0);
  Result.OverBrightBits := LBits;
  Result.IdentityLight := 1 / (1 shl LBits);
  Result.IdentityLightByte := Trunc(255 * Result.IdentityLight);
  Result.Intensity := AInput.Intensity;
  if AInput.Intensity <= 1 then
  begin
    Result.IntensityReset := True;
    Result.Intensity := 1;
  end;
  Result.Gamma := AInput.Gamma;
  if AInput.Gamma < MIN_GAMMA then
  begin
    Result.GammaText := '0.5';
    Result.Gamma := MIN_GAMMA;
  end
  else if AInput.Gamma > MAX_GAMMA then
  begin
    Result.GammaText := '3.0';
    Result.Gamma := MAX_GAMMA;
  end;
  Result.GammaTable := GammaTable(Result.Gamma, LBits);
  Result.IntensityTable := IntensityTable(Result.Intensity);
  Result.SetsRamp := AInput.DeviceSupportsGamma;
end;

end.
