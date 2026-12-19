{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IModelDefinitionParser                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.ModelDefinitionParser.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Models.Definition.Types, DelphiDoom.Models.ModelDefinitionSink.Intf;

type
  /// <summary>Reads the text of a MODELDEF lump</summary>
  IModelDefinitionParser = interface
    ['{7E52A8D3-19C4-4F06-B3A7-D86140E5F29B}']
    /// <summary>The parts of the text go to the sink in the order they are written; the problems are warnings</summary>
    procedure Parse(const AText: string; const ASink: IModelDefinitionSink);
  end;

implementation

end.
