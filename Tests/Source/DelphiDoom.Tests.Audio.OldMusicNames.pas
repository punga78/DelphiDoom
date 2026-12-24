{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests - the list of mp3 names of s_sound.pas as it was before   }
{  TExternalMusicNames                                                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Audio.OldMusicNames;

interface

uses
  System.SysUtils, System.Classes;

type
  /// <summary>
  ///   Copy of S_GetListFromAlias and of the list of S_DoChangeMusic of IdTech1\Base\s_sound.pas at
  ///   54262e7a (issue #185). The TDStringList of d_delphi is a TStringList filled with the
  ///   copy of TDStrings.SetTextStr; the {$IF DEFINED(HERETIC) OR DEFINED(HEXEN)} is the
  ///   AHereticOrHexen argument
  /// </summary>
  TOldMusicNames = class(TObject)
  private
    class procedure SetTextStr(AList: TStringList; const AValue: string); static;
    class function toupper(ACh: Char): Char; static;
  public
    class function S_GetListFromAlias(const AText: string): TStringList; static;
    class function FileNames(const AMapname, AName, AAlias: string;
      AHereticOrHexen: Boolean): TArray<string>; static;
  end;

implementation

{ TOldMusicNames }

class function TOldMusicNames.toupper(ACh: Char): Char;
begin
  if (ACh >= 'a') and (ACh <= 'z') then
    result := Char(Ord(ACh) - 32)
  else
    result := ACh;
end;

class procedure TOldMusicNames.SetTextStr(AList: TStringList; const AValue: string);
var
  LP, LStart: PChar;
  LS: string;
begin
  AList.Clear;
  LP := Pointer(AValue);
  if Assigned(LP) then
    while LP^ <> #0 do
    begin
      LStart := LP;
      while not (CharInSet(LP^, [#0, #10, #13])) do inc(LP);
      SetString(LS, LStart, LP - LStart);
      AList.Add(LS);
      if LP^ = #13 then inc(LP);
      if LP^ = #10 then inc(LP);
    end;
end;

class function TOldMusicNames.S_GetListFromAlias(const AText: string): TStringList;
var
  LStmp: string;
  LI: integer;
begin
  result := TStringList.Create;
  if AText <> '' then
  begin
    LStmp := '';
    for LI := 1 to Length(AText) do
      if CharInSet(AText[LI], [' ', ',']) then
        LStmp := LStmp + #13#10
      else
        LStmp := LStmp + toupper(AText[LI]);
    SetTextStr(result, LStmp);
    for LI := result.count - 1 downto 0 do
      if result.strings[LI] = '' then
        result.Delete(LI);
  end;
end;

class function TOldMusicNames.FileNames(const AMapname, AName, AAlias: string;
  AHereticOrHexen: Boolean): TArray<string>;
var
  LI: integer;
  LAliases, LExternalmusicfilenames: TStringList;
begin
  LExternalmusicfilenames := TStringList.Create;
  try
    if AMapname <> '' then
    begin
      LExternalmusicfilenames.Add(AMapname + '.mp3');
      if AHereticOrHexen then
        LExternalmusicfilenames.Add('MUS_' + AMapname + '.mp3')
      else
        LExternalmusicfilenames.Add('d_' + AMapname + '.mp3');
    end;
    LExternalmusicfilenames.Add(AName + '.mp3');
    if AHereticOrHexen then
      LExternalmusicfilenames.Add('MUS_' + AName + '.mp3')
    else
    begin
      LExternalmusicfilenames.Add('d_' + AName + '.mp3');

    // JVAL: Add aliases in check list
      LAliases := S_GetListFromAlias(AAlias);
      for LI := 0 to LAliases.Count - 1 do
      begin
        LExternalmusicfilenames.Add(LAliases.strings[LI] + '.mp3');
        LExternalmusicfilenames.Add('d_' + LAliases.strings[LI] + '.mp3');
      end;
      LAliases.Free;
    end;
    Result := LExternalmusicfilenames.ToStringArray;
  finally
    LExternalmusicfilenames.Free;
  end;
end;

end.
