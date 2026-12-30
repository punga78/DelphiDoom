{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_tex for the menus of the renderers              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_tex.pas in DelphiDoom.Tests.RendererMenu only: the filter the test reads and how
// many times the memory of the textures was cleared.
unit gl_tex;

{$I Doom32.inc}

interface

uses
  gl_defs;

type
  /// <summary>The routines of the real class that the menus call</summary>
  TGlTextureRoutines = class sealed
  public
    class var
      /// <summary>The filter that gld_SetCurrTexFiltering gave</summary>
      ShimFilter: gl_filter_t;
      /// <summary>Calls of gld_ClearTextureMemory</summary>
      ShimClearCount: Integer;
    /// <summary>ShimFilter</summary>
    class function gld_GetCurrTexFiltering: gl_filter_t; static;
    /// <summary>Changes ShimFilter</summary>
    class procedure gld_SetCurrTexFiltering(const AFlt: gl_filter_t); static;
    /// <summary>Counts the call</summary>
    class procedure gld_ClearTextureMemory; static;
  end;

implementation

{ TGlTextureRoutines }

class function TGlTextureRoutines.gld_GetCurrTexFiltering: gl_filter_t;
begin
  Result := ShimFilter;
end;

class procedure TGlTextureRoutines.gld_SetCurrTexFiltering(const AFlt: gl_filter_t);
begin
  ShimFilter := AFlt;
end;

class procedure TGlTextureRoutines.gld_ClearTextureMemory;
begin
  Inc(ShimClearCount);
end;

end.
