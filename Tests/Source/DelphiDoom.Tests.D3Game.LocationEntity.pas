{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idLocationEntity             }
{                                                                              }
{  Synthetic maps: no C++ parity.                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.LocationEntity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.LocationEntity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameLocationEntity = class
  strict private
    FRig: TD3MapRig;
    function Load(const AKeys: AnsiString): TD3LocationEntity;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>With no <c>location</c> key the name of the entity is the name of the place</summary>
    [Test]
    procedure DovrebbeUsareIlNomeSeMancaLaChiaveLocation;
    /// <summary>The key of the map wins</summary>
    [Test]
    procedure DovrebbeTenereLaChiaveLocationDellaMappa;
  end;

implementation

uses
  System.SysUtils;

const
  SMapName = 'l';
  SNoScript = 'void main() {}'#10;

procedure TTestD3GameLocationEntity.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameLocationEntity.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameLocationEntity.Load(const AKeys: AnsiString): TD3LocationEntity;
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "info_location"'#10'"name" "hall"'#10'"origin" "0 0 0"'#10 + AKeys + '}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  Assert.IsTrue(FRig.Game.FindEntity('hall') is TD3LocationEntity, 'hall');
  Result := TD3LocationEntity(FRig.Game.FindEntity('hall'));
end;

procedure TTestD3GameLocationEntity.DovrebbeUsareIlNomeSeMancaLaChiaveLocation;
begin
  Assert.AreEqual('hall', string(Load('').GetLocation));
end;

procedure TTestD3GameLocationEntity.DovrebbeTenereLaChiaveLocationDellaMappa;
begin
  Assert.AreEqual('#str_00001', string(Load('"location" "#str_00001"'#10).GetLocation));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameLocationEntity);

end.
