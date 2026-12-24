{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL - RE_RegisterFont             }
{                                                                              }
{  The fontInfo_t that RE_RegisterFont of renderer\tr_font.c writes into the   }
{  memory of the module (the .dat branch: no FreeType), over TGuiFontRegistry  }
{  of IdTech4\Gui. Based on the Quake III Arena GPL Source Code (id Software). }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Font.Registrar;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Logging.Intf, DelphiDoom.Qvm.Intf, DelphiDoom.Gui.Font, DelphiDoom.Gui.FontRegistry,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Font.Assets;

type
  /// <summary>
  ///   RE_RegisterFont for a module: at most six fonts, "fonts/fontImage_N.dat" with N the point size, the shaders of
  ///   the glyphs registered with RE_RegisterShaderNoMip of the renderer the module calls; the 20548 bytes of the
  ///   fontInfo_t go to the memory of the module. A font that cannot be read leaves that memory as it was
  /// </summary>
  TQ3FontRegistrar = class
  strict private
    FFonts: TGuiFontRegistry;
    FCount: Integer;
  public
    /// <summary>
    ///   The fonts are read from AFiles; ARegisterShaderNoMip gives the handles of the glyphs; ALog (may be nil) gets
    ///   the lines of ri.Printf. Raises EArgumentNilException when AFiles or ARegisterShaderNoMip is nil
    /// </summary>
    constructor Create(const AFiles: IQ3RenderFiles; const ARegisterShaderNoMip: TQ3FontShaderRegistration;
      const ALog: ILog);
    destructor Destroy; override;
    /// <summary>
    ///   RE_RegisterFont(AName, APointSize, font): True when the font was written at AFontAddress (read now or a copy
    ///   of one read before). The name is not used, as without FreeType
    /// </summary>
    function Register(const AMemory: IQvmMemory; const AName: AnsiString; APointSize, AFontAddress: Integer): Boolean;
    /// <summary>The bytes of fontInfo_t of a font: the glyphs, glyphScale and the name of MAX_QPATH bytes</summary>
    class function FontBytes(const AFont: TGuiFont): TBytes; static;
    /// <summary>R_DoneFreeType: the fonts are forgotten (registeredFontCount = 0)</summary>
    procedure Clear;
    /// <summary>The fonts read (at most six)</summary>
    function FontCount: Integer;
    /// <summary>The calls that wrote a font</summary>
    property Count: Integer read FCount;
  end;

implementation

uses
  DelphiDoom.Gui.Font.Types;

constructor TQ3FontRegistrar.Create(const AFiles: IQ3RenderFiles;
  const ARegisterShaderNoMip: TQ3FontShaderRegistration; const ALog: ILog);
var
  LAssets: TQ3FontAssets;
begin
  inherited Create;
  LAssets := TQ3FontAssets.Create(AFiles, ARegisterShaderNoMip, ALog);
  FFonts := TGuiFontRegistry.Create(LAssets, LAssets, LAssets);
end;

destructor TQ3FontRegistrar.Destroy;
begin
  FFonts.Free;
  inherited Destroy;
end;

class function TQ3FontRegistrar.FontBytes(const AFont: TGuiFont): TBytes;
var
  LIndex, LOffset, LLength: Integer;
  LGlyph: TGuiGlyph;
  LScale: Single;
  LName: AnsiString;
begin
  SetLength(Result, GUI_FONT_FILE_SIZE);
  FillChar(Result[0], Length(Result), 0);
  LOffset := 0;
  // glyphInfo_t is 80 bytes with no pointer, as TGuiGlyph
  for LIndex := 0 to GUI_GLYPHS_PER_FONT - 1 do
  begin
    LGlyph := AFont.Glyphs[LIndex];
    Move(LGlyph, Result[LOffset], SizeOf(TGuiGlyph));
    Inc(LOffset, SizeOf(TGuiGlyph));
  end;
  LScale := AFont.GlyphScale;
  Move(LScale, Result[LOffset], SizeOf(Single));
  Inc(LOffset, SizeOf(Single));
  // Q_strncpyz(font->name, name, sizeof(font->name)): the rest of the buffer stays zero
  LName := AFont.Name;
  LLength := Length(LName);
  if LLength > GUI_FONT_NAME_SIZE - 1 then
    LLength := GUI_FONT_NAME_SIZE - 1;
  if LLength > 0 then
    Move(LName[1], Result[LOffset], LLength);
end;

function TQ3FontRegistrar.Register(const AMemory: IQvmMemory; const AName: AnsiString;
  APointSize, AFontAddress: Integer): Boolean;
var
  LFont: TGuiFont;
begin
  LFont := TGuiFont.Create;
  try
    Result := FFonts.Register(AName, APointSize, LFont);
    if not Result then
      Exit;
    AMemory.WriteBytes(AFontAddress, FontBytes(LFont));
    Inc(FCount);
  finally
    LFont.Free;
  end;
end;

procedure TQ3FontRegistrar.Clear;
begin
  FFonts.Clear;
end;

function TQ3FontRegistrar.FontCount: Integer;
begin
  Result := FFonts.Count;
end;

end.
