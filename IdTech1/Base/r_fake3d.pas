//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Fake 3d perspective in software rendering mode
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_fake3d;

{$I Doom32.inc}

// JVAL: Fake 3D Emulation

interface

uses
  d_delphi,
  d_player,
  DelphiDoom.Renderer.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererFake3D = class sealed
  public
    class var
      // issue #277: first, where the unit variable was (same address)
      usefake3d: boolean;
      fake3dspanpresent: PBooleanArray;
      fake3dtopclip: smallint;
      fake3dbottomclip: smallint;
  public
    /// <summary>Takes the builder of the fake 3D tables</summary>
    class procedure R_ConfigureFake3D(const AAngles: IRendererFake3DAngles); static;
    /// <summary>Starts the computation of the fake 3D lookup tables</summary>
    class procedure R_Set3DLookup(AP: Pplayer_t); static;
    /// <summary>Waits for the fake 3D lookup tables</summary>
    class procedure R_Wait3DLookup; static;
    /// <summary>Applies the fake 3D transform to the frame</summary>
    class procedure R_Execute3DTransform; static;
    /// <summary>Frees the worker threads of the fake 3D</summary>
    class procedure R_ShutDownFake3D; static;
    /// <summary>Creates the worker threads of the fake 3D</summary>
    class procedure R_InitFake3D; static;
    /// <summary>Correction of the aspect for the look angle</summary>
    class function R_Fake3DAspectCorrection(const AP: Pplayer_t): Double; static;
    /// <summary>Adjusts the planes of the sector for the fake 3D view</summary>
    class procedure R_Fake3DAdjustPlanes(const AP: Pplayer_t); static;
  private // not strict: the unit reaches them outside the class too
    class procedure R_ComputeFake3DTables(const AL: integer); static;
    class function do_Set3DLookup(AP: Pplayer_t): Integer; stdcall; static;
    class procedure R_Execute3DTransform8(const AStart, AStop: integer; ABuffer: PByteArray); static;
    class procedure R_Execute3DTransform32(const AStart, AStop: integer; ABuffer: PLongWordArray); static;
    class function R_Thr_Execute3DTransform8(AP: pointer): integer; stdcall; static;
    class function R_Thr_Execute3DTransform32(AP: pointer): integer; stdcall; static;
  end;

implementation

uses
  doomdef,
  m_fixed,
  i_system,
  i_threads,
  r_draw,
  r_hires,
  r_plane,
{$IFNDEF CPUX86}
  DelphiDoom.Renderer.Fake3DTables,
{$ENDIF}
{$IFDEF DEBUG}
  r_debug,
{$ENDIF}
  v_data,
  z_zone;

const
  MIN_3DINFOBUFFERSIZE = 16 * MINLOOKDIR;
  MAX_3DINFOBUFFERSIZE = 16 * MAXLOOKDIR;

type
  f3dinfo_t = record // stile-ok: S06 nome storico
    ylookup: PIntegerArray;  // Row translation
    yPresent: PBooleanArray; // Must draw y spans?
    left: PIntegerArray;     // Left limit
    right: PIntegerArray;    // Right limit
    fracstep: PIntegerArray; // Right limit
    xclip: PSmallintArray;   // Precomputed floorclip/ceilingclip
    aspect: double;          // Aspect correction
    lefttop, righttop: integer;
    leftbottom, rightbottom: Integer;
    topclip, bottomclip: integer;
    computed: boolean;
  end;
  Pf3dinfo_t = ^f3dinfo_t;
  f3dinfobuffer_t = array[MIN_3DINFOBUFFERSIZE..MAX_3DINFOBUFFERSIZE] of Pf3dinfo_t;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererFake3DData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      fake3d_angles: IRendererFake3DAngles = nil;
      oldviewwidth: integer = -1;
      oldviewheight: integer = -1;
    class var
      f3dinfobuffer: f3dinfobuffer_t;
      FAKE3D_ANGLE_COSINES: array[MIN_3DINFOBUFFERSIZE..MAX_3DINFOBUFFERSIZE] of double;
      fake3dlookdir: integer;
      oldfake3dlookdir: integer;
      setup3dworker: TDThread;
      threadworker8, threadworker32: TDThread;
      buffer1: array[0..MAXWIDTH - 1] of Cardinal;
      buffer2: array[0..MAXWIDTH - 1] of Cardinal;
  end;

