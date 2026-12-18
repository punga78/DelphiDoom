{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingColumnRebuilder                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingColumnRebuilder.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Writes again the posts of a column from the transparency marks of its pixels</summary>
  IImagingColumnRebuilder = interface
    ['{B41D7C69-0E25-4A38-9F6B-5C18A2D7E403}']
    /// <summary>
    ///   ABlock has, from AColumnOffset, the header of the first post followed by AHeight
    ///   pixels; the posts are written there, in place, from the pixels and the AHeight marks
    ///   that start at AMarksOffset. The column ends with a topdelta of $FF
    /// </summary>
    procedure Rebuild(var ABlock: TBytes; AColumnOffset: Integer; const AMarks: TBytes;
      AMarksOffset, AHeight: Integer);
  end;

implementation

end.
