{******************************************************************************}
{                                                                              }
{  DelphiDoom: texture definitions library - writes PNAMES0 and TEXTURE0       }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of the lumps that R_InitPK3Textures of r_pk3textures.pas wrote         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TextureDefs.Pk3Writer;

{$I DelphiDoom.TextureDefs.inc}

interface

uses
  System.SysUtils, DelphiDoom.TextureDefs.Intf, DelphiDoom.TextureDefs.Types;

type
  /// <summary>
  ///   The lumps of the textures of a PK3, the ones that TTextureDefsPk3Reader reads. Both
  ///   start with the count (32 bit). PNAMES0 is then 8 bytes of name for each texture.
  ///   TEXTURE0 is a header and exactly one patch for each texture, in the layout of the game,
  ///   with no directory of offsets: the patch has the origin 0, 0 and the number of the
  ///   texture, everything that is not named here is 0
  /// </summary>
  TTextureDefsPk3Writer = class(TInterfacedObject, ITextureDefsPk3Writer)
  strict private
    FFormat: TTextureDefsFormat;
    function EntrySize: Integer;
    function NewLump(ACount, AEntrySize: Integer): TBytes;
    procedure WriteStandardEntry(const AEntry: TTextureDefsPk3Entry; AIndex: Integer;
      var ABytes: TBytes; AOffset: Integer);
    procedure WriteStrifeEntry(const AEntry: TTextureDefsPk3Entry; AIndex: Integer;
      var ABytes: TBytes; AOffset: Integer);
  public
    /// <summary>A writer of the layout of this game</summary>
    constructor Create(AFormat: TTextureDefsFormat);
    /// <summary>The bytes of PNAMES0</summary>
    function WritePatchNames(const AEntries: TArray<TTextureDefsPk3Entry>): TBytes;
    /// <summary>The bytes of TEXTURE0</summary>
    function WriteTextures(const AEntries: TArray<TTextureDefsPk3Entry>): TBytes;
  end;

implementation

{ TTextureDefsPk3Writer }

constructor TTextureDefsPk3Writer.Create(AFormat: TTextureDefsFormat);
begin
  inherited Create;
  FFormat := AFormat;
end;

function TTextureDefsPk3Writer.EntrySize: Integer;
begin
  if FFormat = TTextureDefsFormat.Strife then
    Result := TEXTUREDEFS_HEADER_SIZE_STRIFE + TEXTUREDEFS_PATCH_SIZE_STRIFE
  else
    Result := TEXTUREDEFS_HEADER_SIZE_STANDARD + TEXTUREDEFS_PATCH_SIZE_STANDARD;
end;

// the count and then ACount entries, all bytes 0
function TTextureDefsPk3Writer.NewLump(ACount, AEntrySize: Integer): TBytes;
begin
  SetLength(Result, SizeOf(ACount) + ACount * AEntrySize);
  Move(ACount, Result[0], SizeOf(ACount));
end;

procedure TTextureDefsPk3Writer.WriteStandardEntry(const AEntry: TTextureDefsPk3Entry; AIndex: Integer;
  var ABytes: TBytes; AOffset: Integer);
var
  LHeader: TTextureDefsMapTextureStandard;
  LPatch: TTextureDefsMapPatchStandard;
begin
  LHeader := Default(TTextureDefsMapTextureStandard);
  Move(AEntry.Name, LHeader.Name, SizeOf(LHeader.Name));
  LHeader.Width := AEntry.Width;
  LHeader.Height := AEntry.Height;
  LHeader.PatchCount := 1;
  LPatch := Default(TTextureDefsMapPatchStandard);
  // the index has 16 bit on disk: a cast, so that it is cut as it always was
  LPatch.PatchIndex := SmallInt(AIndex);
  Move(LHeader, ABytes[AOffset], SizeOf(LHeader));
  Move(LPatch, ABytes[AOffset + SizeOf(LHeader)], SizeOf(LPatch));
end;

procedure TTextureDefsPk3Writer.WriteStrifeEntry(const AEntry: TTextureDefsPk3Entry; AIndex: Integer;
  var ABytes: TBytes; AOffset: Integer);
var
  LHeader: TTextureDefsMapTextureStrife;
  LPatch: TTextureDefsMapPatchStrife;
begin
  LHeader := Default(TTextureDefsMapTextureStrife);
  Move(AEntry.Name, LHeader.Name, SizeOf(LHeader.Name));
  LHeader.Width := AEntry.Width;
  LHeader.Height := AEntry.Height;
  LHeader.PatchCount := 1;
  LPatch := Default(TTextureDefsMapPatchStrife);
  LPatch.PatchIndex := SmallInt(AIndex);
  Move(LHeader, ABytes[AOffset], SizeOf(LHeader));
  Move(LPatch, ABytes[AOffset + SizeOf(LHeader)], SizeOf(LPatch));
end;

function TTextureDefsPk3Writer.WritePatchNames(const AEntries: TArray<TTextureDefsPk3Entry>): TBytes;
var
  LIndex: Integer;
begin
  Result := NewLump(Length(AEntries), TEXTUREDEFS_NAME_LENGTH);
  for LIndex := 0 to High(AEntries) do
    Move(AEntries[LIndex].Name, Result[SizeOf(Integer) + LIndex * TEXTUREDEFS_NAME_LENGTH],
      TEXTUREDEFS_NAME_LENGTH);
end;

function TTextureDefsPk3Writer.WriteTextures(const AEntries: TArray<TTextureDefsPk3Entry>): TBytes;
var
  LIndex: Integer;
  LOffset: Integer;
begin
  Result := NewLump(Length(AEntries), EntrySize);
  for LIndex := 0 to High(AEntries) do
  begin
    LOffset := SizeOf(Integer) + LIndex * EntrySize;
    if FFormat = TTextureDefsFormat.Strife then
      WriteStrifeEntry(AEntries[LIndex], LIndex, Result, LOffset)
    else
      WriteStandardEntry(AEntries[LIndex], LIndex, Result, LOffset);
  end;
end;

end.
