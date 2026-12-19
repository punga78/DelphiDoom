{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - the globals of the C++ as one        }
{  object Derived from OpenXcom (the OpenXcom Developers), available under     }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version; see Games\Xcom\Formats\README.md for the license of this unit      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.Context;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  DelphiDoom.XcomMod.Random, DelphiDoom.XcomBattle.Intf;

type
  /// <summary>
  ///   IXcomBattleContext with plain values: the generator, the options the battle reads and the ranges of the
  ///   ruleset (the defaults are the ones of OpenXcom unless the mod changes them)
  /// </summary>
  TXcomBattleContext = class(TInterfacedObject, IXcomBattleContext)
  strict private
    FRandom: IXcomRandom;
    FAlienBleeding: Boolean;
    FAllowPsionicCapture: Boolean;
    FFireDamageMin: Integer;
    FFireDamageMax: Integer;
    FDamageRange: Integer;
    FExplosiveDamageRange: Integer;
    FExplosionHeight: Integer;
  public
    /// <summary>Creates the context with the random generator and the battle rules flags.</summary>
    constructor Create(const ARandom: IXcomRandom; AAlienBleeding: Boolean = False;
      AAllowPsionicCapture: Boolean = False; AFireDamageMin: Integer = 5; AFireDamageMax: Integer = 10;
      ADamageRange: Integer = 100; AExplosiveDamageRange: Integer = 50; AExplosionHeight: Integer = 0);
    /// <summary>Returns the random generator.</summary>
    function Random: IXcomRandom;
    /// <summary>Returns whether aliens bleed.</summary>
    function AlienBleeding: Boolean;
    /// <summary>Returns whether psionic capture is allowed.</summary>
    function AllowPsionicCapture: Boolean;
    /// <summary>Returns the fire damage range for the given index.</summary>
    function FireDamageRange(AIndex: Integer): Integer;
    /// <summary>Returns the damage range.</summary>
    function DamageRange: Integer;
    /// <summary>Returns the explosive damage range.</summary>
    function ExplosiveDamageRange: Integer;
    /// <summary>Returns the explosion height.</summary>
    function ExplosionHeight: Integer;
  end;

implementation

constructor TXcomBattleContext.Create(const ARandom: IXcomRandom; AAlienBleeding, AAllowPsionicCapture: Boolean;
  AFireDamageMin, AFireDamageMax, ADamageRange, AExplosiveDamageRange, AExplosionHeight: Integer);
begin
  inherited Create;
  FRandom := ARandom;
  FAlienBleeding := AAlienBleeding;
  FAllowPsionicCapture := AAllowPsionicCapture;
  FFireDamageMin := AFireDamageMin;
  FFireDamageMax := AFireDamageMax;
  FDamageRange := ADamageRange;
  FExplosiveDamageRange := AExplosiveDamageRange;
  FExplosionHeight := AExplosionHeight;
end;

function TXcomBattleContext.Random: IXcomRandom;
begin
  Result := FRandom;
end;

function TXcomBattleContext.AlienBleeding: Boolean;
begin
  Result := FAlienBleeding;
end;

function TXcomBattleContext.AllowPsionicCapture: Boolean;
begin
  Result := FAllowPsionicCapture;
end;

function TXcomBattleContext.FireDamageRange(AIndex: Integer): Integer;
begin
  if AIndex = 0 then
    Result := FFireDamageMin
  else
    Result := FFireDamageMax;
end;

function TXcomBattleContext.DamageRange: Integer;
begin
  Result := FDamageRange;
end;

function TXcomBattleContext.ExplosiveDamageRange: Integer;
begin
  Result := FExplosiveDamageRange;
end;

function TXcomBattleContext.ExplosionHeight: Integer;
begin
  Result := FExplosionHeight;
end;

end.
