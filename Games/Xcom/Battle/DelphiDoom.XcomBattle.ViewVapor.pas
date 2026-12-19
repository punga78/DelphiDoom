{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battle library - the vapor trail of a shot, sent to the    }
{  view (the part of Projectile::addVaporCloud that touches the map) Derived   }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Battle\CLAUDE.md for the license of this unit                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.ViewVapor;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.View.Intf, DelphiDoom.XcomBattle.Projectile;

type
  /// <summary>Gives the vapor of a projectile to the view (the map that keeps the particles)</summary>
  TXcomViewVapor = class(TInterfacedObject, IXcomProjectileVapor)
  strict private
    FView: IXcomBattleView;
  public
    /// <summary>Creates the vapor adapter on the view.</summary>
    constructor Create(const AView: IXcomBattleView);
    /// <summary>Adds the vapor cloud through the view.</summary>
    procedure AddVaporCloud(const AVoxel: TXcomPosition; ADensity, AColor: Integer);
  end;

implementation

{ TXcomViewVapor }

constructor TXcomViewVapor.Create(const AView: IXcomBattleView);
begin
  inherited Create;
  FView := AView;
end;

procedure TXcomViewVapor.AddVaporCloud(const AVoxel: TXcomPosition; ADensity, AColor: Integer);
begin
  FView.AddVaporCloud(AVoxel, ADensity, AColor);
end;

end.
