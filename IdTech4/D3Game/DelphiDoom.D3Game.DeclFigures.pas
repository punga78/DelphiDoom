{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the articulated figures of the            }
{  declaration manager                                                         }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DeclFigures;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Intf, DelphiDoom.Decl.ArticulatedFigure.Intf, DelphiDoom.D3Game.Figures.Intf;

type
  /// <summary><c>ID3ArticulatedFigures</c> over the declaration manager</summary>
  TD3DeclArticulatedFigures = class(TInterfacedObject, ID3ArticulatedFigures)
  strict private
    FFinder: IDeclFinder;
  public
    /// <summary>Over the finder of the declarations</summary>
    constructor Create(const AFinder: IDeclFinder);
    /// <summary>The figure of that name, nil if the manager has none</summary>
    function FindFigure(const AName: AnsiString): IDeclArticulatedFigure;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types;

constructor TD3DeclArticulatedFigures.Create(const AFinder: IDeclFinder);
begin
  inherited Create;
  FFinder := AFinder;
end;

function TD3DeclArticulatedFigures.FindFigure(const AName: AnsiString): IDeclArticulatedFigure;
begin
  if not Supports(FFinder.FindType(DECL_AF, AName), IDeclArticulatedFigure, Result) then
    Result := nil;
end;

end.