//==============================================================================
//
// R_ComputeFake3DTables
//
//==============================================================================
class procedure TRendererFake3D.R_ComputeFake3DTables(const AL: integer);
var
  LF3d: Pf3dinfo_t;
  LI: integer;
{$IFDEF CPUX86}
  LJ: integer;
  LBuffer: array[0..MAXHEIGHT - 1] of double;
  LBuffer2: array[0..MAXHEIGHT - 1] of double;
  LC1: Double;
  LC1frac: Double;
  LInvc2: Double;
  LR: double;
  LLeftstep: double;
  LRightstep: double;
  LCorrection: Double;
{$ENDIF}
  LC, LC2: Double;
  LYmin, LYmax: integer;
  LDf: integer;
  LViewheightdiff: integer;
  LViewheightrest: integer;
  LFrac: fixed_t;
  LLeft, LRight: integer;
  LErr: integer;
begin
  if AL = 0 then
    exit;

  if not Assigned(TRendererFake3DData.f3dinfobuffer[AL]) then
  begin
    TRendererFake3DData.f3dinfobuffer[AL] := TZoneRoutines.Z_Malloc(SizeOf(f3dinfo_t), PU_STATIC, nil);
    TRendererFake3DData.f3dinfobuffer[AL].ylookup := TZoneRoutines.Z_Malloc(TGameDefState.SCREENHEIGHT * SizeOf(integer), PU_STATIC, nil);
    TRendererFake3DData.f3dinfobuffer[AL].yPresent := TZoneRoutines.Z_Malloc(TGameDefState.SCREENHEIGHT * SizeOf(boolean), PU_STATIC, nil);
    TRendererFake3DData.f3dinfobuffer[AL].left := TZoneRoutines.Z_Malloc(TGameDefState.SCREENHEIGHT * SizeOf(integer), PU_STATIC, nil);
    TRendererFake3DData.f3dinfobuffer[AL].right := TZoneRoutines.Z_Malloc(TGameDefState.SCREENHEIGHT * SizeOf(integer), PU_STATIC, nil);
    TRendererFake3DData.f3dinfobuffer[AL].fracstep := TZoneRoutines.Z_Malloc(TGameDefState.SCREENHEIGHT * SizeOf(integer), PU_STATIC, nil);
    TRendererFake3DData.f3dinfobuffer[AL].xclip := TZoneRoutines.Z_Malloc(TGameDefState.SCREENWIDTH * SizeOf(smallint), PU_STATIC, nil);
  end;

  LF3d := TRendererFake3DData.f3dinfobuffer[AL];

  LC := TRendererFake3DData.FAKE3D_ANGLE_COSINES[AL];

