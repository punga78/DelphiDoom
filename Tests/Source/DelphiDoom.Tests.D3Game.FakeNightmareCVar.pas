{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - fake of the nightmare cvar   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeNightmareCVar;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.NightmareCVar.Intf;

type
  /// <summary>Remembers what was written in g_nightmare</summary>
  TD3FakeNightmareCVar = class(TInterfacedObject, ID3NightmareCVar)
  strict private
    FValue: Boolean;
  public
    /// <summary>ID3NightmareCVar</summary>
    procedure SetNightmare(const AValue: Boolean);
    /// <summary>The value written, False if none</summary>
    property Value: Boolean read FValue;
  end;

implementation

procedure TD3FakeNightmareCVar.SetNightmare(const AValue: Boolean);
begin
  FValue := AValue;
end;

end.
