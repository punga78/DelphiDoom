{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the entities that the bots }
{  see before AAS_Setup (there is no table yet: no entity, no mover)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.BotEntitySource;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.MathCore.Types, DelphiDoom.Aas.Entity.Types,
  DelphiDoom.Aas.Entity.Table, DelphiDoom.BotAi.World.Intf, DelphiDoom.Q3Host.Bot.EntitySource;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3BotEntitySource = class
  strict private
    FSource: IBotEntitySource;
    FAsked: Integer;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure SenzaTabellaNonDovrebbeEsserciNessunaEntita;
    [Test]
    procedure SenzaTabellaLeInformazioniDovrebberoEssereVuote;
    [Test]
    procedure SenzaTabellaNonDovrebbeEsserciNessunMover;
    [Test]
    procedure DovrebbeChiedereLaTabellaAdOgniChiamata;
  end;

implementation

procedure TTestQ3BotEntitySource.Setup;
begin
  FAsked := 0;
  FSource := TQ3BotEntitySource.Create(
    function: TAasEntityTable
    begin
      Inc(FAsked);
      Result := nil;
    end);
end;

procedure TTestQ3BotEntitySource.SenzaTabellaNonDovrebbeEsserciNessunaEntita;
begin
  Assert.AreEqual(0, FSource.EntityType(5));
  Assert.AreEqual(0, FSource.EntityModelIndex(5));
  Assert.AreEqual(0, FSource.EntityModelNum(5));
  Assert.AreEqual(0, FSource.NextEntity(0));
end;

procedure TTestQ3BotEntitySource.SenzaTabellaLeInformazioniDovrebberoEssereVuote;
var
  LInfo: TAasEntityInfo;
begin
  LInfo := FSource.EntityInfo(5);
  Assert.AreEqual(0, LInfo.EntityType);
  Assert.AreEqual<Single>(0, LInfo.Origin[0]);
end;

procedure TTestQ3BotEntitySource.SenzaTabellaNonDovrebbeEsserciNessunMover;
var
  LOrigin: TVec3;
begin
  LOrigin[0] := 5;
  LOrigin[1] := 6;
  LOrigin[2] := 7;
  Assert.IsFalse(FSource.OriginOfMoverWithModelNum(3, LOrigin));
  Assert.AreEqual<Single>(0, LOrigin[0]);
  Assert.AreEqual<Single>(0, LOrigin[2]);
end;

procedure TTestQ3BotEntitySource.DovrebbeChiedereLaTabellaAdOgniChiamata;
begin
  // AAS_Setup makes a new table: the source never keeps the old one
  FSource.EntityType(1);
  FSource.EntityModelIndex(1);
  FSource.NextEntity(0);
  Assert.AreEqual(3, FAsked);
end;

end.
