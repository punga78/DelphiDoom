{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - image programs                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.ImageProgram;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The image programs of a material (<c>addnormals( a, b )</c>): the viewer runs none of them</summary>
  TD3ViewImageProgram = class sealed
  public
    /// <summary>The first image a program names; the text itself when it is a plain name</summary>
    class function FirstImage(const AProgram: string): string; static;
  end;

implementation

class function TD3ViewImageProgram.FirstImage(const AProgram: string): string;
var
  LIndex: Integer;
  LStart: Integer;
begin
  LStart := 1;
  for LIndex := 1 to Length(AProgram) do
  begin
    // a parenthesis says that what came before is the name of a function
    if AProgram[LIndex] = '(' then
      LStart := LIndex + 1
    else if CharInSet(AProgram[LIndex], [',', ')']) then
      Exit(Trim(Copy(AProgram, LStart, LIndex - LStart)));
  end;
  Result := Trim(Copy(AProgram, LStart, MaxInt));
end;

end.
