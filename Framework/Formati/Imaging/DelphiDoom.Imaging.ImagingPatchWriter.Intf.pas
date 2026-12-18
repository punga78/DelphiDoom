{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingPatchWriter                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingPatchWriter.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Writes a patch of Doom from a picture of palette indices (issue #167: FF_CreateDoomPatch of DD_FONT)</summary>
  IImagingPatchWriter = interface
    ['{C41B8D07-3E59-4A26-9F70-6D18A2E5B3C9}']
    /// <summary>
    ///   APixels holds AHeight rows of AWidth palette indices. The patch has a column for each column of the
    ///   picture; the posts are the runs of pixels that are not 0 (the transparent index), or one post for the
    ///   whole column when ASolid. The offsets are those of the patch (the center of the picture: ALeftOffset
    ///   and ATopOffset, which are the sprite offsets of the engine). A size that is negative, or a height above
    ///   255 (a post can not be longer), or a picture that does not have the pixels its size says, raises
    ///   EImagingException
    /// </summary>
    function Build(const APixels: TBytes; AWidth, AHeight: Integer; ASolid: Boolean; ALeftOffset,
      ATopOffset: Integer): TBytes; overload;
    /// <summary>The same with the offsets that DD_FONT used by default: half of the width and the height</summary>
    function Build(const APixels: TBytes; AWidth, AHeight: Integer; ASolid: Boolean): TBytes; overload;
    /// <summary>
    ///   The patch of W_TextureAsPatch (issue #242): the opaque pixels of AImage (Opaque is not 0), which may be
    ///   index 0, in posts of at most AMaxPostLength pixels (1..255); a column can be taller than 254 rows: from
    ///   the row 254 the top deltas are written as distances from the previous post, with empty posts of top
    ///   delta 254 that move the origin (the format of the tall patches). The width and the height go up to
    ///   32767; a size out of it, a post length out of 1..255 or an image with fewer pixels than its size says
    ///   raises EImagingException
    /// </summary>
    function BuildTall(const AImage: TImagingPatchImage; AMaxPostLength: Integer): TBytes;
  end;

implementation

end.
