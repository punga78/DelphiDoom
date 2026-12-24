{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the neutral DDTABLES text                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.DataFormat;

{$I DelphiDoom.TableExport.inc}

interface

uses
  DelphiDoom.TableExport.Types;

type
  /// <summary>
  ///   The words, the names of the columns and the coding of the texts of the neutral DDTABLES text
  ///   (issue #272): one line for each record, the fields separated by a tab. The names of the
  ///   numeric columns are the names of the fields of TExportThingField and TExportStateField
  ///   without their prefix, so a field added to the model is a column too
  /// </summary>
  TExportDataFormat = class sealed
  public
    const
      /// <summary>The first word of the text</summary>
      SIGNATURE = 'DDTABLES';
      /// <summary>The version of the text that this library writes and reads</summary>
      VERSION = 1;
      /// <summary>The words that start a section, the line of the columns and the end</summary>
      SECTION_SPRITES = 'SPRITES';
      SECTION_STATES = 'STATES';
      SECTION_THINGS = 'THINGS';
      SECTION_SOUNDS = 'SOUNDS';
      SECTION_MUSIC = 'MUSIC';
      /// <summary>
      ///   The optional sections after MUSIC with the names of the values of an enumeration of the engine, one
      ///   for each enumeration: "NAMES", the kind (State, Sprite, Mobj...) and the count (issue #272, slice 7)
      /// </summary>
      SECTION_NAMES = 'NAMES';
      COLUMNS = 'COLUMNS';
      FINISH = 'END';
      /// <summary>The columns of a state that are not in TExportStateField</summary>
      COLUMN_STATE_NAME = 'Name';
      COLUMN_SPRITE_NAME = 'SpriteName';
      COLUMN_HAS_ACTION = 'HasAction';
      COLUMN_ACTION = 'Action';
      COLUMN_HAS_PARAMS = 'HasParams';
      COLUMN_PARAMS = 'Params';
      /// <summary>The separator of the fields</summary>
      SEPARATOR = #9;
    /// <summary>The name of the column of a number of a thing (tfSpawnState is SpawnState)</summary>
    class function ThingFieldName(AField: TExportThingField): string; static;
    /// <summary>The name of the column of a text of a thing (ttHitObituary is HitObituary)</summary>
    class function ThingTextName(AText: TExportThingText): string; static;
    /// <summary>The name of the column of a number of a sound (sdPriority is Priority)</summary>
    class function SoundFieldName(AField: TExportSoundField): string; static;
    /// <summary>The name of the column of a text of a sound (stTagName is TagName)</summary>
    class function SoundTextName(AText: TExportSoundText): string; static;
    /// <summary>The name of the column of a text of a song (mtMapName is MapName)</summary>
    class function MusicTextName(AText: TExportMusicText): string; static;
    /// <summary>The name of the column of a number of a state (sfNextState is NextState)</summary>
    class function StateFieldName(AField: TExportStateField): string; static;
    /// <summary>The word of an enumeration in a section NAMES (eeRenderStyle is RenderStyle)</summary>
    class function EnumKindName(AKind: TExportEnum): string; static;
    /// <summary>The enumeration of a word of a section NAMES, whatever the case; False if it is none</summary>
    class function TryEnumKind(const AName: string; out AKind: TExportEnum): Boolean; static;
    /// <summary>A text that has no tab and no line break: backslash, tab, CR and LF become \\, \t, \r, \n</summary>
    class function Encode(const AText: string): string; static;
    /// <summary>The text of Encode back; False if a backslash is not one of the four escapes</summary>
    class function TryDecode(const AText: string; out AValue: string): Boolean; static;
    /// <summary>The fields of a line; an empty field stays (two tabs are an empty field between them)</summary>
    class function SplitFields(const ALine: string): TArray<string>; static;
    /// <summary>A boolean as a field: 1 or 0</summary>
    class function BooleanText(AValue: Boolean): string; static;
  end;

implementation

uses
  System.SysUtils, System.TypInfo;

{ TExportDataFormat }

class function TExportDataFormat.ThingFieldName(AField: TExportThingField): string;
begin
  Result := Copy(GetEnumName(TypeInfo(TExportThingField), Ord(AField)), 3, MaxInt);
end;

class function TExportDataFormat.ThingTextName(AText: TExportThingText): string;
begin
  Result := Copy(GetEnumName(TypeInfo(TExportThingText), Ord(AText)), 3, MaxInt);
end;

class function TExportDataFormat.SoundFieldName(AField: TExportSoundField): string;
begin
  Result := Copy(GetEnumName(TypeInfo(TExportSoundField), Ord(AField)), 3, MaxInt);
end;

class function TExportDataFormat.SoundTextName(AText: TExportSoundText): string;
begin
  Result := Copy(GetEnumName(TypeInfo(TExportSoundText), Ord(AText)), 3, MaxInt);
end;

class function TExportDataFormat.MusicTextName(AText: TExportMusicText): string;
begin
  Result := Copy(GetEnumName(TypeInfo(TExportMusicText), Ord(AText)), 3, MaxInt);
end;

class function TExportDataFormat.StateFieldName(AField: TExportStateField): string;
begin
  Result := Copy(GetEnumName(TypeInfo(TExportStateField), Ord(AField)), 3, MaxInt);
end;

class function TExportDataFormat.EnumKindName(AKind: TExportEnum): string;
begin
  Result := Copy(GetEnumName(TypeInfo(TExportEnum), Ord(AKind)), 3, MaxInt);
end;

class function TExportDataFormat.TryEnumKind(const AName: string; out AKind: TExportEnum): Boolean;
var
  LKind: TExportEnum;
begin
  for LKind := Low(TExportEnum) to High(TExportEnum) do
    if SameText(AName, EnumKindName(LKind)) then
    begin
      AKind := LKind;
      Exit(True);
    end;
  AKind := Low(TExportEnum);
  Result := False;
end;

class function TExportDataFormat.Encode(const AText: string): string;
var
  LBuilder: TStringBuilder;
  LChar: Char;
begin
  LBuilder := TStringBuilder.Create(Length(AText));
  try
    for LChar in AText do
      case LChar of
        '\': LBuilder.Append('\\');
        #9: LBuilder.Append('\t');
        #10: LBuilder.Append('\n');
        #13: LBuilder.Append('\r');
      else
        LBuilder.Append(LChar);
      end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

class function TExportDataFormat.TryDecode(const AText: string; out AValue: string): Boolean;
var
  LBuilder: TStringBuilder;
  LIndex: Integer;
begin
  AValue := '';
  LBuilder := TStringBuilder.Create(Length(AText));
  try
    LIndex := 1;
    while LIndex <= Length(AText) do
    begin
      if AText[LIndex] <> '\' then
        LBuilder.Append(AText[LIndex])
      else
      begin
        if LIndex = Length(AText) then
          Exit(False);
        Inc(LIndex);
        case AText[LIndex] of
          '\': LBuilder.Append('\');
          't': LBuilder.Append(#9);
          'n': LBuilder.Append(#10);
          'r': LBuilder.Append(#13);
        else
          Exit(False);
        end;
      end;
      Inc(LIndex);
    end;
    AValue := LBuilder.ToString;
    Result := True;
  finally
    LBuilder.Free;
  end;
end;

class function TExportDataFormat.SplitFields(const ALine: string): TArray<string>;
var
  LStart: Integer;
  LIndex: Integer;
  LCount: Integer;
begin
  SetLength(Result, 1);
  LCount := 0;
  LStart := 1;
  for LIndex := 1 to Length(ALine) + 1 do
    if (LIndex > Length(ALine)) or (ALine[LIndex] = SEPARATOR) then
    begin
      if LCount = Length(Result) then
        SetLength(Result, LCount * 2);
      Result[LCount] := Copy(ALine, LStart, LIndex - LStart);
      Inc(LCount);
      LStart := LIndex + 1;
    end;
  SetLength(Result, LCount);
end;

class function TExportDataFormat.BooleanText(AValue: Boolean): string;
begin
  if AValue then
    Result := '1'
  else
    Result := '0';
end;

end.
