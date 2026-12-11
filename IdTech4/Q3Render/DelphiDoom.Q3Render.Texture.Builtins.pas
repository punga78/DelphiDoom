{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the images the renderer makes              }
{                                                                              }
{  R_CreateDefaultImage, R_CreateBuiltinImages, R_CreateDlightImage and        }
{  R_CreateFogImage of renderer\tr_image.c, the pixels only. Based on the      }
{  Quake III Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id   }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Texture.Builtins;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Q3Render.Types;

type
  /// <summary>The pixels of *default, *white, *dlight and *fog</summary>
  TQ3BuiltinImages = class sealed
  strict private
    class function Filled(AWidth, AHeight: Integer; AValue: Byte): TQ3RenderImage; static;
  public
    /// <summary>*default: a dark box of 16 x 16 with a white border</summary>
    class function DefaultImage: TQ3RenderImage; static;
    /// <summary>*white: 8 x 8</summary>
    class function White: TQ3RenderImage; static;
    /// <summary>*dlight: 16 x 16, the falloff of a dynamic light</summary>
    class function Dlight: TQ3RenderImage; static;
    /// <summary>*fog: 256 x 32, white with the density of the fog in the alpha</summary>
    class function Fog: TQ3RenderImage; static;
  end;

implementation

uses
  DelphiDoom.Decl.Q3Shader.Calc.FogCalc;

class function TQ3BuiltinImages.Filled(AWidth, AHeight: Integer; AValue: Byte): TQ3RenderImage;
begin
  Result.Width := AWidth;
  Result.Height := AHeight;
  SetLength(Result.Pixels, AWidth * AHeight * 4);
  FillChar(Result.Pixels[0], Length(Result.Pixels), AValue);
end;

class function TQ3BuiltinImages.DefaultImage: TQ3RenderImage;
const
  SIDE = 16;
var
  LIndex, LChannel: Integer;
begin
  Result := Filled(SIDE, SIDE, 32);
  for LIndex := 0 to SIDE - 1 do
    for LChannel := 0 to 3 do
    begin
      Result.Pixels[LIndex * 4 + LChannel] := 255;
      Result.Pixels[LIndex * SIDE * 4 + LChannel] := 255;
      Result.Pixels[((SIDE - 1) * SIDE + LIndex) * 4 + LChannel] := 255;
      Result.Pixels[(LIndex * SIDE + SIDE - 1) * 4 + LChannel] := 255;
    end;
end;

class function TQ3BuiltinImages.White: TQ3RenderImage;
begin
  Result := Filled(8, 8, 255);
end;

class function TQ3BuiltinImages.Dlight: TQ3RenderImage;
const
  SIDE = 16;
var
  LX, LY, LBrightness, LOffset: Integer;
  LDistance, LValue: Single;
begin
  Result := Filled(SIDE, SIDE, 255);
  for LX := 0 to SIDE - 1 do
    for LY := 0 to SIDE - 1 do
    begin
      // the squares of halves are exact in float
      LDistance := (SIDE div 2 - 0.5 - LX) * (SIDE div 2 - 0.5 - LX) +
        (SIDE div 2 - 0.5 - LY) * (SIDE div 2 - 0.5 - LY);
      LValue := 4000 / LDistance;
      LBrightness := Trunc(LValue);
      if LBrightness > 255 then
        LBrightness := 255
      else if LBrightness < 75 then
        LBrightness := 0;
      LOffset := (LY * SIDE + LX) * 4;
      Result.Pixels[LOffset] := LBrightness;
      Result.Pixels[LOffset + 1] := LBrightness;
      Result.Pixels[LOffset + 2] := LBrightness;
    end;
end;

class function TQ3BuiltinImages.Fog: TQ3RenderImage;
const
  FOG_WIDTH = 256;
  FOG_HEIGHT = 32;
var
  LCalc: TQ3FogCalc;
  LX, LY: Integer;
  LS, LT, LAlpha: Single;
begin
  Result := Filled(FOG_WIDTH, FOG_HEIGHT, 255);
  LCalc := TQ3FogCalc.Create;
  try
    for LX := 0 to FOG_WIDTH - 1 do
      for LY := 0 to FOG_HEIGHT - 1 do
      begin
        LS := (LX + 0.5) / FOG_WIDTH;
        LT := (LY + 0.5) / FOG_HEIGHT;
        LAlpha := 255 * LCalc.FogFactor(LS, LT);
        Result.Pixels[(LY * FOG_WIDTH + LX) * 4 + 3] := Trunc(LAlpha);
      end;
  finally
    LCalc.Free;
  end;
end;

end.
