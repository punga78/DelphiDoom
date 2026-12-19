{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IMd2Parser                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md2Parser.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Types, DelphiDoom.Models.Md2Model.Intf;

type
  /// <summary>Reads the bytes of an MD2 file</summary>
  IMd2Parser = interface
    ['{A93F5D12-7C0B-4E48-B2D6-4F8A1E6C9B07}']
    /// <summary>
    ///   Makes the model from the bytes of the file. The placement is applied to the vertexes, in
    ///   Quake axis order (x forward, y left, z up): the model gets the order of the renderer
    ///   (the old x, y, z become z, x, y). Raises EModelsException if the file is not a valid MD2
    ///   (too short, wrong magic, offsets or indexes outside the file).
    /// </summary>
    function Parse(const ABytes: TBytes; const APlacement: TModelPlacement): IMd2Model;
  end;

implementation

end.
