{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - Doom3 -record across the maps     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.RecordApplication;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  /// <summary>
  ///   Doom3 -record on the game in memory of TTestDoom3SyntheticGame: the renderer made again for every map loaded
  ///   (the next level, the restart of the restart menu) and the frames outside the game with -events
  /// </summary>
  [TestFixture]
  [Category('doom3')]
  TTestDoom3RecordApplication = class(TObject)
  strict private
    FDisk: TMemoryWriteDisk;
    FDiskRef: IGameDisk;
    FOutput: TStringBuilder;
    FCallsFile: string;
    function Run(const AArguments: TArray<string>): Integer;
    function Output: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The next level: a second start of the renderer, on the world of the map b, and its summary</summary>
    [Test]
    procedure DovrebbePreparareDiNuovoIlRendererAlCambioDiLivello;
    /// <summary>With -events died does not stop the recording: the click restarts the map and the renderer</summary>
    [Test]
    procedure ConEventsDovrebbeRicominciareDopoLaMorte;
    /// <summary>Without -events died stops the recording, as before</summary>
    [Test]
    procedure SenzaEventsLaMorteDovrebbeFermareLaRegistrazione;
    /// <summary>
    ///   saveGame writes savegames/slot.tga: the view of the player drawn in the crop of 320 x 240 of the virtual
    ///   screen (on a window of 800 x 600: 400 x 300) and read back in a frame of its own, without a swap; the
    ///   recorder gives no pixels, so they are black with the alpha at 255, rows from the bottom. The autosave has
    ///   none. Before, no .tga was written
    /// </summary>
    [Test]
    procedure UnSalvataggioDovrebbeScrivereLaSchermataTga;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Doom3.Types, DelphiDoom.Doom3.RecordApplication, DelphiDoom.Tests.Doom3.SyntheticGame;

{ TTestDoom3RecordApplication }

procedure TTestDoom3RecordApplication.Setup;
begin
  FDisk := TMemoryWriteDisk.Create;
  FDiskRef := FDisk;
  TTestDoom3SyntheticGame.AddGame(FDisk);
  FOutput := TStringBuilder.Create;
  FCallsFile := TPath.GetTempFileName;
end;

procedure TTestDoom3RecordApplication.TearDown;
begin
  if TFile.Exists(FCallsFile) then
    TFile.Delete(FCallsFile);
  FreeAndNil(FOutput);
  FDiskRef := nil;
end;

function TTestDoom3RecordApplication.Run(const AArguments: TArray<string>): Integer;
begin
  Result := TD3RecordApplication.Run(['-record', FCallsFile] + AArguments,
    TTestDoom3SyntheticGame.Environment(FDisk, FOutput));
end;

function TTestDoom3RecordApplication.Output: string;
begin
  Result := FOutput.ToString;
end;

procedure TTestDoom3RecordApplication.DovrebbePreparareDiNuovoIlRendererAlCambioDiLivello;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '60', '+map', 'a', '+wait', '20', '+script',
    TTestDoom3SyntheticGame.END_LEVEL_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('map: maps/b' + sLineBreak), Output);
  Assert.IsTrue(Output.Contains('backend start: '), Output);
  Assert.IsTrue(Output.Contains('backend start 2'), 'the start on the map b: ' + Output);
  Assert.IsTrue(Output.Contains('backend prepared 2 times'), Output);
  // the starts and the summary are not frames of the game
  Assert.IsTrue(Output.Contains('backend frames: 60 recorded (from frame 1,'), Output);
  Assert.IsFalse(Output.Contains('session maps:'), 'only with -events: ' + Output);
end;

procedure TTestDoom3RecordApplication.ConEventsDovrebbeRicominciareDopoLaMorte;
begin
  TTestDoom3SyntheticGame.AddClick(FDisk, 40);
  Assert.AreEqual(D3_EXIT_OK, Run(['-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '80', '+map', 'a',
    '+wait', '20', '+script', TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('map: maps/a' + sLineBreak), Output);
  Assert.IsTrue(Output.Contains('backend prepared 2 times'), Output);
  Assert.IsTrue(Output.Contains('session maps: 80 frames of the program, '), Output);
  Assert.IsTrue(Output.Contains('; 2 maps loaded, 1 restarts, '), Output);
  Assert.IsFalse(Output.Contains('backend frames: 80 recorded'), 'nothing drawn with the menu up: ' + Output);
end;

procedure TTestDoom3RecordApplication.SenzaEventsLaMorteDovrebbeFermareLaRegistrazione;
begin
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-frames', '80', '+map', 'a', '+wait', '20', '+script',
    TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('no map is running'), Output);
end;

procedure TTestDoom3RecordApplication.UnSalvataggioDovrebbeScrivereLaSchermataTga;
const
  WIDTH = 400;
  HEIGHT = 300;
var
  LStream: TStream;
  LTga: TBytes;
  LCalls: string;
  LIndex: Integer;
  LScreenshot: Integer;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '30', '-width', '800', '-height', '600', '+map', 'a', '+wait', '10',
    '+saveGame', 'slot']), Output);
  // one: the autosave at the start of the map has none
  Assert.IsTrue(Output.Contains('save screenshots: 1'), Output);
  // the frame of the screenshot is not a frame of the game
  Assert.IsTrue(Output.Contains('backend frames: 30 recorded (from frame 1, 800 x 600)'), Output);
  LStream := FDisk.OpenRead('c:\save\base\savegames\slot.tga');
  Assert.IsNotNull(LStream, 'the screenshot');
  try
    SetLength(LTga, LStream.Size);
    LStream.ReadBuffer(LTga[0], LStream.Size);
  finally
    LStream.Free;
  end;
  Assert.AreEqual(18 + WIDTH * HEIGHT * 4, Integer(Length(LTga)), 'header and pixels');
  Assert.AreEqual(2, Integer(LTga[2]), 'uncompressed');
  Assert.AreEqual(WIDTH, Integer(LTga[12]) + Integer(LTga[13]) * 256, 'width');
  Assert.AreEqual(HEIGHT, Integer(LTga[14]) + Integer(LTga[15]) * 256, 'height');
  Assert.AreEqual(32, Integer(LTga[16]), 'bits');
  Assert.AreEqual(0, Integer(LTga[17]), 'rows from the bottom');
  for LIndex := 0 to WIDTH * HEIGHT - 1 do
    if (LTga[18 + LIndex * 4] <> 0) or (LTga[18 + LIndex * 4 + 3] <> $FF) then
      Assert.Fail(Format('pixel %d', [LIndex]));
  // the description still says no screenshot on line 3, as the original
  Assert.IsTrue(FDisk.ReadText('c:\save\base\savegames\slot.txt').EndsWith('""'#10), 'description');
  // the lines of a frame come before its FRAME line: those of the screenshot end with the read of the back buffer
  LCalls := TFile.ReadAllText(FCallsFile);
  LScreenshot := LCalls.IndexOf('FRAME screenshot 11 ');
  Assert.IsTrue(LScreenshot > 0, 'the frame of the screenshot');
  Assert.IsTrue(LCalls.Substring(0, LScreenshot).EndsWith('glReadBuffer($0405)'#10 +
    Format('glReadPixels(0,0,%d,%d,$1907,$1401,ptr)', [WIDTH, HEIGHT]) + #10),
    'the back buffer read at the end of the frame');
end;

end.
