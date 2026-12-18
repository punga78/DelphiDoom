{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingColumnExpander                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingColumnExpander.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Interpolates the 128 pixels of a column to a multiple of them</summary>
  IImagingColumnExpander = interface
    ['{4D6C92F1-A387-4B05-9E48-B1F0D3A7C625}']
    /// <summary>
    ///   Expands in place the 128 pixels of ABuffer to 129 * AFactor ones: the buffer must be
    ///   that long
    /// </summary>
    procedure Expand(var ABuffer: TImagingPixels; AFactor: Integer);
  end;

implementation

end.
