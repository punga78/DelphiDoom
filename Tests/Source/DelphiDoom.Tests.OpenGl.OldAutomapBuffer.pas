{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL automap - the OLD buffer of gl_automap.pas  }
{                                                                              }
{  The text of gld_ClearAMBuffer, gld_AddAutomapLine, gld_AddAutomapPatch and  }
{  gld_AddAutomapTriangle as it was before issue #177 (slice 8), kept here     }
{  only to compare the new class with it. Changed only: the sector is a        }
{  record of the test with the fields the old code read, the constants of      }
{  the engine (FRACUNIT, ANGLE_MAX, FLATUVSCALE) are copied, the buffer is     }
{  inside a record instead of unit variables and grows with ReallocMem.        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.OldAutomapBuffer;

interface

const
  FRACUNIT = 1 shl 16;
  ANGLE_MAX = $FFFFFFFF;
  FLATUVSCALE = FRACUNIT * 64.0;

  GL_AM_QUAD = 0;
  GL_AM_LINE = 1;
  GL_AM_TRIANGLE = 2;
  GL_AM_PATCH = 3;

type
  float = Single;
  fixed_t = Integer;
  angle_t = LongWord;

  /// <summary>The fields of sector_t that the old buffer read</summary>
  old_sector_t = record
    floorpic: SmallInt;
    floorangle: angle_t;
    flooranglex: fixed_t;
    floorangley: fixed_t;
  end;
  Pold_sector_t = ^old_sector_t;

  glamrenderitem_t = record
    itemtype: integer;
    x1, y1, x2, y2, x3, y3: integer;
    u1, v1, u2, v2, u3, v3: float;
    lump: integer;
    flat: integer;
    hasangle: boolean;
    angle: float;
    anglex, angley: float;
    r, g, b: float;
    sec: Pold_sector_t;
  end;
  Pglamrenderitem_t = ^glamrenderitem_t;
  glamrenderitem_tArray = array[0..$FFF] of glamrenderitem_t;
  Pglamrenderitem_tArray = ^glamrenderitem_tArray;

  /// <summary>The three unit variables of the old gl_automap.pas</summary>
  TOldAutomapBuffer = record
    amrenderitems: Pglamrenderitem_tArray;
    numamitems: integer;
    realnumamitems: integer;
  end;

procedure old_InitAutomap(var ABuf: TOldAutomapBuffer);

procedure old_ShutDownAutomap(var ABuf: TOldAutomapBuffer);

procedure old_ClearAMBuffer(var ABuf: TOldAutomapBuffer; const AFw, AFh: integer; const ACc: LongWord);

procedure old_AddAutomapLine(var ABuf: TOldAutomapBuffer; const AX1, AY1, AX2, AY2: integer; const ACc: LongWord);

procedure old_AddAutomapPatch(var ABuf: TOldAutomapBuffer; const AX, AY: integer; const ALump: integer);

procedure old_AddAutomapTriangle(var ABuf: TOldAutomapBuffer;
  const AX1, AY1, AU1, AV1: integer;
  const AX2, AY2, AU2, AV2: integer;
  const AX3, AY3, AU3, AV3: integer;
  const ACc: LongWord; const ALump: integer; const ASec: Pold_sector_t);

implementation

procedure old_InitAutomap(var ABuf: TOldAutomapBuffer);
begin
  ABuf.amrenderitems := nil;
  ABuf.numamitems := 0;
  ABuf.realnumamitems := 0;
end;

procedure old_ShutDownAutomap(var ABuf: TOldAutomapBuffer);
begin
  FreeMem(ABuf.amrenderitems);
  ABuf.amrenderitems := nil;
  ABuf.numamitems := 0;
  ABuf.realnumamitems := 0;
end;

procedure old_GrowAutomapLines(var ABuf: TOldAutomapBuffer);
const
  GROWSTEP = 64;
begin
  if ABuf.numamitems >= ABuf.realnumamitems then
  begin
    ReallocMem(ABuf.amrenderitems, (ABuf.realnumamitems + GROWSTEP) * SizeOf(glamrenderitem_t));
    ABuf.realnumamitems := ABuf.realnumamitems + GROWSTEP;
  end;
end;

procedure old_ClearAMBuffer(var ABuf: TOldAutomapBuffer; const AFw, AFh: integer; const ACc: LongWord);
var
  LL: Pglamrenderitem_t;
begin
  old_GrowAutomapLines(ABuf);

  LL := @ABuf.amrenderitems[ABuf.numamitems];
  LL.itemtype := GL_AM_QUAD;
  LL.x1 := 0;
  LL.y1 := 0;
  LL.x2 := AFw;
  LL.y2 := AFh;
  LL.r := ((ACc shr 16) and $FF) / 255;
  LL.g := ((ACc shr 8) and $FF) / 255;
  LL.b := (ACc and $FF) / 255;

  inc(ABuf.numamitems);
end;

procedure old_AddAutomapLine(var ABuf: TOldAutomapBuffer; const AX1, AY1, AX2, AY2: integer; const ACc: LongWord);
var
  LL: Pglamrenderitem_t;
begin
  old_GrowAutomapLines(ABuf);

  LL := @ABuf.amrenderitems[ABuf.numamitems];
  LL.itemtype := GL_AM_LINE;
  LL.x1 := AX1;
  LL.y1 := AY1;
  LL.x2 := AX2;
  LL.y2 := AY2;
  LL.r := ((ACc shr 16) and $FF) / 255;
  LL.g := ((ACc shr 8) and $FF) / 255;
  LL.b := (ACc and $FF) / 255;

  inc(ABuf.numamitems);
end;

procedure old_AddAutomapPatch(var ABuf: TOldAutomapBuffer; const AX, AY: integer; const ALump: integer);
var
  LL: Pglamrenderitem_t;
begin
  old_GrowAutomapLines(ABuf);

  LL := @ABuf.amrenderitems[ABuf.numamitems];
  LL.itemtype := GL_AM_PATCH;
  LL.x1 := AX;
  LL.y1 := AY;
  LL.lump := ALump;

  inc(ABuf.numamitems);
end;

procedure old_AddAutomapTriangle(var ABuf: TOldAutomapBuffer;
  const AX1, AY1, AU1, AV1: integer;
  const AX2, AY2, AU2, AV2: integer;
  const AX3, AY3, AU3, AV3: integer;
  const ACc: LongWord; const ALump: integer; const ASec: Pold_sector_t);
var
  LL: Pglamrenderitem_t;
begin
  old_GrowAutomapLines(ABuf);

  LL := @ABuf.amrenderitems[ABuf.numamitems];
  LL.itemtype := GL_AM_TRIANGLE;

  LL.x1 := AX1;
  LL.y1 := AY1;
  LL.u1 := AU1 / FRACUNIT / 64;
  LL.v1 := AV1 / FRACUNIT / 64;

  LL.x2 := AX2;
  LL.y2 := AY2;
  LL.u2 := AU2 / FRACUNIT / 64;
  LL.v2 := AV2 / FRACUNIT / 64;

  LL.x3 := AX3;
  LL.y3 := AY3;
  LL.u3 := AU3 / FRACUNIT / 64;
  LL.v3 := AV3 / FRACUNIT / 64;

  LL.r := ((ACc shr 16) and $FF) / 255;
  LL.g := ((ACc shr 8) and $FF) / 255;
  LL.b := (ACc and $FF) / 255;

  LL.lump := ALump;
  LL.flat := ASec.floorpic;
  LL.sec := ASec;

  LL.hasangle := ASec.floorangle <> 0;
  if LL.hasangle then
  begin
    LL.angle := (ASec.floorangle / ANGLE_MAX) * 360.0;
    LL.anglex := ASec.flooranglex / FLATUVSCALE;
    LL.angley := ASec.floorangley / FLATUVSCALE;
  end;

  inc(ABuf.numamitems);
end;

end.
