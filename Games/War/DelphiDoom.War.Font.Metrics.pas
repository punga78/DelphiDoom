{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the font metrics                                  }
{                                                                              }
{  Port of war1 (acoto87/war1), getFontData and getCharIndex of war_font.c,    }
{  (c) 2019 Alejandro Coto Gutierrez, zlib License (see Games\War\LICENSE-     }
{  war1.txt). This is an altered version, not the original.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Font.Metrics;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Font.Types, DelphiDoom.War.Font.Intf;

type
  /// <summary>The glyph tables are given to the constructor, so a test can give its own</summary>
  TWarFontMetrics = class(TInterfacedObject, IWarFontMetrics)
  strict private
    FFonts: TArray<TWarFontData>;
  public
    /// <summary>Creates the font metrics from the font data.</summary>
    constructor Create(const AFonts: TArray<TWarFontData>);
    /// <summary>Returns the number of fonts.</summary>
    function GetFontCount: Integer;
    /// <summary>Returns the data of the font and whether it exists.</summary>
    function TryGetFont(AFont: Integer; out AData: TWarFontData): Boolean;
    /// <summary>Returns the glyph index of the character.</summary>
    function GlyphIndex(AChar: AnsiChar): Integer;
    /// <summary>Returns the glyph of the character in the font and whether it exists.</summary>
    function TryGetGlyph(AFont: Integer; AChar: AnsiChar; out AGlyph: TWarGlyph): Boolean;
  end;

implementation

{ TWarFontMetrics }

constructor TWarFontMetrics.Create(const AFonts: TArray<TWarFontData>);
begin
  inherited Create;
  FFonts := Copy(AFonts);
end;

function TWarFontMetrics.GetFontCount: Integer;
begin
  Result := Length(FFonts);
end;

function TWarFontMetrics.TryGetFont(AFont: Integer; out AData: TWarFontData): Boolean;
begin
  Result := (AFont >= 0) and (AFont < Length(FFonts));
  if Result then
    AData := FFonts[AFont]
  else
    AData := Default(TWarFontData);
end;

function TWarFontMetrics.GlyphIndex(AChar: AnsiChar): Integer;
var
  LSigned: Integer;
begin
  // char of the original has a sign: from 128 up it is negative, and a character <= 0 is the glyph 0
  LSigned := ShortInt(Byte(AChar));
  if LSigned > 0 then
    Result := LSigned - 32
  else
    Result := 0;
end;

function TWarFontMetrics.TryGetGlyph(AFont: Integer; AChar: AnsiChar; out AGlyph: TWarGlyph): Boolean;
var
  LIndex: Integer;
begin
  AGlyph := Default(TWarGlyph);
  LIndex := GlyphIndex(AChar);
  Result := (AFont >= 0) and (AFont < Length(FFonts)) and (LIndex >= 0) and (LIndex < WAR_FONT_GLYPH_COUNT);
  if Result then
    AGlyph := FFonts[AFont].Glyphs[LIndex];
end;

end.