{$IFDEF CPUX86}
  LC1 := 2 * (LC - 1);
  LC2 := 2 - LC;
  LInvc2 := 1 / LC2;
  LC1frac := LC1 / TRendererDraw.viewheight;
  LBuffer[0] := 0;
  for LI := 1 to TRendererDraw.viewheight - 1 do
    LBuffer[LI] := LBuffer[LI - 1] + LI * LC1frac;

  for LI := 0 to TRendererDraw.viewheight - 1 do
    LBuffer2[LI] := LBuffer[LI] + LI * LC2;

  LR := Sqrt(3);
  if AL >= 0 then
    for LI := 0 to TRendererDraw.viewheight - 1 do
      LF3d.ylookup[LI] := Round(LInvc2 * (LI + LR * (LBuffer2[LI] - LI) ));

  if AL < 0 then
    for LI := 0 to TRendererDraw.viewheight - 1 do
      LF3d.ylookup[LI] := Round(LInvc2 * (LI - LR * (LBuffer2[LI] - LI) ));
{$ELSE}
  // issue #40: the tables of the 32 bit FPU (64 bits of mantissa, a Double stored where the old code stores one)
  LC2 := TRendererFake3DTables.Aspect(LC);
  TRendererFake3DTables.RowLookup(AL, LC, TRendererDraw.viewheight, PFake3DInteger(LF3d.ylookup));
{$ENDIF}

  if AL < 0 then
  begin
    LDf := TRendererDraw.viewheight - LF3d.ylookup[TRendererDraw.viewheight - 1] + 1;
    for LI := 0 to TRendererDraw.viewheight - 1 do
      LF3d.ylookup[LI] := LF3d.ylookup[LI] + LDf;
  end;

  LYmin := TRendererDraw.viewheight;
  LYmax := -2;
  for LI := 0 to TRendererDraw.viewheight - 1 do
  begin
    if LF3d.ylookup[LI] < 0 then
      LF3d.ylookup[LI] := 0
    else if LF3d.ylookup[LI] >= TRendererDraw.viewheight then
      LF3d.ylookup[LI] := TRendererDraw.viewheight - 1;
    if LF3d.ylookup[LI] < LYmin then
      LYmin := LF3d.ylookup[LI];
    if LF3d.ylookup[LI] > LYmax then
      LYmax := LF3d.ylookup[LI];
  end;
  LYmax := LYmax + 1;
  if LYmax >= TRendererDraw.viewheight then
    LYmax := TRendererDraw.viewheight - 1;
  LViewheightdiff := LF3d.ylookup[TRendererDraw.viewheight - 1] - LF3d.ylookup[0] + 1;
  if LViewheightdiff >= TRendererDraw.viewheight then
    LViewheightdiff := TRendererDraw.viewheight - 1;
  LViewheightrest := TRendererDraw.viewheight - LViewheightdiff;

  // JVAL
  // Create yPresent table, determine if we must draw a span at y position
  for LI := 0 to TRendererDraw.viewheight - 1 do
    LF3d.yPresent[LI] := false;
  // Only spans present at ylookup needed
  for LI := 0 to TRendererDraw.viewheight - 1 do
    LF3d.yPresent[LF3d.ylookup[LI]] := true;

  LF3d.aspect := LC2;

  LErr := TRendererDraw.viewwidth div 32 + 1;
  if AL >= 0 then
  begin
{$IFDEF CPUX86}
    LF3d.lefttop := 0;
    LF3d.righttop := TRendererDraw.viewwidth - 1;
    LR := TRendererDraw.viewwidth / LF3d.aspect;
    LF3d.leftbottom := Round(TRendererDraw.viewwidth - LR);
    LF3d.rightbottom := TRendererDraw.viewwidth - LF3d.leftbottom - 1;
    LLeftstep := LF3d.leftbottom - LF3d.lefttop;
    LRightstep := LF3d.rightbottom - LF3d.righttop;
    LR := FRACUNIT / TRendererDraw.viewwidth;
    for LI := 0 to LViewheightdiff do
    begin
      LCorrection := AL / MAX_3DINFOBUFFERSIZE * Sin(LI / (TRendererDraw.viewheight + LViewheightrest)) * TRendererDraw.viewheight / 10;
      LF3d.left[LI] := Round(LF3d.lefttop + LLeftstep * LI / LViewheightdiff - LCorrection);
      if LF3d.left[LI] < 0 then
        LF3d.left[LI] := 0;
      LF3d.right[LI] := Round(LF3d.righttop + LRightstep * LI / LViewheightdiff + LCorrection);
      if LF3d.right[LI] >= TRendererDraw.viewwidth then
        LF3d.right[LI] := TRendererDraw.viewwidth - 1;
      LF3d.fracstep[LI] := Round((LF3d.right[LI] - LF3d.left[LI]) * LR);
    end;
{$ELSE}
    TRendererFake3DTables.RowEdges(AL, MAX_3DINFOBUFFERSIZE, LF3d.aspect, TRendererDraw.viewwidth, TRendererDraw.viewheight, LViewheightdiff,
      LViewheightrest, LF3d.lefttop, LF3d.righttop, LF3d.leftbottom, LF3d.rightbottom, PFake3DInteger(LF3d.left),
      PFake3DInteger(LF3d.right), PFake3DInteger(LF3d.fracstep));
{$ENDIF}
    LLeft :=LF3d.left[LViewheightdiff - 1];
    LRight := LF3d.right[LViewheightdiff - 1];
    LFrac := LF3d.fracstep[LViewheightdiff - 1];
    for LI := LViewheightdiff to TRendererDraw.viewheight - 1 do
    begin
      LF3d.left[LI] := LLeft;
      LF3d.right[LI] := LRight;
      LF3d.fracstep[LI] := LFrac;
    end;
    // JVAL
    // Adjust floorclip
    for LI := 0 to TRendererDraw.viewwidth - 1 do
      LF3d.xclip[LI] := LYmax;

    for LI := LYmin + 1 to TRendererDraw.viewheight - 1 do
      LF3d.xclip[LF3d.left[LI]] := LI + LErr;
    for LI := LYmin + 1 to TRendererDraw.viewheight - 1 do
      LF3d.xclip[LF3d.right[LI]] := LI + LErr;
    for LI := 0 to TRendererDraw.viewwidth - 1 do
      if LF3d.xclip[LI] > LYmax then
        LF3d.xclip[LI] := LYmax
      else if LF3d.xclip[LI] < -1 then
        LF3d.xclip[LI] := -1;
    LF3d.topclip := -1;
    LF3d.bottomclip := LYmax + 1;
    if LF3d.bottomclip > TRendererDraw.viewheight then
      LF3d.bottomclip := TRendererDraw.viewheight;
  end
  else
  begin
{$IFDEF CPUX86}
    LR := TRendererDraw.viewwidth / LF3d.aspect;
    LF3d.lefttop := Round(TRendererDraw.viewwidth - LR);
    LF3d.righttop := TRendererDraw.viewwidth - LF3d.lefttop - 1;
    LF3d.leftbottom := 0;
    LF3d.rightbottom := TRendererDraw.viewwidth - 1;
    LLeftstep := LF3d.leftbottom - LF3d.lefttop;
    LRightstep := LF3d.rightbottom - LF3d.righttop;
    LR := FRACUNIT / TRendererDraw.viewwidth;
    for LI := 0 to LViewheightdiff - 1 do
    begin
      LJ := LI + LViewheightrest;
      LF3d.left[LJ] := Round(LF3d.lefttop + LLeftstep * LI /  LViewheightdiff);
      if LF3d.left[LJ] < 0 then
        LF3d.left[LJ] := 0;
      LF3d.right[LJ] := Round(LF3d.righttop + LRightstep * LI / LViewheightdiff);
      if LF3d.right[LJ] >= TRendererDraw.viewwidth then
        LF3d.right[LJ] := TRendererDraw.viewwidth - 1;
      LF3d.fracstep[LJ] := Round((LF3d.right[LJ] - LF3d.left[LJ]) * LR);
    end;
{$ELSE}
    TRendererFake3DTables.RowEdges(AL, MAX_3DINFOBUFFERSIZE, LF3d.aspect, TRendererDraw.viewwidth, TRendererDraw.viewheight, LViewheightdiff,
      LViewheightrest, LF3d.lefttop, LF3d.righttop, LF3d.leftbottom, LF3d.rightbottom, PFake3DInteger(LF3d.left),
      PFake3DInteger(LF3d.right), PFake3DInteger(LF3d.fracstep));
{$ENDIF}
    LLeft :=LF3d.left[LViewheightrest];
    LRight := LF3d.right[LViewheightrest];
    LFrac := LF3d.fracstep[LViewheightrest];
    for LI := 0 to LViewheightrest - 1 do
    begin
      LF3d.left[LI] := LLeft;
      LF3d.right[LI] := LRight;
      LF3d.fracstep[LI] := LFrac;
    end;
    // JVAL
    // Adjust ceilingclip
    for LI := 0 to TRendererDraw.viewwidth - 1 do
      LF3d.xclip[LI] := LYmin - 1;
    for LI := TRendererDraw.viewheight - 1 downto LYmin + 1 do
    // f3d.left[i] -> smaller i, bigger value
      LF3d.xclip[LF3d.left[LI]] := LI - LErr;
    for LI := LYmin + 1 to TRendererDraw.viewheight - 1 do
    // f3d.right[i] -> bigger i, bigger value
      LF3d.xclip[LF3d.right[LI]] := LI - LErr;
    for LI := 0 to TRendererDraw.viewwidth - 1 do
      if LF3d.xclip[LI] > TRendererDraw.viewheight then
        LF3d.xclip[LI] := TRendererDraw.viewheight
      else if LF3d.xclip[LI] <= LYmin then
        LF3d.xclip[LI] := LYmin - 1;

    LF3d.topclip := LYmin - 2;
    if LF3d.topclip < -1 then
      LF3d.topclip := -1;
    LF3d.bottomclip := TRendererDraw.viewheight;
  end;

  LF3d.computed := true;
