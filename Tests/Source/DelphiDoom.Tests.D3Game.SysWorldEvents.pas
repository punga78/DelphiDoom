{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the world events of sys      }
{                                                                              }
{  A script machine on fakes (host, world, log, files in memory). No C++       }
{  parity: the original has the real functions.                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SysWorldEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.DoomScript.Rig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3SysWorldEvents = class
  strict private
    FRig: TDoomScriptTestRig;
    function CountWarnings(const AText: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFarCompilareUnEventoDiSysSenzaGestore;
    [Test]
    procedure DovrebbeDareIlValoreNeutroDiOgniTipo;
    [Test]
    procedure DovrebbeAvvisareUnaVoltaSolaPerEvento;
    [Test]
    procedure DovrebbeLasciareIlGestoreCheCeGia;
    [Test]
    procedure DovrebbeDareUnGestoreATuttiGliEventiDiSys;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.SysWorldEvents;

const
  SDeclarations: AnsiString =
    'scriptEvent void setcvar( string name, string value );'#10 +
    'scriptEvent string getcvar( string name );'#10 +
    'scriptEvent float isMultiplayer();'#10 +
    'scriptEvent float influenceActive();'#10 +
    'scriptEvent vector getTraceEndPos();'#10 +
    'scriptEvent entity getTraceEntity();'#10;
  // the events of CLASS_DECLARATION( idClass, idThread ), by name
  SThreadEvents: array[0..76] of AnsiString = ('<execute>', 'terminate', 'pause', 'wait', 'waitFrame', 'waitFor',
    'waitForThread', 'print', 'println', 'say', 'assert', 'trigger', 'setcvar', 'getcvar', 'random', 'getTime',
    'killthread', 'threadname', 'getEntity', 'spawn', 'copySpawnArgs', 'setSpawnArg', 'SpawnString', 'SpawnFloat',
    'SpawnVector', 'clearPersistantArgs', 'setPersistantArg', 'getPersistantString', 'getPersistantFloat',
    'getPersistantVector', 'angToForward', 'angToRight', 'angToUp', 'sin', 'cos', 'sqrt', 'vecNormalize',
    'vecLength', 'DotProduct', 'CrossProduct', 'VecToAngles', 'onSignal', 'clearSignalThread', 'setCamera',
    'firstPerson', 'trace', 'tracePoint', 'getTraceFraction', 'getTraceEndPos', 'getTraceNormal', 'getTraceEntity',
    'getTraceJoint', 'getTraceBody', 'fadeIn', 'fadeOut', 'fadeTo', 'setShaderParm', 'music', 'warning', 'error',
    'strLength', 'strLeft', 'strRight', 'strSkip', 'strMid', 'strToFloat', 'radiusDamage', 'isClient',
    'isMultiplayer', 'getFrameTime', 'getTicsPerSecond', 'cacheSoundShader', 'debugLine', 'debugArrow',
    'debugCircle', 'debugBounds', 'drawText');

procedure TTestD3SysWorldEvents.Setup;
begin
  FRig := TDoomScriptTestRig.Create;
end;

procedure TTestD3SysWorldEvents.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3SysWorldEvents.CountWarnings(const AText: string): Integer;
begin
  // Split of an empty string gives no part at all
  Result := 0;
  if FRig.Warnings.Contains(AText) then
    Result := Length(FRig.Warnings.Split([AText])) - 1;
end;

procedure TTestD3SysWorldEvents.DovrebbeFarCompilareUnEventoDiSysSenzaGestore;
begin
  FRig.Compile(SDeclarations);
  Assert.Contains(FRig.CompileError('void before() { sys.setcvar( "a", "b" ); }'#10), 'not callable');
  TD3SysWorldEvents.Declare(FRig.Machine);
  Assert.AreEqual('', FRig.CompileError('void after() { sys.setcvar( "a", "b" ); }'#10));
end;

procedure TTestD3SysWorldEvents.DovrebbeDareIlValoreNeutroDiOgniTipo;
begin
  TD3SysWorldEvents.Declare(FRig.Machine);
  FRig.Compile(SDeclarations);
  FRig.Compile(
    'void probe() {'#10 +
    '  sys.setcvar( "a", "b" );'#10 +
    '  sys.print( "s=[" + sys.getcvar( "a" ) + "]" );'#10 +
    '  sys.print( " f=" + sys.isMultiplayer() );'#10 +
    '  sys.print( " d=" + sys.influenceActive() );'#10 +
    '  vector end;'#10 +
    '  end = sys.getTraceEndPos();'#10 +
    '  sys.print( " v=" + end_x + end_y + end_z );'#10 +
    '  if ( !sys.getTraceEntity() ) { sys.print( " none" ); }'#10 +
    '}'#10);
  Assert.IsTrue(FRig.Run('probe'), 'la funzione finisce');
  // the output of the rig holds the compile statistics too
  Assert.Contains(FRig.Printed, 's=[] f=0 d=0 v=000 none');
end;

procedure TTestD3SysWorldEvents.DovrebbeAvvisareUnaVoltaSolaPerEvento;
begin
  TD3SysWorldEvents.Declare(FRig.Machine);
  FRig.Compile(SDeclarations);
  FRig.Compile('void probe() { sys.isMultiplayer(); sys.isMultiplayer(); sys.setcvar( "a", "b" ); }'#10);
  FRig.Run('probe');
  FRig.Run('probe');
  Assert.AreEqual(1, CountWarnings('sys.isMultiplayer is not available'), FRig.Warnings);
  Assert.AreEqual(1, CountWarnings('sys.setcvar is not available'), FRig.Warnings);
end;

procedure TTestD3SysWorldEvents.DovrebbeLasciareIlGestoreCheCeGia;
var
  LCalls: Integer;
begin
  LCalls := 0;
  FRig.Machine.Context.ThreadClass.AddEvent(FRig.Machine.SysEvents.IsMultiplayer,
    procedure(const ATarget: TObject; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      Inc(LCalls);
    end);
  TD3SysWorldEvents.Declare(FRig.Machine);
  FRig.Compile(SDeclarations);
  FRig.Compile('void probe() { sys.isMultiplayer(); }'#10);
  FRig.Run('probe');
  Assert.AreEqual(1, LCalls);
  Assert.AreEqual(0, CountWarnings('isMultiplayer'), FRig.Warnings);
end;

procedure TTestD3SysWorldEvents.DovrebbeDareUnGestoreATuttiGliEventiDiSys;
var
  LName: AnsiString;
  LEvent: TDoomScriptEventDef;
begin
  TD3SysWorldEvents.Declare(FRig.Machine);
  for LName in SThreadEvents do
  begin
    LEvent := FRig.Machine.Events.FindEvent(LName);
    Assert.IsNotNull(LEvent, string(LName));
    Assert.IsTrue(FRig.Machine.Context.ThreadClass.RespondsTo(LEvent), string(LName));
  end;
end;

end.
