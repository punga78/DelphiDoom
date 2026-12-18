{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - II3dParser                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.I3dParser.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Types, DelphiDoom.Models.I3d.Types, DelphiDoom.Models.Intf,
  DelphiDoom.Models.I3d.Intf;

type
  /// <summary>Reads the bytes of an I3D file</summary>
  II3dParser = interface
    ['{2F68A0D4-91C7-4B3E-8A55-C4E7D0B19F36}']
    /// <summary>
    ///   Makes the model from the bytes of the file. Raises EModelsException if the file is not a
    ///   valid I3D (too short, wrong magic, an array or a reference outside the image, a texture
    ///   that is not in the file).
    /// </summary>
    function Parse(const ABytes: TBytes): II3dModel;
  end;

implementation

end.
