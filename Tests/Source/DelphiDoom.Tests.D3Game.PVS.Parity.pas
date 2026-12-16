{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPVS (parity with the C++) }
{                                                                              }
{  The golden of every scenario is what the REAL Pvs.cpp wrote over the dump of the}
{  same world (Tools\Verifica\255\Build-Harness-PVS.ps1); DD_D3PVS_WRITE_DUMPS rewrites}
{  the dumps (then run the script for the golden).                            }
{                                                                             }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PVS.Parity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePVSParity = class
  public
    [Test]
    [TestCase('rooms', 'rooms')]
    [TestCase('zigzag', 'zigzag')]
    [TestCase('stairs', 'stairs')]
    procedure DovrebbeDareLeStesseRigheDelC(const AName: string);
    [Test]
    [TestCase('rooms', 'rooms')]
    [TestCase('zigzag', 'zigzag')]
    [TestCase('stairs', 'stairs')]
    procedure DovrebbeScrivereLoStessoDump(const AName: string);
    [Test]
    procedure DovrebbeNonVedereLaStanzaDopoDueCurve;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.D3Render.World.Intf, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.PVS.Replay;

{ TTestD3GamePVSParity }

function ScenarioPath(const AName, ASuffix: string; const AFolder: string): string;
begin
  Result := TPath.Combine(TTestFiles.FindFolderUp('Tests\Data\D3PVS'), AFolder + PathDelim + AName + ASuffix);
end;

function ReadText(const AFileName: string): string;
begin
  Result := StringReplace(TFile.ReadAllText(AFileName, TEncoding.ANSI), #13#10, #10, [rfReplaceAll]);
end;

function ScenarioWorld(const AName: string): ID3RenderWorld;
begin
  Result := TD3PVSReplay.WorldFromProc(AnsiString(ReadText(ScenarioPath(AName, '.proc', 'scenarios'))), AnsiString(AName));
end;

procedure TTestD3GamePVSParity.DovrebbeDareLeStesseRigheDelC(const AName: string);
begin
  // the golden is what the REAL Pvs.cpp wrote over the dump of the same world (Build-Harness-PVS.ps1)
  Assert.AreEqual(ReadText(ScenarioPath(AName, '.golden.txt', 'golden')), TD3PVSReplay.Result(ScenarioWorld(AName)));
end;

procedure TTestD3GamePVSParity.DovrebbeScrivereLoStessoDump(const AName: string);
var
  LFileName: string;
begin
  // the dump that the harness read: DD_D3PVS_WRITE_DUMPS rewrites it (then run Build-Harness-PVS.ps1 for the golden)
  LFileName := ScenarioPath(AName, '.dump.txt', 'scenarios');
  if GetEnvironmentVariable('DD_D3PVS_WRITE_DUMPS') <> '' then
    TFile.WriteAllText(LFileName, TD3PVSReplay.Dump(ScenarioWorld(AName)), TEncoding.ANSI);
  Assert.AreEqual(ReadText(LFileName), TD3PVSReplay.Dump(ScenarioWorld(AName)));
end;

procedure TTestD3GamePVSParity.DovrebbeNonVedereLaStanzaDopoDueCurve;
var
  LResult: string;
begin
  // the portals of the rooms in a row are at the two ends of the wall in turn: no straight line goes through three
  LResult := TD3PVSReplay.Result(ScenarioWorld('zigzag'));
  // the first room sees the next two, not the ones after the third portal; the middle room sees the whole row
  Assert.Contains(LResult, 'PVS 0 11100'#10);
  Assert.Contains(LResult, 'PVS 2 11111'#10);
  Assert.Contains(LResult, 'PVS 4 00111'#10);
end;

end.
