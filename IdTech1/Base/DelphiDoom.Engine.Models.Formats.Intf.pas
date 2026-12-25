{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the formats of the 3D models given by a game           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Models.Formats.Intf;

{$I Doom32.inc}

interface

uses
  d_delphi,
  mdl_base;

type
  /// <summary>
  ///   The model formats that a game adds to the ones gl_models knows (MD2, DDMODEL, DMX, DLL): the I3D
  ///   models of Speed Haste. The composition root gives one to gld_ConfigureModelFormats; without it a
  ///   file of another format is the I_Error of before.
  /// </summary>
  IEngineModelFormats = interface
    ['{4C1E7A93-28B5-4F06-9D3A-E5B70C6F1824}']
    /// <summary>
    ///   Creates the model of a MODELDEF entry when AName has an extension of the format; the offsets and the
    ///   scales are the numbers of the MODELDEF (in map units). False, with a nil AModel, for an extension
    ///   that the format does not know. The caller owns the model.
    /// </summary>
    function TryCreate(const AName: string; const AXoffset, AYoffset, AZoffset: float;
      const AXscale, AYscale, AZscale: float; out AModel: TBaseModel): Boolean;
  end;

implementation

end.
