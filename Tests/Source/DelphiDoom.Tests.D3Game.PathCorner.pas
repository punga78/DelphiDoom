{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPathCorner                 }
{                                                                              }
{  Synthetic maps: no C++ parity.                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PathCorner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePathCorner = class
  strict private
    FRig: TD3MapRig;
    class function CornerText(const AName, AKeys: AnsiString): AnsiString; static;
    procedure Load(const AEntities, AScript: AnsiString);
    function Find(const AName: AnsiString): TD3Entity;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>Only the targets that are path corners are chosen</summary>
    [Test]
    procedure DovrebbeScegliereSoloIBersagliCheSonoAngoliDiPercorso;
    /// <summary>With nothing left to choose there is no path</summary>
    [Test]
    procedure NonDovrebbeDareNienteSeIlBersaglioEIgnorato;
    /// <summary>The event of the scripts answers with the entity</summary>
    [Test]
    procedure DovrebbeRispondereAllEventoRandomPath;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.PathCorner;

const
  SMapName = 'p';
  SNoScript = 'void main() {}'#10;

class function TTestD3GamePathCorner.CornerText(const AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "path_corner"'#10'"name" "' + AName + '"'#10'"origin" "0 0 0"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GamePathCorner.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GamePathCorner.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GamePathCorner.Load(const AEntities, AScript: AnsiString);
begin
  FRig.AddMap(SMapName, AScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GamePathCorner.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName));
end;

procedure TTestD3GamePathCorner.DovrebbeScegliereSoloIBersagliCheSonoAngoliDiPercorso;
begin
  Load(CornerText('start', '"target" "place"'#10'"target1" "next"'#10) + CornerText('next', '') +
    '{'#10'"classname" "info_location"'#10'"name" "place"'#10'"origin" "0 0 0"'#10'}'#10, SNoScript);
  Assert.AreSame(Find('next'), TD3PathCorner.RandomPath(Find('start'), nil, FRig.Game));
end;

procedure TTestD3GamePathCorner.NonDovrebbeDareNienteSeIlBersaglioEIgnorato;
begin
  Load(CornerText('start', '"target" "next"'#10) + CornerText('next', ''), SNoScript);
  Assert.IsNull(TD3PathCorner.RandomPath(Find('start'), Find('next'), FRig.Game));
  Assert.IsNull(TD3PathCorner.RandomPath(Find('next'), nil, FRig.Game));
end;

procedure TTestD3GamePathCorner.DovrebbeRispondereAllEventoRandomPath;
begin
  Load(CornerText('start', '"target" "next"'#10) + CornerText('next', ''),
    'scriptEvent entity randomPath();'#10 +
    'scriptEvent string getName();'#10 +
    'void main() {'#10 +
    '  entity found;'#10 +
    '  found = $start.randomPath();'#10 +
    '  sys.println( "path " + found.getName() );'#10 +
    '}'#10);
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('path next'), FRig.Scripts.Log.Entries.Text);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePathCorner);

end.