end;

//==============================================================================
//
// R_Fake3DAdjustPlanes
//
//==============================================================================
class procedure TRendererFake3D.R_Fake3DAdjustPlanes(const AP: Pplayer_t);
var
  LI: integer;
  LF3d: Pf3dinfo_t;
  LL: integer;
begin
  if not TRendererFake3D.usefake3d or not TGameDefState.zaxisshift then
  begin
    fake3dtopclip := -1;
    fake3dbottomclip := TRendererDraw.viewheight;
    Exit;
  end;

  LL := AP.lookdir16;
  if LL = 0 then
  begin
    fake3dtopclip := -1;
    fake3dbottomclip := TRendererDraw.viewheight;
    Exit;
  end;

  if not Assigned(TRendererFake3DData.f3dinfobuffer[LL]) then
    R_ComputeFake3DTables(LL)
  else if not TRendererFake3DData.f3dinfobuffer[LL].computed then
    R_ComputeFake3DTables(LL);

  LF3d := TRendererFake3DData.f3dinfobuffer[LL];
  if LL > 0 then
  begin
    for LI := 0 to TRendererDraw.viewwidth - 1 do
      TRendererPlane.floorclip[LI] := LF3d.xclip[LI];
{$IFDEF DEBUG}
    TRendererDebug.R_CheckClipTable(@TRendererPlane.floorclip, 0, TRendererDraw.viewwidth - 1)
{$ENDIF}
  end
  else
  begin
    for LI := 0 to TRendererDraw.viewwidth - 1 do
      TRendererPlane.ceilingclip[LI] := LF3d.xclip[LI];
{$IFDEF DEBUG}
    TRendererDebug.R_CheckClipTable(@TRendererPlane.ceilingclip, 0, TRendererDraw.viewwidth - 1)
{$ENDIF}
  end;
  fake3dtopclip := LF3d.topclip;
  fake3dbottomclip := LF3d.bottomclip;
