{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the declaration of a model (idDeclModelDef)}
{                                                                              }
{  Port of Doom 3 (id Software): game\anim\Anim_Blend.cpp (idDeclModelDef:     }
{  DefaultDefinition, Parse, FreeData; the reading is in Framework\Formati\Models). }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DeclModelDef;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Base, DelphiDoom.Models.Anim.Intf, DelphiDoom.D3Game.DeclModelDef.Intf,
  DelphiDoom.D3Game.ModelDefParsers.Intf;

type
  /// <summary>
  ///   idDeclModelDef over the reader of <c>Framework\Formati\Models</c>: the text is read on the first find, a text that
  ///   does not give a definition makes the declaration default.
  /// </summary>
  TD3DeclModelDef = class(TDecl, ID3DeclModelDef)
  strict private
    FParsers: ID3ModelDefParsers;
    FModelDef: IModelDef;
  public
    /// <summary>The reader is asked for at each parse</summary>
    constructor Create(const AParsers: ID3ModelDefParsers);
    /// <summary><c>{ }</c></summary>
    function DefaultDefinition: AnsiString; override;
    /// <summary>idDeclModelDef::Parse</summary>
    function Parse(const AText: AnsiString): Boolean; override;
    /// <summary>Forgets the definition</summary>
    procedure FreeData; override;
    /// <summary>The definition of the last parse</summary>
    function GetModelDef: IModelDef;
  end;

implementation

constructor TD3DeclModelDef.Create(const AParsers: ID3ModelDefParsers);
begin
  inherited Create;
  FParsers := AParsers;
end;

function TD3DeclModelDef.DefaultDefinition: AnsiString;
begin
  Result := '{ }';
end;

function TD3DeclModelDef.Parse(const AText: AnsiString): Boolean;
var
  LParser: IModelDefParser;
begin
  FModelDef := nil;
  LParser := FParsers.GetParser;
  if not Assigned(LParser) then
    Exit(False);
  FModelDef := LParser.Parse(GetName, AText);
  Result := not FModelDef.Defaulted;
  if not Result then
    MakeDefault;
end;

procedure TD3DeclModelDef.FreeData;
begin
  FModelDef := nil;
end;

function TD3DeclModelDef.GetModelDef: IModelDef;
begin
  Result := FModelDef;
end;

end.
