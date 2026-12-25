{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of w_wad for the per-game OpenGL scene tests          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\w_wad.pas in DelphiDoom.Tests.OpenGl.<Game> only: one lump (GLGAMMA) whose presence and text the test sets.
unit w_wad;

interface

var
  /// <summary>The number W_CheckNumForName gives for GLGAMMA (-1: the lump is missing)</summary>
  ShimGlGammaLump: integer = -1;
  /// <summary>The text of that lump</summary>
  ShimGlGammaText: string = '';

type
  /// <summary>The routines of w_wad that the scene tests use, as static methods like the real unit (issue #185)</summary>
  TWadRoutines = class sealed
  public
    /// <summary>Logs the request and returns ShimGlGammaLump for GLGAMMA, -1 for any other name.</summary>
    class function W_CheckNumForName(const AName: string; const AFlags: LongWord = $0): integer; static;
    /// <summary>Logs the request and returns ShimGlGammaText, whatever the lump number.</summary>
    class function W_TextLumpNum(const ALump: integer): string; static;
    /// <summary>Logs the request and returns a fake lump number, 100 plus the length of the name.</summary>
    class function W_GetNumForName(const AName: string): integer; static;
  end;

implementation

uses
  System.SysUtils,
  d_delphi;

class function TWadRoutines.W_CheckNumForName(const AName: string; const AFlags: LongWord): integer;
begin
  ShimEvent('W_CheckNumForName ' + AName);
  if AName = 'GLGAMMA' then
    Result := ShimGlGammaLump
  else
    Result := -1;
end;

class function TWadRoutines.W_GetNumForName(const AName: string): integer;
begin
  ShimEvent('W_GetNumForName ' + AName);
  Result := 100 + Length(AName);
end;

class function TWadRoutines.W_TextLumpNum(const ALump: integer): string;
begin
  ShimEvent('W_TextLumpNum ' + IntToStr(ALump));
  Result := ShimGlGammaText;
end;

end.