end;

//
// JVAL
// Setup lookup table
//

//==============================================================================
//
// do_Set3DLookup
//
//==============================================================================
class function TRendererFake3D.do_Set3DLookup(AP: Pplayer_t): Integer; stdcall;
begin
  R_ComputeFake3DTables(TRendererFake3DData.fake3dlookdir);

  result := 0;
end;

//==============================================================================
//
// R_Set3DLookup
//
//==============================================================================
class procedure TRendererFake3D.R_Set3DLookup(AP: Pplayer_t);
var
  LI: integer;
begin
  if (TRendererFake3DData.oldfake3dlookdir = AP.lookdir16) and
     (TRendererFake3DData.oldviewwidth = TRendererDraw.viewwidth) and
     (TRendererFake3DData.oldviewheight = TRendererDraw.viewheight) then
     exit;

  if (TRendererFake3DData.oldviewwidth <> TRendererDraw.viewwidth) or
     (TRendererFake3DData.oldviewheight <> TRendererDraw.viewheight) then
    for LI := MIN_3DINFOBUFFERSIZE to MAX_3DINFOBUFFERSIZE do
      if Assigned(TRendererFake3DData.f3dinfobuffer[LI]) then
        TRendererFake3DData.f3dinfobuffer[LI].computed := false;

  TRendererFake3DData.oldfake3dlookdir := AP.lookdir16;
  TRendererFake3DData.oldviewwidth := TRendererDraw.viewwidth;
  TRendererFake3DData.oldviewheight := TRendererDraw.viewheight;
  TRendererFake3DData.fake3dlookdir := TRendererFake3DData.oldfake3dlookdir;

  fake3dspanpresent := nil;
