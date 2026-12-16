{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a fake of g_dormancy         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeDormancyCVar;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.DormancyCVar.Intf;

type
  /// <summary>g_dormancy that a test can turn on and off</summary>
  TD3FakeDormancyCVar = class(TInterfacedObject, ID3DormancyCVar)
  strict private
    FValue: Boolean;
  public
    /// <summary>The cvar with a value</summary>
    constructor Create(const AValue: Boolean);
    /// <summary>ID3DormancyCVar</summary>
    function GetDormancy: Boolean;
    /// <summary>The value read</summary>
    property Value: Boolean read FValue write FValue;
  end;

implementation

constructor TD3FakeDormancyCVar.Create(const AValue: Boolean);
begin
  inherited Create;
  FValue := AValue;
end;

function TD3FakeDormancyCVar.GetDormancy: Boolean;
begin
  Result := FValue;
end;

end.