{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the sys events on the game   }
{                                                                              }
{  A game on a synthetic map with a level script. No C++ parity.               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SysGameEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3SysGameEvents = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AScript, AEntities: AnsiString);
  public
    /// <summary>Makes the rig and gives the threads the events of the game</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary><c>sys.trigger</c> sends <c>activate</c> to the entity</summary>
    [Test]
    procedure DovrebbeAttivareLEntitaConSysTrigger;
    /// <summary><c>sys.trigger</c> gives the signal of the trigger before <c>activate</c></summary>
    [Test]
    procedure DovrebbeDareIlSegnalePrimaDiAttivare;
    /// <summary>A script that triggers a speaker goes past the line</summary>
    [Test]
    procedure DovrebbeProseguireDopoIlTriggerDiUnoSpeaker;
    /// <summary>As the original: a name with no entity ends the thread</summary>
    [Test]
    procedure DovrebbeTerminareIlThreadSeLEntitaNonEsiste;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.SysGameEvents, DelphiDoom.D3Game.ScriptWorld, DelphiDoom.D3Game.LogPrinter;

const
  SMapName = 's';
  SDeclarations =
    'scriptEvent void trigger( entity ent );'#10;
  SSpeaker = '{'#10'"classname" "speaker"'#10'"name" "speaker1"'#10'"origin" "0 -300 16"'#10'}'#10;
  SStatic = '{'#10'"classname" "func_static"'#10'"name" "static1"'#10'"origin" "0 -200 16"'#10'"hide" "1"'#10'}'#10;

procedure TTestD3SysGameEvents.Setup;
begin
  FRig := TD3MapRig.Create;
  TD3SysGameEvents.Declare(FRig.Scripts.Machine, FRig.Game);
end;

procedure TTestD3SysGameEvents.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3SysGameEvents.Load(const AScript, AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SDeclarations + AScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

procedure TTestD3SysGameEvents.DovrebbeAttivareLEntitaConSysTrigger;
begin
  Load('void main() { sys.trigger( $static1 ); sys.println( "after trigger" ); }'#10, SStatic);
  Assert.IsFalse(FRig.Game.FindEntity('static1').IsHidden, FRig.Scripts.Warnings);
  Assert.Contains(FRig.Scripts.Printed, 'after trigger');
end;

procedure TTestD3SysGameEvents.DovrebbeDareIlSegnalePrimaDiAttivare;
var
  LWorld: TD3ScriptWorld;
begin
  LWorld := TD3ScriptWorld.Create(TD3GameLogPrinter.Create(FRig.Scripts.Log));
  FRig.Scripts.Host.SignalWorld := LWorld;
  LWorld.Attach(FRig.Game);
  // the thread that waits for the signal is the one of the trigger: the function takes its place
  Load('void handler() { sys.println( "signal ran" ); }'#10 +
    'void main() { sys.onSignal( 2, $static1, "handler" ); sys.trigger( $static1 ); sys.println( "after trigger" ); }'#10,
    SStatic);
  Assert.Contains(FRig.Scripts.Printed, 'signal ran', FRig.Scripts.Warnings);
  Assert.DoesNotContain(FRig.Scripts.Printed, 'after trigger');
  Assert.IsFalse(FRig.Game.FindEntity('static1').IsHidden, 'activated after the signal');
end;

procedure TTestD3SysGameEvents.DovrebbeProseguireDopoIlTriggerDiUnoSpeaker;
begin
  Load('void main() { sys.trigger( $speaker1 ); sys.println( "after speaker" ); }'#10, SSpeaker);
  Assert.IsNotNull(FRig.Game.FindEntity('speaker1'));
  Assert.Contains(FRig.Scripts.Printed, 'after speaker', FRig.Scripts.Warnings);
end;

procedure TTestD3SysGameEvents.DovrebbeTerminareIlThreadSeLEntitaNonEsiste;
begin
  Load('void main() { sys.trigger( $missing ); sys.println( "after missing" ); }'#10, '');
  Assert.Contains(FRig.Scripts.Warnings, 'Entity not found for event ''trigger''');
  Assert.DoesNotContain(FRig.Scripts.Printed, 'after missing');
end;

end.
