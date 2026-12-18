{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiDoomFontEx, a font of Doom 3 in three sizes   }
{                                                                              }
{  fontInfoEx_t of renderer\RenderSystem.h (id Software, GPL v3): the small    }
{  (12 points), medium (24) and large (48) fonts, the biggest glyph of each    }
{  and the one of the size in use.                                             }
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
unit DelphiDoom.Gui.Font.DoomEx;

interface

uses
  DelphiDoom.Gui.Font.Doom;

type
  /// <summary>
  ///   fontInfoEx_t. <c>MaxHeight</c> and <c>MaxWidth</c> are the values of the size that the device context
  ///   chose last (<c>SetFontByScale</c> writes them, as the original does).
  /// </summary>
  TGuiDoomFontEx = class
  strict private
    FSmall: TGuiDoomFont;
    FMedium: TGuiDoomFont;
    FLarge: TGuiDoomFont;
  public
    MaxHeight: Integer;
    MaxWidth: Integer;
    MaxHeightSmall: Integer;
    MaxWidthSmall: Integer;
    MaxHeightMedium: Integer;
    MaxWidthMedium: Integer;
    MaxHeightLarge: Integer;
    MaxWidthLarge: Integer;
    Name: AnsiString;
    /// <summary>A font of zeros (what a font that fails to load leaves in the list)</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   The glyph table used for small text, below <c>gui_smallFontLimit</c> (0.30 by default); owned by
    ///   this object.
    /// </summary>
    property FontSmall: TGuiDoomFont read FSmall;
    /// <summary>
    ///   The glyph table used for medium text, up to <c>gui_mediumFontLimit</c> (0.60 by default); owned by
    ///   this object.
    /// </summary>
    property FontMedium: TGuiDoomFont read FMedium;
    /// <summary>The glyph table used for text larger than the medium limit; owned by this object.</summary>
    property FontLarge: TGuiDoomFont read FLarge;
  end;

implementation

constructor TGuiDoomFontEx.Create;
begin
  inherited Create;
  FSmall := TGuiDoomFont.Create;
  FMedium := TGuiDoomFont.Create;
  FLarge := TGuiDoomFont.Create;
end;

destructor TGuiDoomFontEx.Destroy;
begin
  FLarge.Free;
  FMedium.Free;
  FSmall.Free;
  inherited Destroy;
end;

end.
