{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests - AM_drawFline of am_map.pas as it was before             }
{  TAutomapLineRasterizer                                                      }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Automap.OldLine;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.Automap.Types;

type
  /// <summary>
  ///   Copy of the software AM_drawFline of IdTech1\Base\am_map.pas at 54262e7a (issue #185), with its
  ///   nested PUTDOT. The globals of the engine (amstate, viewwindowx/y, viewwidth/height,
  ///   videomode, fb, fb32, f_w, videopal) are fields
  /// </summary>
  TOldAutomapLine = class(TObject)
  public
    Overlay: Boolean;
    viewwindowx: Integer;
    viewwindowy: Integer;
    viewwidth: Integer;
    viewheight: Integer;
    Is32Bit: Boolean;
    fb: array of Byte;
    fb32: array of Cardinal;
    f_w: Integer;
    videopal: array[0..255] of Cardinal;
    procedure AM_drawFline(const AFl: TAutomapFrameLine; AColor: Integer);
  end;

implementation

{ TOldAutomapLine }

procedure TOldAutomapLine.AM_drawFline(const AFl: TAutomapFrameLine; AColor: Integer);
var
  LX, LY,
  LDx, LDy,
  LSx, LSy,
  LAx, LAy,
  LD: integer;

  procedure PUTDOT(AXx, AYy, ACc: integer);
  begin
  // JVAL Clip line if in overlay mode
    if Overlay then
    begin
      if AYy <= viewwindowy then
        exit;
      if AYy >= viewwindowy + viewheight then
        exit;
      if AXx <= viewwindowx then
        exit;
      if AXx >= viewwindowx + viewwidth then
        exit;
    end;
    if Is32Bit then
      fb32[AYy * f_w + AXx] := videopal[ACc]
    else
      fb[AYy * f_w + AXx] := ACc;
  end;

begin
  LDx := AFl.b.x - AFl.a.x;
  LAx := 2 * abs(LDx);
  if LDx < 0 then
    LSx := -1
  else
    LSx := 1;

  LDy := AFl.b.y - AFl.a.y;
  LAy := 2 * abs(LDy);
  if LDy < 0 then
    LSy := -1
  else
    LSy := 1;

  LX := AFl.a.x;
  LY := AFl.a.y;

  if LAx > LAy then
  begin
    LD := LAy - LAx div 2;
    while true do
    begin
      PUTDOT(LX, LY, AColor);
      if LX = AFl.b.x then exit;
      if LD >= 0 then
      begin
        LY := LY + LSy;
        LD := LD - LAx;
      end;
      LX := LX + LSx;
      LD := LD + LAy;
    end;
  end
  else
  begin
    LD := LAx - LAy div 2;
    while true do
    begin
      PUTDOT(LX, LY, AColor);
      if LY = AFl.b.y then exit;
      if LD >= 0 then
      begin
        LX := LX + LSx;
        LD := LD - LAy;
      end;
      LY := LY + LSy;
      LD := LD + LAx;
    end;
  end;
end;

end.