//  if fake3dlookdir <> 0 then
    if Assigned(TRendererFake3DData.f3dinfobuffer[TRendererFake3DData.fake3dlookdir]) then
      if TRendererFake3DData.f3dinfobuffer[TRendererFake3DData.fake3dlookdir].computed then
      begin
        fake3dspanpresent := TRendererFake3DData.f3dinfobuffer[TRendererFake3DData.fake3dlookdir].yPresent;
        exit;
      end;

{  if f3dinfobuffer[fake3dlookdir] <> nil then
    if f3dinfobuffer[fake3dlookdir].computed then
      exit;}

  if TSystemRoutines.usemultithread then
    TRendererFake3DData.setup3dworker.Activate(AP)
  else
    do_Set3DLookup(AP);
end;

//==============================================================================
//
// R_Wait3DLookup
//
//==============================================================================
class procedure TRendererFake3D.R_Wait3DLookup;
begin
  TRendererFake3DData.setup3dworker.Wait;
end;

//==============================================================================
// R_Execute3DTransform8
//
// JVAL
// Execute 3D Transform in 8 bit mode
//
//==============================================================================
class procedure TRendererFake3D.R_Execute3DTransform8(const AStart, AStop: integer; ABuffer: PByteArray);
var
  LF3d: Pf3dinfo_t;
  LIdx: Integer;
  LDest: PByte;
  LLimit: PByte;
  LLimit2: PByte;
  LSrc: PByte;
  LFrac, LFracstep: fixed_t;
  LRange: integer;
  LFb: fourbytes_t;
  LTop: integer;
  LBottom: integer;
  LTop2: integer;
  LI: integer;
  LF3d_ylookup: PIntegerArray;
  LY: integer;
begin
  LF3d := TRendererFake3DData.f3dinfobuffer[TRendererFake3DData.fake3dlookdir];
  LRange := AStop - AStart + 1;

  LF3d_ylookup := LF3d.ylookup;
  LI := 0;
  while LF3d_ylookup[LI] > LI do
  begin
    {$I R_Fake3DLoop8.inc}
    if LI = TRendererDraw.viewheight - 1 then
      exit;
    inc(LI);
  end;
  LTop := LI;

  LI := TRendererDraw.viewheight - 1;
  while LF3d_ylookup[LI] < LI do
  begin
    {$I R_Fake3DLoop8.inc}
    if LI = LTop then
      exit;
    dec(LI);
  end;
  LBottom := LI;

  if LTop <= LBottom then
  begin

    LTop2 := LTop;
    while LF3d_ylookup[LTop2] <= LTop2 do
    begin
      if LTop2 = LBottom then
        break;
      inc(LTop2);
    end;

    for LI := LTop2 downto LTop do
    begin
      {$I R_Fake3DLoop8.inc}
    end;

    for LI := LTop2 + 1 to LBottom do
    begin
      {$I R_Fake3DLoop8.inc}
    end;

  end;
end;

//==============================================================================
// R_Execute3DTransform32
//
// JVAL
// Execute 3D Transform in 32 bit mode
//
//==============================================================================
class procedure TRendererFake3D.R_Execute3DTransform32(const AStart, AStop: integer; ABuffer: PLongWordArray);
var
  LF3d: Pf3dinfo_t;
  LIdx: Integer;
  LDest: PLongWord;
  LLimit: PLongWord;
  LLimit2: PLongWord;
  LSrc: PLongWord;
  LFrac, LFracstep: fixed_t;
  LRange: integer;
  LBsize: Integer;
  LTop: integer;
  LBottom: integer;
  LTop2: integer;
  LI: integer;
  LF3d_ylookup: PIntegerArray;
  LY: integer;
