//------------------------------------------------------------------------------
//
//  DelphiDoom: Engine - palette of the game for the texture decoders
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

unit DelphiDoom.Engine.Texture.PaletteSource;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Texture.Types,
  DelphiDoom.Texture.Intf,
  DelphiDoom.Texture.TexturePaletteSource.Intf;

type
  /// <summary>
  ///   The palette that the patches and the flats are read with: default_palette of the video
  ///   unit, as it is when the decoder asks (it is created after the start of the game).
  ///   Without it (not loaded yet) every color is black
  /// </summary>
  TEngineTexturePaletteSource = class(TInterfacedObject, ITexturePaletteSource)
  public
    /// <summary>
    ///   Returns a copy of the first TEXTURE_PALETTE_SIZE colors of the default_palette of the video unit; every
    ///   color is 0 (black) while the palette is not loaded yet.
    /// </summary>
    function GetColors: TTexturePixels;
  end;

implementation

uses
  v_video;

{ TEngineTexturePaletteSource }

function TEngineTexturePaletteSource.GetColors: TTexturePixels;
var
  LIndex: Integer;
begin
  SetLength(Result, TEXTURE_PALETTE_SIZE);
  for LIndex := 0 to TEXTURE_PALETTE_SIZE - 1 do
    if Assigned(TVideoRoutines.default_palette) then
      Result[LIndex] := TVideoRoutines.default_palette[LIndex]
    else
      Result[LIndex] := 0;
end;

end.
