{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL - the shader table as the      }
{  catalog of R_RemapShader                                                    }
{                                                                              }
{  R_FindShaderByName, RE_RegisterShaderLightMap(name, 0) and the walk of one   }
{  chain of hashTable of renderer\tr_shader.c over the shader table of this     }
{  library, for TQ3ShaderRemapper of IdTech4\Decl. Based on the Quake III      }
{  Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id Software,   }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Shader.Catalog;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Decl.Q3Shader.Calc.Intf, DelphiDoom.Q3Render.Intf;

type
  /// <summary>
  ///   The entries of an IQ3ShaderTable by name, for R_RemapShader. A handle is an index of the table; 0 is the
  ///   default shader, which is also what the table gives for a shader that could not be loaded (the C keeps a
  ///   shader of its own for it: see the README)
  /// </summary>
  TQ3ShaderTableCatalog = class(TInterfacedObject, IQ3ShaderCatalog)
  strict private
    FTable: IQ3ShaderTable;
  public
    /// <summary>Raises EArgumentNilException when the table is nil</summary>
    constructor Create(const ATable: IQ3ShaderTable);
    /// <summary>R_FindShaderByName: the most recent entry with that name, whatever its lightmap; 0 if none</summary>
    function FindShaderByName(const AName: AnsiString): Integer;
    /// <summary>RE_RegisterShaderLightMap(name, 0): R_FindShader with the lightmap index 0</summary>
    function RegisterShader(const AName: AnsiString): Integer;
    /// <summary>The entries with that name (any lightmap), the most recent first as the chain of the hash</summary>
    function ShadersNamed(const AStrippedName: AnsiString): TArray<Integer>;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.Q3Render.Shader.Table;

constructor TQ3ShaderTableCatalog.Create(const ATable: IQ3ShaderTable);
begin
  inherited Create;
  if not Assigned(ATable) then
    raise EArgumentNilException.Create('ATable');
  FTable := ATable;
end;

function TQ3ShaderTableCatalog.FindShaderByName(const AName: AnsiString): Integer;
var
  LShaders: TArray<Integer>;
begin
  if AName = '' then
    Exit(0);
  LShaders := ShadersNamed(AName);
  if Length(LShaders) = 0 then
    Exit(0);
  Result := LShaders[0];
end;

function TQ3ShaderTableCatalog.RegisterShader(const AName: AnsiString): Integer;
begin
  Result := FTable.FindShader(AName, 0);
end;

function TQ3ShaderTableCatalog.ShadersNamed(const AStrippedName: AnsiString): TArray<Integer>;
var
  LKey: AnsiString;
  LIndex: Integer;
  LFound: TList<Integer>;
begin
  LKey := AnsiString(TQ3ShaderTable.Key(AStrippedName));
  LFound := TList<Integer>.Create;
  try
    // entry 0 is tr.defaultShader and entry 1 the stencil shadow marker: their names cannot be asked for
    for LIndex := FTable.Count - 1 downto 2 do
      if FTable.GetEntry(LIndex).Name = LKey then
        LFound.Add(LIndex);
    Result := LFound.ToArray;
  finally
    LFound.Free;
  end;
end;

end.
