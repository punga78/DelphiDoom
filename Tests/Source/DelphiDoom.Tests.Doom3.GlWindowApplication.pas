{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - Doom3 -glwindow without a window  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.GlWindowApplication;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.D3Backend.GlContext.Intf,
  DelphiDoom.Tests.Wad.MemoryWriteDisk, DelphiDoom.Tests.Doom3.FakeGlContext;

type
  /// <summary>
  ///   Doom3 -glwindow on the game in memory of TTestDoom3SyntheticGame with a window that is not one and the
  ///   recording device (no context, no driver): the renderer made again for every map, the frames outside the game
  ///   with -events
  /// </summary>
  [TestFixture]
  [Category('doom3')]
  TTestDoom3GlWindowApplication = class(TObject)
  strict private
    FDisk: TMemoryWriteDisk;
    FDiskRef: IGameDisk;
    FOutput: TStringBuilder;
    FContext: TTestDoom3FakeGlContext;
    FContextRef: ID3GlContext;
    function Run(const AArguments: TArray<string>): Integer;
    function Output: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The next level: the window draws the map b with a second renderer</summary>
    [Test]
    procedure DovrebbePreparareDiNuovoIlRendererAlCambioDiLivello;
    /// <summary>With -events the window stays after died, the click restarts the map and the drawing goes on</summary>
    [Test]
    procedure ConEventsDovrebbeRicominciareDopoLaMorte;
    /// <summary>Without -events the window ends when the map is no longer in game, as before</summary>
    [Test]
    procedure SenzaEventsLaMorteDovrebbeChiudereLaFinestra;
  end;

implementation

uses
  DelphiDoom.D3Backend.GlDevice.Intf, DelphiDoom.D3Backend.RecordingGlDevice, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.GlWindowApplication, DelphiDoom.Tests.D3Backend.FakeRecorder, DelphiDoom.Tests.Doom3.SyntheticGame;

{ TTestDoom3GlWindowApplication }

procedure TTestDoom3GlWindowApplication.Setup;
begin
  FDisk := TMemoryWriteDisk.Create;
  FDiskRef := FDisk;
  TTestDoom3SyntheticGame.AddGame(FDisk);
  FOutput := TStringBuilder.Create;
  FContext := TTestDoom3FakeGlContext.Create;
  FContextRef := FContext;
end;

procedure TTestDoom3GlWindowApplication.TearDown;
begin
  FContextRef := nil;
  FreeAndNil(FOutput);
  FDiskRef := nil;
end;

function TTestDoom3GlWindowApplication.Run(const AArguments: TArray<string>): Integer;
var
  LContext: ID3GlContext;
begin
  LContext := FContextRef;
  Result := TD3GlWindowApplication.Run(['-glwindow'] + AArguments,
    TTestDoom3SyntheticGame.Environment(FDisk, FOutput),
    function(const ATitle: string; const AWidth, AHeight: Integer): ID3GlContext
    begin
      Result := LContext;
    end,
    function: ID3GlDevice
    begin
      Result := TD3RecordingGlDevice.Create(TTestD3BackendRecorder.Create);
    end);
end;

function TTestDoom3GlWindowApplication.Output: string;
begin
  Result := FOutput.ToString;
end;

procedure TTestDoom3GlWindowApplication.DovrebbePreparareDiNuovoIlRendererAlCambioDiLivello;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '60', '+map', 'a', '+wait', '20', '+script',
    TTestDoom3SyntheticGame.END_LEVEL_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('backend: 60 frames drawn, 0 failures'), Output);
  Assert.IsTrue(Output.Contains('backend prepared 2 times'), Output);
  Assert.AreEqual(60, FContext.Swaps, 'one swap a frame');
end;

procedure TTestDoom3GlWindowApplication.ConEventsDovrebbeRicominciareDopoLaMorte;
begin
  TTestDoom3SyntheticGame.AddClick(FDisk, 40);
  Assert.AreEqual(D3_EXIT_OK, Run(['-events', TTestDoom3SyntheticGame.EVENTS_FILE, '-frames', '80', '+map', 'a',
    '+wait', '20', '+script', TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(Output.Contains('backend prepared 2 times'), Output);
  // the window runs the frame of the map command before the N frames it draws
  Assert.IsTrue(Output.Contains('session maps: 81 frames of the program, '), Output);
  Assert.IsTrue(Output.Contains('; 2 maps loaded, 1 restarts, '), Output);
  Assert.IsFalse(Output.Contains('backend: 80 frames drawn'), 'nothing drawn with the menu up: ' + Output);
  Assert.IsTrue((FContext.Swaps > 40) and (FContext.Swaps < 80), 'drawn before and after: ' + IntToStr(FContext.Swaps));
end;

procedure TTestDoom3GlWindowApplication.SenzaEventsLaMorteDovrebbeChiudereLaFinestra;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-frames', '80', '+map', 'a', '+wait', '20', '+script',
    TTestDoom3SyntheticGame.DIE_SCRIPT]), Output);
  Assert.IsTrue(FContext.Swaps < 30, 'the window ends with the map: ' + IntToStr(FContext.Swaps));
  Assert.IsFalse(Output.Contains('backend prepared'), Output);
end;

end.
