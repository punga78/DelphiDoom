{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a fake of the cvars that the }
{  world writes                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeWorldCVars;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Intf;

type
  /// <summary>Keeps the values written; -1 while a cvar was not written</summary>
  TD3FakeWorldCVars = class(TInterfacedObject, ID3WorldCVars)
  strict private
    FGravity: Single;
    FStamina: Single;
  public
    /// <summary>Nothing written yet</summary>
    constructor Create;
    /// <summary>Records g_gravity</summary>
    procedure SetGravity(const AValue: Single);
    /// <summary>Records pm_stamina</summary>
    procedure SetStamina(const AValue: Single);
    /// <summary>The last gravity written</summary>
    property Gravity: Single read FGravity;
    /// <summary>The last stamina written</summary>
    property Stamina: Single read FStamina;
  end;

implementation

constructor TD3FakeWorldCVars.Create;
begin
  inherited Create;
  FGravity := -1;
  FStamina := -1;
end;

procedure TD3FakeWorldCVars.SetGravity(const AValue: Single);
begin
  FGravity := AValue;
end;

procedure TD3FakeWorldCVars.SetStamina(const AValue: Single);
begin
  FStamina := AValue;
end;

end.
