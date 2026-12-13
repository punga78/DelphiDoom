{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the effects of the declaration manager    }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DeclFxDecls;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Intf, DelphiDoom.Decl.Fx.Intf, DelphiDoom.D3Game.FxDecls.Intf;

type
  /// <summary><c>ID3FxDecls</c> over the declaration manager</summary>
  TD3DeclFxDecls = class(TInterfacedObject, ID3FxDecls)
  strict private
    FFinder: IDeclFinder;
  public
    /// <summary>Over the finder of the declarations</summary>
    constructor Create(const AFinder: IDeclFinder);
    /// <summary>The effect of that name, made by default if there is none</summary>
    function FindFx(const AName: AnsiString): IDeclFx;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types;

constructor TD3DeclFxDecls.Create(const AFinder: IDeclFinder);
begin
  inherited Create;
  FFinder := AFinder;
end;

function TD3DeclFxDecls.FindFx(const AName: AnsiString): IDeclFx;
begin
  if not Supports(FFinder.FindType(DECL_FX, AName), IDeclFx, Result) then
    Result := nil;
end;

end.
