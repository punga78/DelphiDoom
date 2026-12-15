{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the articulated figure declarations       }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Figures.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.ArticulatedFigure.Intf;

type
  /// <summary><c>declManager->FindType( DECL_AF, name )</c></summary>
  ID3ArticulatedFigures = interface
    ['{5A1E7C32-9D40-4B86-A3F5-2C8B6D190E47}']
    /// <summary>The figure of that name; nil if there is none (the original gives a defaulted declaration)</summary>
    function FindFigure(const AName: AnsiString): IDeclArticulatedFigure;
  end;

implementation

end.
