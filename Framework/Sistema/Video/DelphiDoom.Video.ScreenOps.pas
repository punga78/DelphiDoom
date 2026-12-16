{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the loops of v_video that run over a screen      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.ScreenOps;

{$I DelphiDoom.Video.inc}

interface

uses
  DelphiDoom.Video.Stretch;

type
  /// <summary>
  ///   The hot loops that v_video runs over a whole screen or a part of it: copy without the
  ///   transparent pixels, shade (halve the colors), remove the transparent index. Static functions on plain
  ///   pointers: no interfaces, no allocation, no calls inside the loops; v_video keeps the
  ///   choice of the screens and of the depth, and the loops are the ones that were there
  /// </summary>
  TVideoScreenOps = class sealed
  public
    /// <summary>Copies the pixels that are not 0 (four at once when all four are 0)</summary>
    class procedure CopyTransparent8(ASource, ADestination: PByte; ACount: Integer); static;
    /// <summary>Copies the pixels that are not 0 from an 8 bit screen to a 32 bit one through the palette</summary>
    class procedure CopyTransparent32(ASource: PByte; ADestination, APalette: PLongWord; ACount: Integer); static;
    /// <summary>Halves the 8 bit channels of ACount bytes (a 32 bit screen is ACount = pixels * 4)</summary>
    class procedure Shade32(ASource: PByte; ACount: Integer); static;
    /// <summary>Maps ACount 8 bit pixels through a colormap of 256 entries</summary>
    class procedure ShadeIndexed(ASource: PByte; AColorMap: PByte; ACount: Integer); static;
    /// <summary>Halves the three color channels of ACount 32 bit pixels and sets the alpha (OpenGL)</summary>
    class procedure ShadeOpaque32(ASource: PByte; ACount: Integer); static;
    /// <summary>Replaces the index 0 with AApprox in ACount pixels</summary>
    class procedure RemoveTransparency(ASource: PByte; AApprox: Byte; ACount: Integer); static;
    /// <summary>
    ///   Fills AHeight rows of AWidth bytes (a screen of 8 bit pixels, the rows one after the other) with a flat of
    ///   64x64 pixels repeated (ASource: 4096 bytes); row y takes the row y mod 64 of the flat
    /// </summary>
    class procedure TileFlat64(ASource, ADestination: PByte; AWidth, AHeight: Integer); static;
  end;

implementation

{ TVideoScreenOps }

class procedure TVideoScreenOps.CopyTransparent8(ASource, ADestination: PByte; ACount: Integer);
begin
  while ACount > 4 do
  begin
    if PLongWord(ASource)^ = 0 then
    begin
      Inc(ADestination, 4);
      Inc(ASource, 4);
      Dec(ACount, 4)
    end
    else
    begin
      if ASource^ <> 0 then
        ADestination^ := ASource^;
      Inc(ADestination);
      Inc(ASource);
      Dec(ACount);
    end;
  end;
  while ACount > 0 do
  begin
    if ASource^ <> 0 then
      ADestination^ := ASource^;
    Inc(ADestination);
    Inc(ASource);
    Dec(ACount);
  end;
end;

class procedure TVideoScreenOps.CopyTransparent32(ASource: PByte; ADestination, APalette: PLongWord; ACount: Integer);
begin
  while ACount > 0 do
  begin
    if ASource^ <> 0 then
      ADestination^ := PVideoLongWordRow(APalette)[ASource^];
    Inc(ADestination);
    Inc(ASource);
    Dec(ACount);
  end;
end;

class procedure TVideoScreenOps.Shade32(ASource: PByte; ACount: Integer);
begin
  while ACount > 16 do
  begin
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);

    Dec(ACount, 16);
  end;

  while ACount > 4 do
  begin
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);
      ASource^ := ASource^ shr 1;
      Inc(ASource);

    Dec(ACount, 4);
  end;

  while ACount > 0 do
  begin
    ASource^ := ASource^ shr 1;
    Inc(ASource);
    Dec(ACount);
  end;
end;

class procedure TVideoScreenOps.ShadeIndexed(ASource: PByte; AColorMap: PByte; ACount: Integer);
begin
  while ACount > 0 do
  begin
    ASource^ := PVideoByteRow(AColorMap)[ASource^];
    Inc(ASource);
    Dec(ACount);
  end;
end;

class procedure TVideoScreenOps.ShadeOpaque32(ASource: PByte; ACount: Integer);
begin
  while ACount > 0 do
  begin
    ASource^ := ASource^ shr 1;
    Inc(ASource);
    ASource^ := ASource^ shr 1;
    Inc(ASource);
    ASource^ := ASource^ shr 1;
    Inc(ASource);
    ASource^ := ASource^ or $80;
    Inc(ASource);
    Dec(ACount);
  end;
end;

class procedure TVideoScreenOps.RemoveTransparency(ASource: PByte; AApprox: Byte; ACount: Integer);
begin
  while ACount > 0 do
  begin
    if ASource^ = 0 then
      ASource^ := AApprox;
    Inc(ASource);
    Dec(ACount);
  end;
end;

class procedure TVideoScreenOps.TileFlat64(ASource, ADestination: PByte; AWidth, AHeight: Integer);
var
  LRow: Integer;
  LRowSource: PByte;
  LTiles: Integer;
  LTile: Integer;
begin
  LTiles := AWidth div 64;
  for LRow := 0 to AHeight - 1 do
  begin
    LRowSource := PByte(NativeInt(ASource) + (LRow and 63) * 64);
    for LTile := 0 to LTiles - 1 do
    begin
      Move(LRowSource^, ADestination^, 64);
      Inc(ADestination, 64);
    end;
    if AWidth and 63 <> 0 then
    begin
      Move(LRowSource^, ADestination^, AWidth and 63);
      Inc(ADestination, AWidth and 63);
    end;
  end;
end;

end.