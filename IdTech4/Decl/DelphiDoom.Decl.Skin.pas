{******************************************************************************}
{                                                                              }
{  DelphiDoom: declaration manager - TDeclSkin, the "skin" declaration         }
{                                                                              }
{  Port of the declaration manager of Doom 3 (id Software, GPL v3):            }
{  framework\DeclSkin.h, DeclSkin.cpp. Copyright (C) 1999-2011 id Software     }
{  LLC, a ZeniMax Media company.                                               }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Decl.Skin;

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Base, DelphiDoom.Decl.Material.Intf;

type
  /// <summary>A skin: which material replaces which (idDeclSkin)</summary>
  IDeclSkin = interface
    ['{5E0C1A52-7B1E-4C0B-9D4B-4C6E3D0A0011}']
    /// <summary>Number of <c>model</c> keys of the skin</summary>
    function GetNumModelAssociations: Integer;
    /// <summary>The model name at the index, '' if out of range</summary>
    function GetAssociatedModel(const AIndex: Integer): AnsiString;
    /// <summary>Number of material replacements ("from" "to" pairs, wildcard included)</summary>
    function GetNumMappings: Integer;
    /// <summary>The material replaced by mapping <c>AIndex</c>; nil is the wildcard "*"</summary>
    function GetMappingFrom(const AIndex: Integer): IDecl;
    /// <summary>
    ///   The replacing material of mapping <c>AIndex</c>
    /// </summary>
    /// <param name="AIndex">0 to <c>GetNumMappings</c> - 1; no range check</param>
    function GetMappingTo(const AIndex: Integer): IDecl;
    /// <summary>
    ///   The material that stands for <c>AShader</c> (the first mapping whose "from" is it or the wildcard);
    ///   the shader itself when none matches or when it is not drawn (<c>AIsDrawn</c> is
    ///   <c>idMaterial::IsDrawn</c>); nil for nil.
    /// </summary>
    function RemapShaderBySkin(const AShader: IDecl; const AIsDrawn: Boolean): IDecl; overload;
    /// <summary>
    ///   As above with <c>idMaterial::IsDrawn</c> asked to the shader itself (<c>IDeclMaterial</c>); a shader that
    ///   is not a material counts as drawn.
    /// </summary>
    function RemapShaderBySkin(const AShader: IDecl): IDecl; overload;
  end;

  /// <summary>
  ///   <c>skin name { model "x"  "from" "to"  "*" "to" }</c>. The materials are declarations of type DECL_MATERIAL
  ///   found through the manager: they must be a registered type (a placeholder is enough).
  /// </summary>
  TDeclSkin = class(TDecl, IDeclSkin)
  strict private
    FAssociatedModels: TArray<AnsiString>;
    FFrom: TArray<IDecl>;
    FTo: TArray<IDecl>;
  public
    /// <summary>Number of model names the skin was declared for</summary>
    function GetNumModelAssociations: Integer;
    /// <summary>Name of the model at the index, '' if the index is out of range</summary>
    function GetAssociatedModel(const AIndex: Integer): AnsiString;
    /// <summary>Number of mappings read ("from" "to" pairs, wildcard included)</summary>
    function GetNumMappings: Integer;
    /// <summary>
    ///   The material that is replaced by mapping <c>AIndex</c>; nil for the wildcard <c>*</c>
    /// </summary>
    /// <param name="AIndex">0 to <c>GetNumMappings</c> - 1; no range check</param>
    function GetMappingFrom(const AIndex: Integer): IDecl;
    /// <summary>
    ///   The replacing material of mapping <c>AIndex</c>
    /// </summary>
    /// <param name="AIndex">0 to <c>GetNumMappings</c> - 1; no range check</param>
    function GetMappingTo(const AIndex: Integer): IDecl;
    /// <summary>
    ///   Returns the replacing material of the first mapping that names <c>AShader</c> or is the wildcard;
    ///   <c>AShader</c> itself when nothing matches or <c>AIsDrawn</c> is False (a nodraw surface, as a
    ///   collision hull, is never remapped); nil for a nil shader
    /// </summary>
    /// <param name="AIsDrawn">The result of <c>idMaterial::IsDrawn</c> for <c>AShader</c></param>
    function RemapShaderBySkin(const AShader: IDecl; const AIsDrawn: Boolean): IDecl; overload;
    /// <summary>
    ///   Same, asking <c>IsDrawn</c> to the shader when it is an <c>IDeclMaterial</c>; any other shader
    ///   counts as drawn
    /// </summary>
    function RemapShaderBySkin(const AShader: IDecl): IDecl; overload;
    /// <summary>A skin with the name of a material gets the text "_default name" (the implicit skin)</summary>
    function SetDefaultText: Boolean; override;
    function DefaultDefinition: AnsiString; override;
    function Parse(const AText: AnsiString): Boolean; override;
    procedure FreeData; override;
    function Size: NativeInt; override;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Lexer, DelphiDoom.IdLib.Text.Token, DelphiDoom.IdLib.Text.Strings, DelphiDoom.Decl.Types;

