{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the clip models named by     }
{  the "clipmodel" and "model" keys (idEntity::InitDefaultPhysics)             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ClipModelKeys;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameClipModelKeys = class
  strict private
    FRig: TD3MapRig;
    class function BoxBrush(const AHalfX, AHalfY, AHalfZ: Integer): AnsiString; static;
    class function BrushEntity(const AClassName, AName: AnsiString; const AOrigin: AnsiString;
      const ABrush: AnsiString): AnsiString; static;
    class function PointEntity(const AName, AKeys: AnsiString): AnsiString; static;
    function Find(const AName: AnsiString): TD3Entity;
    function ClipModelOf(const AName: AnsiString): TD3ClipModel;
    function ModelHandle(const AName: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareAlTriggerIlModelloDeiSuoiBrush;
    [Test]
    procedure DovrebbeDareAllaPortaLeDimensioniDeiSuoiBrush;
    [Test]
    procedure DovrebbeToccareIlTriggerChiStaNeiSuoiBrush;
    [Test]
    procedure NonDovrebbeToccareIlTriggerChiNeStaFuori;
    [Test]
    procedure DovrebbePreferireClipModelAlleDimensioni;
    [Test]
    procedure DovrebbePreferireLeDimensioniAlModello;
    [Test]
    procedure NonDovrebbeDareUnModelloSeIlNomeNonEUnModelloDiCollisione;
    [Test]
    procedure DovrebbeOnorareClipModelMaNonModelConNoClipModel;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Collision.Intf, DelphiDoom.D3Game.Physics.Intf;

const
  SMapName = 'c';
  SPlainClass = 'info_player_start';
  SSizeKey = '"size" "16 16 32"'#10;
  // the box epsilon of the clip plus a margin for the one of the collision model
  BOUNDS_TOLERANCE = 2.5;

class function TTestD3GameClipModelKeys.BoxBrush(const AHalfX, AHalfY, AHalfZ: Integer): AnsiString;

  function Side(const ANormal: AnsiString; const ADistance: Integer): AnsiString;
  begin
    Result := '( ' + ANormal + ' ' + AnsiString(IntToStr(-ADistance))
      + ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  end;

begin
  // the planes of the brush of an entity are relative to its origin
  Result := '{'#10'brushDef3'#10'{'#10 + Side('1 0 0', AHalfX) + Side('-1 0 0', AHalfX) + Side('0 1 0', AHalfY)
    + Side('0 -1 0', AHalfY) + Side('0 0 1', AHalfZ) + Side('0 0 -1', AHalfZ) + '}'#10'}'#10;
end;

class function TTestD3GameClipModelKeys.BrushEntity(const AClassName, AName: AnsiString; const AOrigin: AnsiString;
  const ABrush: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassName + '"'#10'"name" "' + AName + '"'#10'"model" "' + AName + '"'#10
    + '"origin" "' + AOrigin + '"'#10'"wait" "-1"'#10 + ABrush + '}'#10;
end;

class function TTestD3GameClipModelKeys.PointEntity(const AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + SPlainClass + '"'#10'"name" "' + AName + '"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GameClipModelKeys.Setup;
var
  LMap: AnsiString;
begin
  FRig := TD3MapRig.Create;
  LMap := TD3MapRig.MapText(False)
    + BrushEntity('trigger_once', 'trigger1', '200 0 64', BoxBrush(32, 32, 32))
    + BrushEntity('func_door', 'door2', '-200 0 64', BoxBrush(4, 32, 64))
    + PointEntity('visitor', '"origin" "200 0 48"'#10 + SSizeKey)
    + PointEntity('outsider', '"origin" "400 0 48"'#10 + SSizeKey)
    + PointEntity('borrower', '"origin" "0 200 20"'#10'"clipmodel" "door2"'#10 + SSizeKey)
    + PointEntity('sized', '"origin" "0 300 20"'#10'"model" "door2"'#10 + SSizeKey)
    + PointEntity('visual', '"origin" "0 400 20"'#10'"model" "models/nothing.lwo"'#10)
    + PointEntity('hollow', '"origin" "0 -200 20"'#10'"noclipmodel" "1"'#10'"model" "door2"'#10)
    + PointEntity('forced', '"origin" "0 -300 20"'#10'"noclipmodel" "1"'#10'"clipmodel" "door2"'#10);
  FRig.AddMap(SMapName, 'void main() {}'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', LMap);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(1);
end;

procedure TTestD3GameClipModelKeys.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameClipModelKeys.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName));
end;

function TTestD3GameClipModelKeys.ClipModelOf(const AName: AnsiString): TD3ClipModel;
begin
  Result := Find(AName).GetPhysics.GetClipModel;
end;

function TTestD3GameClipModelKeys.ModelHandle(const AName: string): Integer;
begin
  Result := FRig.Collision.FindModel(AName);
  Assert.IsTrue(Result > 0, AName);
end;

procedure TTestD3GameClipModelKeys.DovrebbeDareAlTriggerIlModelloDeiSuoiBrush;
var
  LModel: TD3ClipModel;
begin
  LModel := ClipModelOf('trigger1');
  Assert.IsNotNull(LModel);
  Assert.IsFalse(LModel.IsTraceModel);
  Assert.AreEqual(ModelHandle('trigger1'), LModel.Handle);
end;

procedure TTestD3GameClipModelKeys.DovrebbeDareAllaPortaLeDimensioniDeiSuoiBrush;
var
  LDoor: TD3Entity;
  LModel: TD3ClipModel;
begin
  LDoor := Find('door2');
  LModel := ClipModelOf('door2');
  Assert.IsNotNull(LModel);
  Assert.AreEqual(ModelHandle('door2'), LModel.Handle);
  Assert.AreEqual(Double(-204), Double(LDoor.GetPhysics.GetAbsBoundsMin.X), BOUNDS_TOLERANCE);
  Assert.AreEqual(Double(-196), Double(LDoor.GetPhysics.GetAbsBoundsMax.X), BOUNDS_TOLERANCE);
end;

procedure TTestD3GameClipModelKeys.DovrebbeToccareIlTriggerChiStaNeiSuoiBrush;
begin
  Assert.IsTrue(Find('visitor').TouchTriggers);
end;

procedure TTestD3GameClipModelKeys.NonDovrebbeToccareIlTriggerChiNeStaFuori;
begin
  Assert.IsFalse(Find('outsider').TouchTriggers);
end;

procedure TTestD3GameClipModelKeys.DovrebbePreferireClipModelAlleDimensioni;
begin
  Assert.IsFalse(ClipModelOf('borrower').IsTraceModel);
  Assert.AreEqual(ModelHandle('door2'), ClipModelOf('borrower').Handle);
end;

procedure TTestD3GameClipModelKeys.DovrebbePreferireLeDimensioniAlModello;
begin
  Assert.IsTrue(ClipModelOf('sized').IsTraceModel);
end;

procedure TTestD3GameClipModelKeys.NonDovrebbeDareUnModelloSeIlNomeNonEUnModelloDiCollisione;
begin
  Assert.IsNull(ClipModelOf('visual'));
end;

procedure TTestD3GameClipModelKeys.DovrebbeOnorareClipModelMaNonModelConNoClipModel;
begin
  Assert.IsNull(ClipModelOf('hollow'));
  Assert.IsNotNull(ClipModelOf('forced'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameClipModelKeys);

end.
