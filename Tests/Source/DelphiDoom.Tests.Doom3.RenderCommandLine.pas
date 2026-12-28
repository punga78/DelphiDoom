{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the options of the backend modes  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.RenderCommandLine;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('doom3')]
  TTestDoom3RenderCommandLine = class(TObject)
  public
    [Test]
    procedure DovrebbeRiconoscereIModiPrimaDelPrimoPiu;
    [Test]
    procedure DovrebbeLeggereLeOpzioniDiRecord;
    [Test]
    procedure DovrebbeNonAvereLimiteDiFotogrammiNellaFinestra;
    [Test]
    procedure DovrebbeRifiutareLeOpzioniSbagliate;
    /// <summary>-events and its file, in both modes; without a file (or a + command in its place) it is wrong</summary>
    [Test]
    procedure DovrebbeLeggereIlFileDegliEventi;
    /// <summary>-sound plays the mixing of -glwindow on the card; -record has no card (the option is wrong)</summary>
    [Test]
    procedure DovrebbeLeggereSoundSoloNellaFinestra;
  end;

implementation

uses
  DelphiDoom.Doom3.Render.CommandLine;

{ TTestDoom3RenderCommandLine }

procedure TTestDoom3RenderCommandLine.DovrebbeRiconoscereIModiPrimaDelPrimoPiu;
begin
  Assert.IsTrue(TD3RenderCommandLine.IsRequested(['-record', 'a.txt', '+map', 'x']));
  Assert.IsTrue(TD3RenderCommandLine.IsRequested(['-GLWINDOW']));
  Assert.IsFalse(TD3RenderCommandLine.IsRequested(['-headless', '+set', 'x', '-record']));
  Assert.IsFalse(TD3RenderCommandLine.IsRequested([]));
  // the mode is chosen by its name even when the other options are wrong (the usage of that mode is printed)
  Assert.AreEqual(Ord(TD3RenderMode.GlWindow), Ord(TD3RenderCommandLine.RequestedMode(['-glwindow', '-frames', 'x'])));
  Assert.AreEqual(Ord(TD3RenderMode.Recording), Ord(TD3RenderCommandLine.RequestedMode(['-frames', '3', '-record'])));
  Assert.AreEqual(Ord(TD3RenderMode.None), Ord(TD3RenderCommandLine.RequestedMode(['+map', '-glwindow'])));
end;

procedure TTestDoom3RenderCommandLine.DovrebbeLeggereLeOpzioniDiRecord;
var
  LLine: TD3RenderCommandLine;
begin
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-record', 'calls.txt', '-frames', '160', '-from', '101', '-width',
    '800', '-height', '600', '+set', 'fs_basepath', '-x', '+map', 'game/mars_city1'], LLine));
  Assert.AreEqual(Ord(TD3RenderMode.Recording), Ord(LLine.Mode));
  Assert.AreEqual('calls.txt', LLine.FileName);
  Assert.AreEqual(160, LLine.Frames);
  Assert.AreEqual(101, LLine.FirstFrame);
  Assert.AreEqual(800, LLine.Width);
  Assert.AreEqual(600, LLine.Height);
  Assert.AreEqual(5, Integer(Length(LLine.EngineArguments)));
  Assert.AreEqual('-x', string(LLine.EngineArguments[2]), 'a value of the engine that starts with -');
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-record', 'c.txt'], LLine));
  Assert.AreEqual(D3_RENDER_DEFAULT_FRAMES, LLine.Frames);
  Assert.AreEqual(1, LLine.FirstFrame);
  Assert.AreEqual(D3_RENDER_DEFAULT_WIDTH, LLine.Width);
end;

procedure TTestDoom3RenderCommandLine.DovrebbeNonAvereLimiteDiFotogrammiNellaFinestra;
var
  LLine: TD3RenderCommandLine;
begin
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-glwindow', '+map', 'x'], LLine));
  Assert.AreEqual(Ord(TD3RenderMode.GlWindow), Ord(LLine.Mode));
  Assert.AreEqual(0, LLine.Frames, 'until the window is closed');
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-glwindow', '-frames', '30'], LLine));
  Assert.AreEqual(30, LLine.Frames);
end;

procedure TTestDoom3RenderCommandLine.DovrebbeRifiutareLeOpzioniSbagliate;
var
  LLine: TD3RenderCommandLine;
begin
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-record'], LLine), 'no file');
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-record', 'a', '-frames', '0'], LLine));
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-record', 'a', '-frames', 'x'], LLine));
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-record', 'a', '-unknown'], LLine));
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-frames', '10'], LLine), 'no mode');
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-record', 'a', '-glwindow'], LLine), 'two modes');
end;

procedure TTestDoom3RenderCommandLine.DovrebbeLeggereIlFileDegliEventi;
var
  LLine: TD3RenderCommandLine;
begin
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-record', 'a.txt', '-events', 'c:\in\a.events', '+map', 'x'], LLine));
  Assert.AreEqual('c:\in\a.events', LLine.EventsFile);
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-events', 'b.events', '-glwindow'], LLine));
  Assert.AreEqual('b.events', LLine.EventsFile);
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-record', 'a.txt'], LLine));
  Assert.AreEqual('', LLine.EventsFile, 'no input without the option');
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-record', 'a.txt', '-events'], LLine), 'no file');
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-record', 'a.txt', '-events', '+map', 'x'], LLine), 'a command');
end;

procedure TTestDoom3RenderCommandLine.DovrebbeLeggereSoundSoloNellaFinestra;
var
  LLine: TD3RenderCommandLine;
begin
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-glwindow', '-sound', '+map', 'x'], LLine));
  Assert.IsTrue(LLine.Sound);
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-glwindow', '+map', 'x'], LLine));
  Assert.IsFalse(LLine.Sound, 'no card without the option');
  Assert.IsTrue(TD3RenderCommandLine.TryParse(['-glwindow', '+set', 'x', '-sound'], LLine));
  Assert.IsFalse(LLine.Sound, 'after the first + it is a value of the engine');
  Assert.IsFalse(TD3RenderCommandLine.TryParse(['-record', 'a.txt', '-sound'], LLine));
end;

end.