{ TDeclSkin }

function TDeclSkin.GetNumModelAssociations: Integer;
begin
  Result := Length(FAssociatedModels);
end;

function TDeclSkin.GetAssociatedModel(const AIndex: Integer): AnsiString;
begin
  if (AIndex >= 0) and (AIndex < Length(FAssociatedModels)) then
    Result := FAssociatedModels[AIndex]
  else
    Result := '';
end;

function TDeclSkin.GetNumMappings: Integer;
begin
  Result := Length(FTo);
end;

function TDeclSkin.GetMappingFrom(const AIndex: Integer): IDecl;
begin
  Result := FFrom[AIndex];
end;

function TDeclSkin.GetMappingTo(const AIndex: Integer): IDecl;
begin
  Result := FTo[AIndex];
end;

function TDeclSkin.RemapShaderBySkin(const AShader: IDecl; const AIsDrawn: Boolean): IDecl;
var
  LIndex: Integer;
begin
  if not Assigned(AShader) then
    Exit(nil);

  // never remap surfaces that were originally nodraw, like collision hulls
  if not AIsDrawn then
    Exit(AShader);

  for LIndex := 0 to High(FTo) do
    // nil = wildcard match
    if (not Assigned(FFrom[LIndex])) or (FFrom[LIndex] = AShader) then
      Exit(FTo[LIndex]);

  // didn't find a match or wildcard, so stay the same
  Result := AShader;
end;

function TDeclSkin.RemapShaderBySkin(const AShader: IDecl): IDecl;
var
  LMaterial: IDeclMaterial;
  LIsDrawn: Boolean;
begin
  LIsDrawn := True;
  if Assigned(AShader) and Supports(AShader, IDeclMaterial, LMaterial) then
    LIsDrawn := LMaterial.IsDrawn;
  Result := RemapShaderBySkin(AShader, LIsDrawn);
end;

procedure TDeclSkin.FreeData;
begin
  FFrom := nil;
  FTo := nil;
end;

function TDeclSkin.Size: NativeInt;
begin
  Result := InstanceSize;
end;

function TDeclSkin.SetDefaultText: Boolean;
begin
  // if there exists a material with the same name
  if Assigned(GetFinder.FindType(DECL_MATERIAL, GetName, False)) then
  begin
    SetText(AnsiString(Format('skin %s // IMPLICITLY GENERATED'#10'{'#10'_default %s'#10'}'#10,
      [string(GetName), string(GetName)])));
    Result := True;
  end
  else
    Result := False;
end;

function TDeclSkin.DefaultDefinition: AnsiString;
begin
  Result := '{'#10#9'"*"'#9'"_default"'#10'}';
end;

function TDeclSkin.Parse(const AText: AnsiString): Boolean;
var
  LSource: TIdLexer;
  LToken, LToken2: TIdToken;
  LFinder: IDeclFinder;
begin
  LSource := OpenLexer(AText);
  try
    LFinder := GetFinder;
    FAssociatedModels := nil;
    while True do
    begin
      if not LSource.ReadToken(LToken) then
        Break;
      if TIdStrings.Icmp(LToken.Text, '}') = 0 then
        Break;
      if not LSource.ReadToken(LToken2) then
      begin
        LSource.Warning('Unexpected end of file', []);
        MakeDefault;
        Exit(False);
      end;

      if TIdStrings.Icmp(LToken.Text, 'model') = 0 then
      begin
        SetLength(FAssociatedModels, Length(FAssociatedModels) + 1);
        FAssociatedModels[High(FAssociatedModels)] := LToken2.Text;
        Continue;
      end;

      SetLength(FFrom, Length(FFrom) + 1);
      SetLength(FTo, Length(FTo) + 1);
      if TIdStrings.Icmp(LToken.Text, '*') = 0 then
        // wildcard
        FFrom[High(FFrom)] := nil
      else
        FFrom[High(FFrom)] := LFinder.FindType(DECL_MATERIAL, LToken.Text);
      FTo[High(FTo)] := LFinder.FindType(DECL_MATERIAL, LToken2.Text);
    end;
  finally
    LSource.Free;
  end;
  // the original returns false here although nothing went wrong; the manager ignores the result
  Result := True;
end;

end.
