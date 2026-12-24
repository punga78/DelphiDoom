{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests - the melt of f_wipe.pas as it was before the facade      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Imaging.OldWipe;

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingRandom.Intf;

type
  /// <summary>
  ///   Copy of wipe_initMelt and wipe_doMelt of IdTech1\Base\f_wipe.pas at c4ce14f1 (issue #185), for
  ///   the parity of TImagingMeltWipe.StartOnBuffers. The globals of the engine (SCREENWIDTH,
  ///   SCREENHEIGHT, screen32, w_screen32, wipe_scr_start, wipe_scr_end, yy, vy) are fields,
  ///   the {$IFDEF OPENGL} is the OpenGl field, I_Random is the source given to Create, and
  ///   Z_Malloc/MT_memcpy are the plain ones. The statements are the old ones
  /// </summary>
  TOldWipe = class(TObject)
  private
    FRandom: IImagingRandom;
    FYy: TArray<Integer>;
    FVy: Integer;
    function I_Random: Integer;
  public
    SCREENWIDTH: Integer;
    SCREENHEIGHT: Integer;
    WIPESCREENWIDTH: Integer;
    OpenGl: Boolean;
    wipe_scr_start: PCardinal;
    wipe_scr_end: PCardinal;
    /// <summary>screen32 of the software renderer or w_screen32 of OpenGL</summary>
    screen: PCardinal;
    constructor Create(const ARandom: IImagingRandom);
    procedure wipe_initMelt;
    function wipe_doMelt(ATicks: Integer): Integer;
  end;

implementation

const
  FRACUNIT = 1 shl 16;

type
  TCardinals = array[0..$FFFFFF] of Cardinal;
  PCardinals = ^TCardinals;

{ TOldWipe }

constructor TOldWipe.Create(const ARandom: IImagingRandom);
begin
  inherited Create;
  FRandom := ARandom;
end;

function TOldWipe.I_Random: Integer;
begin
  Result := FRandom.NextByte;
end;

procedure TOldWipe.wipe_initMelt;
var
  LI, LR: integer;
  LPy, LPy1: PInteger;
  LSHEIGHTS: TArray<Integer>;
  LRANDOMS: array[0..319] of byte;
begin
  SetLength(LSHEIGHTS, SCREENWIDTH);
  for LI := 0 to SCREENWIDTH - 1 do
    LSHEIGHTS[LI] := trunc(LI * 320 / SCREENWIDTH);
  for LI := 0 to 319 do
    LRANDOMS[LI] := I_Random;

  if not OpenGl then
    // copy start screen to main screen
    Move(wipe_scr_start^, screen^, SCREENWIDTH * SCREENHEIGHT * SizeOf(LongWord))
  else
    for LI := 0 to SCREENWIDTH - 1 do
      for LR := 0 to SCREENHEIGHT - 1 do
        PCardinals(screen)[LR * WIPESCREENWIDTH + LI] := PCardinals(wipe_scr_start)[LR * SCREENWIDTH + LI];
  // setup initial column positions
  // (y<0 => not ready to scroll yet)
  SetLength(FYy, SCREENWIDTH);
  LPy := @FYy[0];
  LPy1 := LPy;

  LPy^ := -(LRANDOMS[0] mod 16);
  for LI := 1 to SCREENWIDTH - 1 do
  begin
    inc(LPy);
    LR := (LRANDOMS[LSHEIGHTS[LI]] mod 3) - 1;
    LPy^ := LPy1^ + LR;
    if LPy^ > 0 then
      LPy^ := 0
    else if LPy^ = -16 then
      LPy^ := -15;
    inc(LPy1);
  end;

// JVAL change wipe timing
  FVy := FRACUNIT * SCREENHEIGHT div 200;
  LPy := @FYy[0];
  for LI := 0 to SCREENWIDTH - 1 do
  begin
    LPy^ := LPy^ * FVy;
    inc(LPy);
  end;

  for LI := 1 to SCREENWIDTH - 1 do
    if LSHEIGHTS[LI - 1] = LSHEIGHTS[LI] then
      FYy[LI] := FYy[LI - 1];
end;

function TOldWipe.wipe_doMelt(ATicks: Integer): Integer;
var
  LI: integer;
  LJ: integer;
  LDy: Integer;
  LSidx: PCardinal;
  LDidx: PCardinal;
  LPy: PInteger;
  LPos: integer;
  LAlpha: Cardinal;
  LPitch: Integer;
begin
  result := 1;
  if OpenGl then
  begin
    LAlpha := $FF000000;
    LPitch := WIPESCREENWIDTH;
  end
  else
  begin
    LAlpha := 0;
    LPitch := SCREENWIDTH;
  end;

  while ATicks > 0 do
  begin
    LPy := @FYy[0];
    for LI := 0 to SCREENWIDTH - 1 do
    begin
      if LPy^ < 0 then
      begin
        LPy^ := LPy^ + FVy;
        result := 0;
      end
      else if LPy^ < SCREENHEIGHT * FRACUNIT then
      begin
        if LPy^ <= 15 * FVy then
          LDy := LPy^ + FVy
        else
          LDy := 8 * FVy;
        if (LPy^ + LDy) >= SCREENHEIGHT * FRACUNIT then
          LDy := SCREENHEIGHT * FRACUNIT - LPy^;
        if ATicks = 1 then
        begin
          LPos := LPy^ div FRACUNIT;
          LSidx := @PCardinals(wipe_scr_end)[LI];
          LDidx := @PCardinals(screen)[LI];
          for LJ := 0 to LPos - 1 do
          begin
            LDidx^ := LSidx^ or LAlpha;
            inc(LDidx, LPitch);
            inc(LSidx, SCREENWIDTH);
          end;
          LSidx := @PCardinals(wipe_scr_start)[LI];
          for LJ := LPos to SCREENHEIGHT - 1 do
          begin
            LDidx^ := LSidx^ or LAlpha;
            inc(LDidx, LPitch);
            inc(LSidx, SCREENWIDTH);
          end;
        end;

        LPy^ := LPy^ + LDy;

        result := 0;
      end;
      inc(LPy);
    end;
    dec(ATicks);
  end;
end;

end.
