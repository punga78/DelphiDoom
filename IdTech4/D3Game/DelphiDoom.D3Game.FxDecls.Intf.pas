{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the effect declarations                   }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.FxDecls.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Fx.Intf;

type
  /// <summary><c>declManager->FindType( DECL_FX, name )</c></summary>
  ID3FxDecls = interface
    ['{8C3F2D61-95B4-4E7A-A0D2-31C6B8F4E579}']
    /// <summary>The effect of that name; nil if the manager has only a placeholder for effects</summary>
    function FindFx(const AName: AnsiString): IDeclFx;
  end;

implementation

end.