begin
  LF3d := TRendererFake3DData.f3dinfobuffer[TRendererFake3DData.fake3dlookdir];
  LRange := AStop - AStart + 1;
  LBsize := LRange * SizeOf(Cardinal);

  LF3d_ylookup := LF3d.ylookup;
  LI := 0;
  while LF3d_ylookup[LI] > LI do
  begin
    {$I R_Fake3DLoop32.inc}
    if LI = TRendererDraw.viewheight - 1 then
      exit;
    inc(LI);
  end;
  LTop := LI;

  LI := TRendererDraw.viewheight - 1;
  while LF3d_ylookup[LI] < LI do
  begin
    {$I R_Fake3DLoop32.inc}
    if LI = LTop then
      exit;
    dec(LI);
  end;
  LBottom := LI;

  if LTop <= LBottom then
  begin

    LTop2 := LTop;
    while LF3d_ylookup[LTop2] <= LTop2 do
    begin
      if LTop2 = LBottom then
        break;
      inc(LTop2);
    end;

    for LI := LTop2 downto LTop do
    begin
      {$I R_Fake3DLoop32.inc}
    end;

    for LI := LTop2 + 1 to LBottom do
    begin
      {$I R_Fake3DLoop32.inc}
    end;
  end;
end;

type
  exec3dtransparms_t = record // stile-ok: S06 nome storico
    start, stop: integer;
    buffer: pointer;
  end;
  Pexec3dtransparms_t = ^exec3dtransparms_t;

//==============================================================================
// R_Thr_Execute3DTransform8
//
// JVAL
// Execute 3D Transform in 8 bit mode thread function
//
//==============================================================================
class function TRendererFake3D.R_Thr_Execute3DTransform8(AP: pointer): integer; stdcall;
begin
  R_Execute3DTransform8(Pexec3dtransparms_t(AP).start, Pexec3dtransparms_t(AP).stop, PByteArray(Pexec3dtransparms_t(AP).buffer));
  result := 0;
end;

//==============================================================================
// R_Thr_Execute3DTransform32
//
// JVAL
// Execute 3D Transform in 32 bit mode thread function
//
//==============================================================================
class function TRendererFake3D.R_Thr_Execute3DTransform32(AP: pointer): integer; stdcall;
begin
  R_Execute3DTransform32(Pexec3dtransparms_t(AP).start, Pexec3dtransparms_t(AP).stop, PLongWordArray(Pexec3dtransparms_t(AP).buffer));
  result := 0;
end;

//
// JVAL
//  R_Execute3DTransform
//  Transforms current view
//

//==============================================================================
//
// R_Execute3DTransform
//
//==============================================================================
class procedure TRendererFake3D.R_Execute3DTransform;
var
  LParms1: exec3dtransparms_t;
