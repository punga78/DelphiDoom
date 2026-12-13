{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the declaration of a model               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DeclModelDef.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Anim.Intf;

type
  /// <summary>A declaration of type <c>model</c> (idDeclModelDef): it gives the definition it has read</summary>
  ID3DeclModelDef = interface
    ['{4F1B8C2A-7D35-4E9A-B061-9C3A52D7E814}']
    /// <summary>nil until the declaration is parsed, and when there is nothing to parse it with</summary>
    function GetModelDef: IModelDef;
  end;

implementation

end.
