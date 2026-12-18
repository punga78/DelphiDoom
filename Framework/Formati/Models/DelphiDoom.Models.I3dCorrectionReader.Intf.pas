{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - II3dCorrectionReader                        }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.I3dCorrectionReader.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Types, DelphiDoom.Models.I3d.Types, DelphiDoom.Models.Intf;

type
  /// <summary>Reads the text of the corrections of an I3D model</summary>
  II3dCorrectionReader = interface
    ['{B40D5E87-3C21-4A96-9F7B-62E8A1D05C39}']
    /// <summary>
    ///   The corrections of a text file in the order they are written; words before the first
    ///   "face" are skipped (and lines that start with //). Raises EModelsException if a
    ///   correction is not complete.
    /// </summary>
    function Parse(const AText: string): TArray<TI3dCorrection>;
  end;

implementation

end.
