{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingColumnPainter                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingColumnPainter.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Clips a column of posts and copies it into a column of pixels</summary>
  IImagingColumnPainter = interface
    ['{8E3F5A12-6B47-4D90-A1C8-2F7D03E96B54}']
    /// <summary>
    ///   Copies the posts of the column that starts at ASourceOffset (the header of its first
    ///   post) into ACache, a column of ACacheHeight pixels that starts at ACacheOffset, with its
    ///   top at AOriginY. When AMarks is not empty the pixels that were written are marked
    ///   with $FF, from AMarksOffset
    /// </summary>
    procedure Paint(const ASource: TBytes; ASourceOffset: Integer; var ACache: TBytes;
      ACacheOffset, AOriginY, ACacheHeight: Integer; const AMarks: TBytes;
      AMarksOffset: Integer);
  end;

implementation

end.
