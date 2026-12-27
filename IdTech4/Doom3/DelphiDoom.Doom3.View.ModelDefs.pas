{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the mesh a model name stands for            }
{                                                                              }
{  Follows the keys "inherit", "mesh", "skin" and "offset" of                  }
{  idDeclModelDef::Parse (game\anim\Anim_Blend.cpp, id Software); the          }
{  animations and the channels are skipped. Based on the Doom 3 GPL Source     }
{  Code (id Software). Copyright (C) 1999-2011 id Software LLC, a ZeniMax      }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt).                          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.ModelDefs;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.IdLib.Text.Lexer, DelphiDoom.Doom3.View.Types;

type
  /// <summary>Turns the value of a "model" key into a model file: a file name, or the mesh of a modelDef</summary>
  TD3ViewModelDefs = class
  strict private
    FDecls: IDeclFinder;
    function TryReadDecl(const AName: AnsiString; const ADepth: Integer; var AInfo: TD3ViewModelInfo): Boolean;
    procedure ReadBody(const ALexer: TIdLexer; const ADepth: Integer; var AInfo: TD3ViewModelInfo);
  public
    /// <summary>Over the declarations, with the type "model" registered; EArgumentNilException when nil</summary>
    constructor Create(const ADecls: IDeclFinder);
    /// <summary>True when the file extension is one of a model the viewer draws</summary>
    class function IsModelFile(const AName: string): Boolean; static;
    /// <summary>False when the name is neither a model file nor a modelDef with a mesh</summary>
    function TryResolve(const AName: string; out AInfo: TD3ViewModelInfo): Boolean;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.IdLib.Text.Token, DelphiDoom.IdLib.Math.Vec3;

const
  // a modelDef that inherits from itself must not loop
  MAX_INHERIT_DEPTH = 16;

constructor TD3ViewModelDefs.Create(const ADecls: IDeclFinder);
begin
  inherited Create;
  if not Assigned(ADecls) then
    raise EArgumentNilException.Create('ADecls');
  FDecls := ADecls;
end;

class function TD3ViewModelDefs.IsModelFile(const AName: string): Boolean;
var
  LExtension: string;
begin
  LExtension := ExtractFileExt(AName);
  Result := SameText(LExtension, '.md5mesh') or SameText(LExtension, '.ase') or SameText(LExtension, '.lwo');
end;

function TD3ViewModelDefs.TryResolve(const AName: string; out AInfo: TD3ViewModelInfo): Boolean;
begin
  AInfo := Default(TD3ViewModelInfo);
  if AName = '' then
    Exit(False);
  if IsModelFile(AName) then
  begin
    AInfo.MeshPath := AName;
    Exit(True);
  end;
  Result := TryReadDecl(AnsiString(AName), 0, AInfo) and IsModelFile(AInfo.MeshPath);
end;

function TD3ViewModelDefs.TryReadDecl(const AName: AnsiString; const ADepth: Integer;
  var AInfo: TD3ViewModelInfo): Boolean;
var
  LDecl: IDecl;
  LLexer: TIdLexer;
  LText: AnsiString;
begin
  if ADepth >= MAX_INHERIT_DEPTH then
    Exit(False);
  LDecl := FDecls.FindType(DECL_MODELDEF, AName, False);
  if not Assigned(LDecl) then
    Exit(False);
  LText := LDecl.GetText;
  LLexer := TIdLexer.Create(DECL_LEXER_FLAGS);
  try
    if LLexer.LoadMemory(LText, LDecl.GetName) and LLexer.SkipUntilString('{') then
      ReadBody(LLexer, ADepth, AInfo);
  finally
    LLexer.Free;
  end;
  Result := True;
end;

procedure TD3ViewModelDefs.ReadBody(const ALexer: TIdLexer; const ADepth: Integer; var AInfo: TD3ViewModelInfo);
var
  LToken: TIdToken;
  LKey: string;
  LOffset: array[0..2] of Single;
begin
  while ALexer.ReadToken(LToken) do
  begin
    LKey := string(LToken.Text);
    if LKey = '}' then
      Exit;
    // the blocks of the animations and of the channels
    if LKey = '{' then
      ALexer.SkipBracedSection(False)
    else if SameText(LKey, 'inherit') then
    begin
      if ALexer.ReadToken(LToken) then
        TryReadDecl(LToken.Text, ADepth + 1, AInfo);
    end
    else if SameText(LKey, 'mesh') then
    begin
      if ALexer.ReadToken(LToken) then
        AInfo.MeshPath := string(LToken.Text);
    end
    else if SameText(LKey, 'skin') then
    begin
      if ALexer.ReadToken(LToken) then
        AInfo.Skin := string(LToken.Text);
    end
    else if SameText(LKey, 'offset') then
    begin
      if ALexer.Parse1DMatrix(3, LOffset) then
        AInfo.Offset := TIdVec3.Create(LOffset[0], LOffset[1], LOffset[2]);
    end;
  end;
end;

end.
