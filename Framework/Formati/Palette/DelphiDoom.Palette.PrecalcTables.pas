{******************************************************************************}
{                                                                              }
{  DelphiDoom: palette library - the precalculated color tables                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Palette.PrecalcTables;

{$I DelphiDoom.Palette.inc}

interface

uses
  System.SysUtils, DelphiDoom.Palette.Types, DelphiDoom.Palette.Intf;

type
  /// <summary>The tables of R_InitPrecalc, computed on request, each in one flat array</summary>
  TPrecalcTables = class(TInterfacedObject, IPrecalcTables)
  strict private
    const
      FRAC_BITS = 16;
    class procedure CheckChannel(AChannel, AMaximum: Integer); static;
    class function MultiplyRed(ALight, AColor: Integer): Integer; static;
    class function FogRed(ALight, AColor: Integer): Integer; static;
  public
    /// <summary>
    /// Builds the light-times-color table of one channel (256 lights by 256 colors).
    /// </summary>
    /// <param name="AChannel">0 for the blue/low byte, 1 for green, 2 for red.</param>
    /// <returns>65536 entries, index Light * 256 + Color, already shifted into the channel position.</returns>
    /// <remarks>Raises EPaletteException for a channel outside 0..2.</remarks>
    function Multiply(AChannel: Integer): TArray<Integer>;
    /// <summary>
    /// Builds the fog-blend table of one channel (256 lights by 256 colors).
    /// </summary>
    /// <param name="AChannel">0, 1 or 2; the value is shifted left by 8 * AChannel.</param>
    /// <returns>65536 entries, index Light * 256 + Color.</returns>
    /// <remarks>Raises EPaletteException for a channel outside 0..2.</remarks>
    function Fog(AChannel: Integer): TArray<Integer>;
    /// <summary>
    /// Converts a 16-bit light value to a row of the 256-light tables.
    /// </summary>
    /// <returns>ALight shifted right by 8, capped at 255.</returns>
    function LightIndex(ALight: Integer): Integer;
    /// <summary>
    /// Table that replicates a byte into the four bytes of a 32-bit value.
    /// </summary>
    /// <returns>256 entries, value * $01010101.</returns>
    function ByteToLong: TArray<Cardinal>;
    /// <summary>
    /// Table that replicates a byte into the two bytes of a 16-bit value.
    /// </summary>
    /// <returns>256 entries, value * $0101.</returns>
    function ByteToWord: TArray<Cardinal>;
    /// <summary>
    /// Table of the inverse colormap in gray levels.
    /// </summary>
    /// <returns>768 entries in $00RRGGBB form with equal channels, 255 - Index div 6.</returns>
    function InverseColor: TArray<Cardinal>;
    /// <summary>
    /// Table that halves a sum of two channel values, placed in the position of the channel.
    /// </summary>
    /// <param name="AChannel">0 or 1 for the plain value, 2 for green (shift 8), 3 for red (shift 16).</param>
    /// <returns>512 entries, Index div 2 shifted by the channel.</returns>
    /// <remarks>Raises EPaletteException for a channel outside 0..3.</remarks>
    function Average(AChannel: Integer): TArray<Cardinal>;
    /// <summary>
    /// Table for the saturated sum of two bytes.
    /// </summary>
    /// <returns>512 entries: the index up to 255, then 255.</returns>
    function AddClamp: TBytes;
  end;

implementation

{ TPrecalcTables }

class procedure TPrecalcTables.CheckChannel(AChannel, AMaximum: Integer);
begin
  if (AChannel < 0) or (AChannel > AMaximum) then
    raise EPaletteException.CreateFmt(SChannelInvalid, [AChannel]);
end;

class function TPrecalcTables.MultiplyRed(ALight, AColor: Integer): Integer;
begin
  Result := (ALight * AColor * 256) shr FRAC_BITS;
end;

class function TPrecalcTables.FogRed(ALight, AColor: Integer): Integer;
begin
  Result := 255 - (ALight * (255 - AColor)) shr 8;
  Result := (Result * (256 - ALight) + MultiplyRed(ALight, AColor) * ALight) shr 8;
end;

function TPrecalcTables.Multiply(AChannel: Integer): TArray<Integer>;
var
  LLight: Integer;
  LColor: Integer;
begin
  CheckChannel(AChannel, 2);
  SetLength(Result, 256 * 256);
  for LLight := 0 to 255 do
    for LColor := 0 to 255 do
      case AChannel of
        0: Result[LLight * 256 + LColor] := MultiplyRed(LLight, LColor);
        1: Result[LLight * 256 + LColor] := (MultiplyRed(LLight, LColor) shl 8) and $FF00;
      else
        Result[LLight * 256 + LColor] := (LLight * LColor * 256) and $FF0000;
      end;
end;

function TPrecalcTables.Fog(AChannel: Integer): TArray<Integer>;
var
  LLight: Integer;
  LColor: Integer;
begin
  CheckChannel(AChannel, 2);
  SetLength(Result, 256 * 256);
  for LLight := 0 to 255 do
    for LColor := 0 to 255 do
      Result[LLight * 256 + LColor] := FogRed(LLight, LColor) shl (8 * AChannel);
end;

function TPrecalcTables.LightIndex(ALight: Integer): Integer;
begin
  Result := ALight shr 8;
  if Result > 255 then
    Result := 255;
end;

function TPrecalcTables.ByteToLong: TArray<Cardinal>;
var
  LIndex: Integer;
begin
  SetLength(Result, 256);
  for LIndex := 0 to 255 do
    Result[LIndex] := Cardinal(LIndex) * $01010101;
end;

function TPrecalcTables.ByteToWord: TArray<Cardinal>;
var
  LIndex: Integer;
begin
  SetLength(Result, 256);
  for LIndex := 0 to 255 do
    Result[LIndex] := Cardinal(LIndex) * $0101;
end;

function TPrecalcTables.InverseColor: TArray<Cardinal>;
var
  LIndex: Integer;
  LLevel: Cardinal;
begin
  SetLength(Result, 768);
  for LIndex := 0 to 767 do
  begin
    LLevel := Cardinal(255 - LIndex div 6);
    Result[LIndex] := LLevel + (LLevel shl 8) + (LLevel shl 16);
  end;
end;

function TPrecalcTables.Average(AChannel: Integer): TArray<Cardinal>;
var
  LIndex: Integer;
begin
  CheckChannel(AChannel, 3);
  SetLength(Result, 512);
  for LIndex := 0 to 511 do
    case AChannel of
      0, 1: Result[LIndex] := Cardinal(LIndex div 2);
      2: Result[LIndex] := Cardinal(LIndex div 2) shl 8;
    else
      Result[LIndex] := Cardinal(LIndex div 2) shl 16;
    end;
end;

function TPrecalcTables.AddClamp: TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, 512);
  for LIndex := 0 to 511 do
    if LIndex > 255 then
      Result[LIndex] := 255
    else
      Result[LIndex] := Byte(LIndex);
end;

end.
