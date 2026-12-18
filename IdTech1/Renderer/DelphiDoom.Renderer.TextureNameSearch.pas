{******************************************************************************}
{                                                                              }
{  DelphiDoom: renderer library - search of a texture name                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
//
// The search of R_CheckTextureNumForName and R_SafeTextureNumForName (issue #266)

unit DelphiDoom.Renderer.TextureNameSearch;

{$I DelphiDoom.Renderer.inc}

interface

uses
  DelphiDoom.MathCore.Intf,
  DelphiDoom.MathCore.StringHashTable.Intf,
  DelphiDoom.Renderer.Types;

type
  /// <summary>Looks for a texture by its name of 8 bytes</summary>
  TRendererTextureNameSearch = class sealed
  strict private
    class function IsName(const ATexture: Pointer; const AKey: Int64): Boolean; static;
  public
    /// <summary>
    ///   Only AName is put in upper case: the stored names are compared as the 8 bytes they are,
    ///   padding included. ATable remembers the last number found for a name; a remembered number
    ///   that still has that name wins over an earlier texture with the same name. It is not asked
    ///   for the names that are empty, start with '-' or are too long
    /// </summary>
    class function Find(const AName: string; const ATextures: PRendererTextureNameList; const ACount: Integer;
      const ATable: IStringHashTable): TRendererTextureName; static;
  end;

implementation

uses
  DelphiDoom.TextureDefs.Names;

{ TRendererTextureNameSearch }

class function TRendererTextureNameSearch.IsName(const ATexture: Pointer; const AKey: Int64): Boolean;
begin
  Result := PInt64(ATexture)^ = AKey;
end;

class function TRendererTextureNameSearch.Find(const AName: string; const ATextures: PRendererTextureNameList;
  const ACount: Integer; const ATable: IStringHashTable): TRendererTextureName;
var
  LKey: Int64;
  LBytes: array[0..7] of AnsiChar absolute LKey;
  LHint: Integer;
  LIndex: Integer;
begin
  Result.Index := -1;
  Result.Upper := '';
  if AName = '' then
  begin
    Result.Kind := tnkEmpty;
    Exit;
  end;

  if AName[1] = '-' then
  begin
    Result.Kind := tnkNoTexture;
    Exit;
  end;

  Result.Upper := TTextureDefsNames.UpperAscii(AName);
  if Length(Result.Upper) > 8 then
  begin
    Result.Kind := tnkTooLong;
    Exit;
  end;

  // the bytes of TWadRoutines.stringtochar8: the low byte of each character, then zeros
  LKey := 0;
  for LIndex := 1 to Length(Result.Upper) do
    LBytes[LIndex - 1] := AnsiChar(Result.Upper[LIndex]);

  Result.Kind := tnkFound;
  LHint := ATable.IndexOf(Result.Upper);
  if (LHint >= 0) and (LHint < ACount) and IsName(ATextures[LHint], LKey) then
  begin
    Result.Index := LHint;
    Exit;
  end;

  for LIndex := 0 to ACount - 1 do
    if IsName(ATextures[LIndex], LKey) then
    begin
      Result.Index := LIndex;
      ATable.Update(Result.Upper, LIndex);
      Exit;
    end;

  Result.Kind := tnkNotFound;
end;

end.
