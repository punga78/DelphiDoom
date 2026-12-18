{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingPatchReader                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingPatchReader.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Decodes the lump of a patch</summary>
  IImagingPatchReader = interface
    ['{C7058F3D-4AE1-4B96-A2D4-E83B6F10927C}']
    /// <summary>The picture and the opacity mask of the patch</summary>
    function Read(const ALump: TBytes): TImagingPatchImage;
  end;

implementation

end.
