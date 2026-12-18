{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingSineTable                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingSineTable.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>The sines of the engine as 16.16 numbers (fixedsine)</summary>
  IImagingSineTable = interface
    ['{7C1E58B3-92A0-4F6D-B84A-35D9F0E27C16}']
    /// <summary>Entry AIndex (0..IMAGING_SINE_TABLE_SIZE - 1)</summary>
    function Sine(AIndex: Integer): Integer;
  end;

implementation

end.
