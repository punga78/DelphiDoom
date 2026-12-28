{******************************************************************************}
{                                                                              }
{  DelphiDoom: Speed library - frames and sliders of the menus                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of M_HorzLine, M_VertLine, M_Frame3d, M_DrawThermo and                 }
{  M_DrawSaveLoadBorder of Speed/m_menu.pas of the fork                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.MenuFrame;

{$I DelphiDoom.Speed.inc}

interface

const
  // the colors of the frames of the fork (indices of the palette that SPEEDH.JCL gives)
  SPEED_MENU_FRAME_LIGHT = 121;
  SPEED_MENU_FRAME_DARK = 123;
  SPEED_MENU_FRAME_FILL = 118;
  // the full part and the empty part of a slider
  SPEED_MENU_THERMO_FULL = 53;
  SPEED_MENU_THERMO_EMPTY = 118;

type
  /// <summary>
  ///   The frames that the menus of Speed Haste draw on a screen of palette indices in place of the pictures of
  ///   Doom that SPEEDH.JCL has not (M_LSLEFT, M_LSCNTR, M_LSRGHT, M_THERML, M_THERMM, M_THERMR, M_THERMO). A
  ///   pixel outside the screen is not drawn (the fork wrote it anyway)
  /// </summary>
  TSpeedMenuFrame = class sealed
  strict private
    class procedure PutPixel(const AScreen: PByte; const AWidth, AHeight, AX, AY: Integer;
      const AColor: Byte); static;
  public
    /// <summary>A horizontal line from AX1 to AX2 (both drawn) at the row AY</summary>
    class procedure DrawHorizontalLine(const AScreen: PByte; const AWidth, AHeight, AX1, AX2, AY: Integer;
      const AColor: Byte); static;
    /// <summary>A vertical line from AY1 to AY2 (both drawn) at the column AX</summary>
    class procedure DrawVerticalLine(const AScreen: PByte; const AWidth, AHeight, AX, AY1, AY2: Integer;
      const AColor: Byte); static;
    /// <summary>
    ///   M_Frame3d: the top and the right side in ALightColor, the bottom and the left side in ADarkColor, the
    ///   inside in AFillColor
    /// </summary>
    class procedure DrawFrame(const AScreen: PByte; const AWidth, AHeight, AX1, AY1, AX2, AY2: Integer;
      const ALightColor, ADarkColor, AFillColor: Byte); static;
    /// <summary>
    ///   M_DrawSaveLoadBorder: the frame of the description of a slot whose text starts at (AX, AY), from 3 rows
    ///   above the text to 11 rows under it, as far from the right edge of the screen as AX from the left one
    /// </summary>
    class procedure DrawSaveLoadBorder(const AScreen: PByte; const AWidth, AHeight, AX, AY: Integer); static;
    /// <summary>
    ///   M_DrawThermo: a slider of AThermWidth steps of 8 pixels with its top left corner at (AX, AY), full up to
    ///   the dot AThermDot of ANumberOfDots (ANumberOfDots 1 or less: one dot a step)
    /// </summary>
    class procedure DrawThermo(const AScreen: PByte; const AWidth, AHeight, AX, AY, AThermWidth, AThermDot,
      ANumberOfDots: Integer); static;
  end;

implementation

{ TSpeedMenuFrame }

class procedure TSpeedMenuFrame.PutPixel(const AScreen: PByte; const AWidth, AHeight, AX, AY: Integer;
  const AColor: Byte);
var
  LPixel: PByte;
begin
  if (AX < 0) or (AX >= AWidth) or (AY < 0) or (AY >= AHeight) then
    Exit;
  LPixel := AScreen;
  Inc(LPixel, AY * AWidth + AX);
  LPixel^ := AColor;
end;

class procedure TSpeedMenuFrame.DrawHorizontalLine(const AScreen: PByte; const AWidth, AHeight, AX1, AX2,
  AY: Integer; const AColor: Byte);
var
  LX: Integer;
begin
  for LX := AX1 to AX2 do
    PutPixel(AScreen, AWidth, AHeight, LX, AY, AColor);
end;

class procedure TSpeedMenuFrame.DrawVerticalLine(const AScreen: PByte; const AWidth, AHeight, AX, AY1,
  AY2: Integer; const AColor: Byte);
var
  LY: Integer;
begin
  for LY := AY1 to AY2 do
    PutPixel(AScreen, AWidth, AHeight, AX, LY, AColor);
end;

class procedure TSpeedMenuFrame.DrawFrame(const AScreen: PByte; const AWidth, AHeight, AX1, AY1, AX2,
  AY2: Integer; const ALightColor, ADarkColor, AFillColor: Byte);
var
  LY: Integer;
begin
  DrawHorizontalLine(AScreen, AWidth, AHeight, AX1, AX2, AY1, ALightColor);
  DrawHorizontalLine(AScreen, AWidth, AHeight, AX1, AX2, AY2, ADarkColor);
  DrawVerticalLine(AScreen, AWidth, AHeight, AX1, AY1, AY2, ADarkColor);
  DrawVerticalLine(AScreen, AWidth, AHeight, AX2, AY1, AY2, ALightColor);
  for LY := AY1 + 1 to AY2 - 1 do
    DrawHorizontalLine(AScreen, AWidth, AHeight, AX1 + 1, AX2 - 1, LY, AFillColor);
end;

class procedure TSpeedMenuFrame.DrawSaveLoadBorder(const AScreen: PByte; const AWidth, AHeight, AX,
  AY: Integer);
begin
  DrawFrame(AScreen, AWidth, AHeight, AX, AY - 3, AWidth - AX, AY + 11, SPEED_MENU_FRAME_LIGHT,
    SPEED_MENU_FRAME_DARK, SPEED_MENU_FRAME_FILL);
end;

class procedure TSpeedMenuFrame.DrawThermo(const AScreen: PByte; const AWidth, AHeight, AX, AY, AThermWidth,
  AThermDot, ANumberOfDots: Integer);
var
  LDots: Integer;
  LEnd: Integer;
  LColumn: Integer;
begin
  DrawFrame(AScreen, AWidth, AHeight, AX, AY, AX + AThermWidth * 8 + 2, AY + 10, SPEED_MENU_FRAME_LIGHT,
    SPEED_MENU_FRAME_DARK, SPEED_MENU_FRAME_FILL);

  LDots := ANumberOfDots;
  if LDots <= 1 then
    LDots := AThermWidth;
  if LDots < 2 then
    LDots := 2;
  LEnd := Round(AThermDot / (LDots - 1) * AThermWidth * 8 + 1);
  for LColumn := 2 to AThermWidth * 8 do
    if LColumn < LEnd then
      DrawVerticalLine(AScreen, AWidth, AHeight, AX + LColumn, AY + 2, AY + 8, SPEED_MENU_THERMO_FULL)
    else
      DrawVerticalLine(AScreen, AWidth, AHeight, AX + LColumn, AY + 2, AY + 8, SPEED_MENU_THERMO_EMPTY);
end;

end.
