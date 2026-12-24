{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of DelphiDoom.Engine.World.InterRules for the rule tests}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real DelphiDoom.Engine.World.InterRules in DelphiDoom.Tests.Rules only: the strategy that p_inter asks for the health limit (the real unit has the pickups and the damage of the game).
{$I Doom32.inc}
unit DelphiDoom.Engine.World.InterRules;

interface

uses
  doomdef,
  d_player,
  p_mobj_h;

type
  TInterGameRules = class sealed
  public
    const
      OwnsGiveBody = False;
      // the game of the project decides: Strife has the negative armor, Doom the old scatter version
{$IFDEF STRIFE}
      AllowsNegativeArmor = True;
{$ELSE}
      AllowsNegativeArmor = False;
{$ENDIF}
{$IFDEF DOOM}
      DroppedScatterVersion = VERSION117;
{$ELSE}
      DroppedScatterVersion = VERSION207;
{$ENDIF}
    class var ShimMaxHealth: integer;
    class var ShimNeedsCompatibility: boolean;
    /// <summary>Returns ShimNeedsCompatibility.</summary>
    class function NeedsCompatibility: boolean; static;
    /// <summary>Returns ShimMaxHealth, whatever the player.</summary>
    class function MaxPlayerHealth(APlayer: Pplayer_t): integer; static;
    /// <summary>Gives no health: always False.</summary>
    class function GiveBody(APlayer: Pplayer_t; AAmount: integer): boolean; static;
    /// <summary>Does nothing: the rule tests do not exercise pickups.</summary>
    class procedure TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t); static;
    /// <summary>Does nothing: the rule tests do not exercise damage.</summary>
    class procedure DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer); static;
  end;

implementation

class function TInterGameRules.NeedsCompatibility: boolean;
begin
  result := ShimNeedsCompatibility;
end;

class function TInterGameRules.MaxPlayerHealth(APlayer: Pplayer_t): integer;
begin
  result := ShimMaxHealth;
end;

class function TInterGameRules.GiveBody(APlayer: Pplayer_t; AAmount: integer): boolean;
begin
  result := false;
end;

class procedure TInterGameRules.TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t);
begin
end;

class procedure TInterGameRules.DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer);
begin
end;

end.