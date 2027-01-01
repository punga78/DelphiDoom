{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the traces of the scripts    }
{                                                                              }
{  sys.trace on the floor and the door of the map rig. No C++ parity.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SysTraceEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>The events of TD3SysTraceEvents from a level script</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSysTraceEvents = class
  strict private
    FRig: TD3MapRig;
    procedure RunScript(const ABody: AnsiString);
  public
    /// <summary>Makes the rig and gives the threads the traces</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A trace down to the floor: half way, the point, the normal up, the world, no joint nor body</summary>
    [Test]
    procedure DovrebbeTrovareIlPavimento;
    /// <summary>A box stops before a point by its half height</summary>
    [Test]
    procedure DovrebbeFermarePrimaUnaScatola;
    /// <summary>The entity that is hit, unless it is the one to pass through</summary>
    [Test]
    procedure DovrebbeDireLEntitaColpita;
    /// <summary>Nothing hit: fraction 1, no entity, null normal</summary>
    [Test]
    procedure DovrebbeNonTrovareNullaNelVuoto;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.SysTraceEvents;

const
  SMapName = 'trace';
  SDeclarations = 'scriptEvent float trace( vector start, vector end, vector mins, vector maxs, float mask, ' +
    'entity passEntity );'#10 +
    'scriptEvent float tracePoint( vector start, vector end, float mask, entity passEntity );'#10 +
    'scriptEvent float getTraceFraction();'#10 +
    'scriptEvent vector getTraceEndPos();'#10 +
    'scriptEvent vector getTraceNormal();'#10 +
    'scriptEvent entity getTraceEntity();'#10 +
    'scriptEvent string getTraceJoint();'#10 +
    'scriptEvent string getTraceBody();'#10 +
    'scriptEvent string getName();'#10;

procedure TTestD3GameSysTraceEvents.Setup;
begin
  FRig := TD3MapRig.Create;
  TD3SysTraceEvents.Declare(FRig.Scripts.Machine, FRig.Game);
end;

procedure TTestD3GameSysTraceEvents.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameSysTraceEvents.RunScript(const ABody: AnsiString);
begin
  FRig.AddMap(SMapName, SDeclarations + 'void main() {'#10'entity hit;'#10 + ABody + '}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
  Assert.AreEqual('', string(FRig.Scripts.Warnings), 'no warning');
end;

procedure TTestD3GameSysTraceEvents.DovrebbeTrovareIlPavimento;
begin
  // the floor is at 0; the trace stops CM_CLIP_EPSILON (0.25) above it
  RunScript('sys.println( "f " + sys.tracePoint( ''200 200 100'', ''200 200 -100'', 1, $door1 ) );'#10 +
    'sys.println( "n " + sys.getTraceNormal() );'#10 +
    'sys.println( "e " + sys.getTraceEndPos() );'#10 +
    'hit = sys.getTraceEntity();'#10 +
    'sys.println( "hit " + hit.getName() );'#10 +
    'sys.println( "[" + sys.getTraceJoint() + sys.getTraceBody() + "]" );'#10);
  Assert.Contains(FRig.Scripts.Printed, 'f 0.49');
  Assert.Contains(FRig.Scripts.Printed, 'n 0 0 1');
  Assert.Contains(FRig.Scripts.Printed, 'worldspawn_4094');
  Assert.Contains(FRig.Scripts.Printed, '[]');
end;

procedure TTestD3GameSysTraceEvents.DovrebbeFermarePrimaUnaScatola;
begin
  RunScript('sys.trace( ''200 200 100'', ''200 200 -100'', ''-8 -8 -20'', ''8 8 20'', 1, $door1 );'#10 +
    'if ( sys.getTraceFraction() < 0.41 && sys.getTraceFraction() > 0.38 ) { sys.println( "box" ); }'#10);
  Assert.Contains(FRig.Scripts.Printed, 'box');
end;

procedure TTestD3GameSysTraceEvents.DovrebbeDireLEntitaColpita;
begin
  RunScript('sys.tracePoint( ''200 200 100'', ''200 200 -100'', 1, $door1 );'#10 +
    'entity ground = sys.getTraceEntity();'#10 +
    'sys.trace( ''-200 0 40'', ''200 0 40'', ''0 0 0'', ''0 0 0'', -1, ground );'#10 +
    'hit = sys.getTraceEntity();'#10 +
    'sys.println( "hit " + hit.getName() );'#10 +
    'if ( sys.trace( ''-200 0 40'', ''200 0 40'', ''0 0 0'', ''0 0 0'', -1, hit ) == 1 ) ' +
    '{ sys.println( "passed" ); }'#10);
  Assert.Contains(FRig.Scripts.Printed, 'hit door1');
  Assert.Contains(FRig.Scripts.Printed, 'passed');
end;

procedure TTestD3GameSysTraceEvents.DovrebbeNonTrovareNullaNelVuoto;
begin
  RunScript('if ( sys.tracePoint( ''200 200 100'', ''200 200 90'', 1, $door1 ) == 1 ) ' +
    '{ sys.println( "free" ); }'#10 +
    'if ( !sys.getTraceEntity() ) { sys.println( "nobody" ); }'#10 +
    'if ( sys.getTraceNormal() == ''0 0 0'' ) { sys.println( "no normal" ); }'#10);
  Assert.Contains(FRig.Scripts.Printed, 'free');
  Assert.Contains(FRig.Scripts.Printed, 'nobody');
  Assert.Contains(FRig.Scripts.Printed, 'no normal');
end;

end.
