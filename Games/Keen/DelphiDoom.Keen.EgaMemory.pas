{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the video memory of the EGA                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.EgaMemory;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, DelphiDoom.Keen.Types, DelphiDoom.Keen.Intf, DelphiDoom.Keen.EgaMemory.Intf;

type
  /// <summary>
  ///   The video memory of the game: 4 planes (blue, green, red, intensity) of 64 KB, written at the same
  ///   offset by one instruction of the EGA. An offset wraps at 64 KB like the 16 bit offset of the C (the
  ///   floating screens of ID_RF go round the end of the memory). The write modes, the map mask and the latches
  ///   of the card are not state here: each operation of the video manager says what it does to the planes
  /// </summary>
  TKeenEgaMemory = class(TInterfacedObject, IKeenEgaMemory)
  strict private
    FPlanes: array[0..KEEN_EGA_PLANES - 1] of TBytes;
  public
    /// <summary>Creates the emulated EGA memory with all planes cleared.</summary>
    constructor Create;
    /// <summary>Reads a byte from the given plane at the given offset.</summary>
    function ReadByte(APlane, AOffset: Integer): Byte;
    /// <summary>Writes a byte to the given plane at the given offset.</summary>
    procedure WriteByte(APlane, AOffset: Integer; AValue: Byte);
    /// <summary>Copies a byte from the source offset to the destination offset.</summary>
    procedure CopyByte(ASourceOffset, ADestOffset: Integer);
    /// <summary>Fills the memory with the given color byte.</summary>
    procedure Fill(AColor: Byte);
    /// <summary>Returns the bytes of the given plane.</summary>
    function PlaneBytes(APlane: Integer): TBytes;
  end;

implementation

{ TKeenEgaMemory }

constructor TKeenEgaMemory.Create;
var
  LPlane: Integer;
begin
  inherited Create;
  for LPlane := 0 to KEEN_EGA_PLANES - 1 do
    SetLength(FPlanes[LPlane], KEEN_EGA_PLANE_BYTES);
end;

function TKeenEgaMemory.ReadByte(APlane, AOffset: Integer): Byte;
begin
  Result := FPlanes[APlane][AOffset and $FFFF];
end;

procedure TKeenEgaMemory.WriteByte(APlane, AOffset: Integer; AValue: Byte);
begin
  FPlanes[APlane][AOffset and $FFFF] := AValue;
end;

procedure TKeenEgaMemory.CopyByte(ASourceOffset, ADestOffset: Integer);
var
  LPlane: Integer;
  LLatch: array[0..KEEN_EGA_PLANES - 1] of Byte;
begin
  // the read loads the four latches, the write (mode 1, map mask 15) puts them in the four planes
  for LPlane := 0 to KEEN_EGA_PLANES - 1 do
    LLatch[LPlane] := FPlanes[LPlane][ASourceOffset and $FFFF];
  for LPlane := 0 to KEEN_EGA_PLANES - 1 do
    FPlanes[LPlane][ADestOffset and $FFFF] := LLatch[LPlane];
end;

procedure TKeenEgaMemory.Fill(AColor: Byte);
var
  LPlane: Integer;
begin
  // write mode 2: the plane gets $FF or $00 for each bit of the color
  for LPlane := 0 to KEEN_EGA_PLANES - 1 do
    if ((AColor shr LPlane) and 1) <> 0 then
      FillChar(FPlanes[LPlane][0], KEEN_EGA_PLANE_BYTES, $FF)
    else
      FillChar(FPlanes[LPlane][0], KEEN_EGA_PLANE_BYTES, 0);
end;

function TKeenEgaMemory.PlaneBytes(APlane: Integer): TBytes;
begin
  Result := Copy(FPlanes[APlane]);
end;

end.
