//------------------------------------------------------------------------------
//
//  DelphiDoom: Engine - sorts the dynamic lights of a frame of the OpenGL scene
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.GlScene.LightSorter;

interface

type
  /// <summary>
  ///   Sorts the buffer of the dynamic lights of the frame (dlbuffer, numdlitems of r_dynlights) by the square
  ///   distance from the camera, the closer light first (it was gld_SortDlights of gl_render.pas): the same
  ///   quick sort, so lights at the same distance end in the same order as before
  /// </summary>
  /// <remarks>
  ///   A plain class, no interface and no virtual method, called once per frame. It holds nothing: the buffer
  ///   is the one the light marker fills and gl_lightmaps reads
  /// </remarks>
  TEngineGlSceneLightSorter = class(TObject)
  strict private
    class procedure QuickSort(ALeft, ARight: Integer); static;
  public
    /// <summary>Sorts the lights of the buffer; nothing if it is empty</summary>
    procedure Sort;
  end;

implementation

uses
  r_dynlights;

{ TEngineGlSceneLightSorter }

class procedure TEngineGlSceneLightSorter.QuickSort(ALeft, ARight: Integer);
var
  LI, LJ: Integer;
  LTmp: dlsortitem_t;
  LSquaredist: Single;
begin
  repeat
    LI := ALeft;
    LJ := ARight;
    LSquaredist := TRendererDynLights.dlbuffer[(ALeft + ARight) shr 1].squaredist;
    repeat
      while TRendererDynLights.dlbuffer[LI].squaredist < LSquaredist do
        inc(LI);
      while TRendererDynLights.dlbuffer[LJ].squaredist > LSquaredist do
        dec(LJ);
      if LI <= LJ then
      begin
        LTmp := TRendererDynLights.dlbuffer[LI];
        TRendererDynLights.dlbuffer[LI] := TRendererDynLights.dlbuffer[LJ];
        TRendererDynLights.dlbuffer[LJ] := LTmp;
        inc(LI);
        dec(LJ);
      end;
    until LI > LJ;
    if ALeft < LJ then
      QuickSort(ALeft, LJ);
    ALeft := LI;
  until LI >= ARight;
end;

procedure TEngineGlSceneLightSorter.Sort;
begin
  if TRendererDynLights.numdlitems > 0 then
    QuickSort(0, TRendererDynLights.numdlitems - 1);
end;

end.
