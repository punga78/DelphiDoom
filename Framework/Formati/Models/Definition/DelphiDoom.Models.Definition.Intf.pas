{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - the contracts of the MODELDEF parser        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Definition.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Models.Definition.Types;

type
  /// <summary>What the parser asks to the game</summary>
  IModelDefinitionLookup = interface
    ['{4B7A1C92-5E30-4D68-A1F4-93C8D2E07B15}']
    /// <summary>The index of a state by its name (capital letters); negative if there is none</summary>
    function FindState(const AName: string): Integer;
  end;

implementation

end.
