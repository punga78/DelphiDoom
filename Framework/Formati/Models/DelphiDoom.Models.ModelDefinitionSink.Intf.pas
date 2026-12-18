{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IModelDefinitionSink                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.ModelDefinitionSink.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Models.Definition.Types;

type
  /// <summary>What the parser gives: the models, the textures and the states, in the order they are written</summary>
  IModelDefinitionSink = interface
    ['{C0D93E41-7A52-4B1F-86E3-2F5A19B8C764}']
    /// <summary>Adds a model; the answer is its index (the one of a model with the same name if it is there)</summary>
    function AddModel(const AItem: TModelDefinitionItem): Integer;
    /// <summary>Adds a texture by its name (capital letters); the answer is its index</summary>
    function AddTexture(const AName: string): Integer;
    /// <summary>Adds a state that shows a model</summary>
    procedure AddState(const AState: TModelDefinitionState);
  end;

implementation

end.
