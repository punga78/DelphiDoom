{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the default palette in 32 bits over Framework\Formati\Palette }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Palette.DefaultPalette;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Engine.Palette.Intf;

type
  /// <summary>
  ///   R_DefaultPalette of the old r_palette.pas: the palette comes from V_ReadPalette, the
  ///   colors from the unpacker of Framework\Formati\Palette; it is read the first time and then kept
  /// </summary>
  TEngineDefaultPalette = class(TInterfacedObject, IEngineDefaultPalette)
  strict private
    FUnpacker: IPaletteUnpacker;
    FColors: TEnginePalette;
    FLoaded: Boolean;
    FZone: IZoneAllocator;
  public
    /// <summary>
    ///   AUnpacker converts the 768 byte palette into color values and AZone is used to give the cached palette lump
    ///   back to the zone. Both are kept; raises EArgumentNilException if either is nil. Nothing is read until Colors
    ///   is called.
    /// </summary>
    /// <param name="AZone">Gives back the cached copy of the palette lump</param>
    /// <remarks>Raises EArgumentNilException if AUnpacker or AZone is nil</remarks>
    constructor Create(const AUnpacker: IPaletteUnpacker; const AZone: IZoneAllocator);
    /// <summary>
    ///   Returns a pointer to the 256 entry palette of the game. The first call reads the palette lump with
    ///   V_ReadPalette, unpacks it and sets the lump tag to cache; later calls return the same stored array without
    ///   reading again.
    /// </summary>
    function Colors: PEnginePalette;
  end;

implementation

uses
  d_delphi,
  v_data,
  DelphiDoom.Zone.Types;

const
  SUnpackerIsNil = 'TEngineDefaultPalette: the unpacker of the palette is nil';
  PALETTE_BYTES = 256 * 3;

{ TEngineDefaultPalette }

constructor TEngineDefaultPalette.Create(const AUnpacker: IPaletteUnpacker;
  const AZone: IZoneAllocator);
begin
  inherited Create;
  if not Assigned(AUnpacker) then
    raise EArgumentNilException.Create(SUnpackerIsNil);
  if not Assigned(AZone) then
    raise EArgumentNilException.Create('AZone');
  FUnpacker := AUnpacker;
  FZone := AZone;
end;

function TEngineDefaultPalette.Colors: PEnginePalette;
var
  LPalette: PByteArray;
  LSource: TBytes;
  LColors: TArray<Cardinal>;
begin
  if not FLoaded then
  begin
    LPalette := TVideoDataRoutines.V_ReadPalette(ZONE_TAG_STATIC);
    SetLength(LSource, PALETTE_BYTES);
    Move(LPalette^, LSource[0], PALETTE_BYTES);
    FZone.ChangeTag(LPalette, ZONE_TAG_CACHE);

    LColors := FUnpacker.Unpack(LSource);
    Move(LColors[0], FColors[0], SizeOf(TEnginePalette));
    FLoaded := True;
  end;
  Result := @FColors;
end;

end.