begin
  // If we don't use fake 3d return
  if not TRendererFake3D.usefake3d then
    exit;

  // If we don't use z-axis shift return again
  if not TGameDefState.zaxisshift then
    exit;

  // If we look straigh ahead return
  if TRendererFake3DData.fake3dlookdir = 0 then
    exit;

  LParms1.start := 0;
  LParms1.stop := (TRendererDraw.viewwidth div 2) and not 3;
  LParms1.buffer := @TRendererFake3DData.buffer1;
  // If we use multithreading
  if TSystemRoutines.usemultithread then
  begin
    if TRendererHires.videomode = vm32bit then
    begin
    // JVAL
    // Activate the thread to process the half screen (left part of screen)
    // The other half is processed by application thread (right part of screen)
      TRendererFake3DData.threadworker32.Activate(@LParms1);
      R_Execute3DTransform32(LParms1.stop + 1, TRendererDraw.viewwidth - 1, @TRendererFake3DData.buffer2);
      TRendererFake3DData.threadworker32.Wait;
    end
    else
    begin
    // JVAL
    // As above
      TRendererFake3DData.threadworker8.Activate(@LParms1);
      R_Execute3DTransform8(LParms1.stop + 1, TRendererDraw.viewwidth - 1, PByteArray(@TRendererFake3DData.buffer2));
      TRendererFake3DData.threadworker8.Wait;
    end;

  end
  else
  begin
  // JVAL: The simple stuff
    if TRendererHires.videomode = vm32bit then
    begin
      R_Execute3DTransform32(LParms1.start, LParms1.stop, @TRendererFake3DData.buffer1);
      R_Execute3DTransform32(LParms1.stop + 1, TRendererDraw.viewwidth - 1, @TRendererFake3DData.buffer2);
    end
    else
    begin
      R_Execute3DTransform8(LParms1.start, LParms1.stop, PByteArray(@TRendererFake3DData.buffer1));
      R_Execute3DTransform8(LParms1.stop + 1, TRendererDraw.viewwidth - 1, PByteArray(@TRendererFake3DData.buffer2));
    end;
  end;

end;

//==============================================================================
//
// R_ConfigureFake3D
// The table of the angles of the fake 3D view, given by the composition root
//
//==============================================================================
class procedure TRendererFake3D.R_ConfigureFake3D(const AAngles: IRendererFake3DAngles);
begin
  TRendererFake3DData.fake3d_angles := AAngles;
end;

//==============================================================================
//
// R_InitFake3D
//
//==============================================================================
class procedure TRendererFake3D.R_InitFake3D;
var
  LI: integer;
  LCosines: TArray<Double>;
begin
  if not Assigned(TRendererFake3DData.fake3d_angles) then
    I_Error('R_InitFake3D(): R_ConfigureFake3D() was not called');
  // The table is made by TRendererFake3DAngles
  LCosines := TRendererFake3DData.fake3d_angles.Cosines(MIN_3DINFOBUFFERSIZE, MAX_3DINFOBUFFERSIZE);
  for LI := MIN_3DINFOBUFFERSIZE to MAX_3DINFOBUFFERSIZE do
    TRendererFake3DData.FAKE3D_ANGLE_COSINES[LI] := LCosines[LI - MIN_3DINFOBUFFERSIZE];
  for LI := MIN_3DINFOBUFFERSIZE to MAX_3DINFOBUFFERSIZE do
    TRendererFake3DData.f3dinfobuffer[LI] := nil;
  TRendererFake3DData.threadworker8 := TDThread.Create(@R_Thr_Execute3DTransform8);
  TRendererFake3DData.threadworker32 := TDThread.Create(@R_Thr_Execute3DTransform32);
  TRendererFake3DData.setup3dworker := TDThread.Create(@do_Set3DLookup);
end;

//==============================================================================
//
// R_ShutDownFake3D
//
//==============================================================================
class procedure TRendererFake3D.R_ShutDownFake3D;
begin
  TRendererFake3DData.threadworker8.Free;
  TRendererFake3DData.threadworker32.Free;
  TRendererFake3DData.setup3dworker.Free;
end;

//==============================================================================
//
// R_Fake3DAspectCorrection
//
//==============================================================================
class function TRendererFake3D.R_Fake3DAspectCorrection(const AP: Pplayer_t): Double;
begin
  if not Assigned(AP) then
  begin
    result := 1.0;
    exit;
  end;

  if TGameDefState.zaxisshift and TRendererFake3D.usefake3d and (AP.lookdir16 <> 0) then
  begin
    result := 2.0 - TRendererFake3DData.FAKE3D_ANGLE_COSINES[AP.lookdir16]
{    if f3dinfobuffer[p.lookdir16] = nil then
       R_ComputeFake3DTables(p.lookdir16)
    else if not f3dinfobuffer[p.lookdir16].computed then
       R_ComputeFake3DTables(p.lookdir16);
    result := f3dinfobuffer[p.lookdir16].aspect;}
  end
  else
    result := 1.0;
end;

end.
