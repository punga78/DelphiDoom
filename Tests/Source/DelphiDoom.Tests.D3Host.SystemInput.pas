{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 host library - the input of the system      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.SystemInput;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.InputFeed.Types,
  DelphiDoom.D3Host.InputFeed.Intf, DelphiDoom.D3Host.SystemInput;

type
  [TestFixture]
  [Category('D3Host')]
  TTestD3HostSystemInput = class
  strict private
    type
      /// <summary>A source that gives what the test puts in it and remembers the frames it was asked</summary>
      TFakeInputFeed = class(TInterfacedObject, ID3InputFeed)
      strict private
        FPending: TArray<TD3InputEvent>;
        FLastFrame: Integer;
      public
        /// <summary>Gives the pending events</summary>
        function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
        /// <summary>An event for the next poll</summary>
        procedure Add(const AKind: TD3InputEventKind; const AValue: Integer; const AValue2: Integer = 0);
        /// <summary>The frame of the last poll</summary>
        property LastFrame: Integer read FLastFrame;
      end;

      /// <summary>A printer that keeps the text</summary>
      TFakeInputPrinter = class(TInterfacedObject, ID3Printer)
      strict private
        FText: AnsiString;
      public
        /// <summary>Keeps the text</summary>
        procedure Printf(const AText: AnsiString);
        /// <summary>Keeps the text</summary>
        procedure DPrintf(const AText: AnsiString);
        /// <summary>What was printed</summary>
        property Text: AnsiString read FText;
      end;
    var
      FFeed: TFakeInputFeed;
    FFeedRef: ID3InputFeed;
    FInput: TD3SystemInput;
    FInputRef: IInterface;
    FState: TD3CommonState;
    function Events: string;
    function Keyboard: string;
    function Mouse: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareUnTastoAllaTastieraEAllaCoda;
    [Test]
    procedure DovrebbeDareUnDatoEUnEventoPerOgniAsseDelMouse;
    [Test]
    procedure DovrebbeDareIPulsantiDelMouseComeAzioniETasti;
    [Test]
    procedure DovrebbeDareLaRotellaComeAzioneEComeCoppieDiTasti;
    [Test]
    procedure DovrebbeDareIlCarattereSoloAllaCoda;
    [Test]
    procedure DovrebbeChiedereIlFotogrammaSuccessivoAQuelloDelloStato;
    [Test]
    procedure DovrebbeScartareIDatiDiUnaTastieraTroppoPiena;
    [Test]
    procedure DovrebbeTogliereIlPiuVecchioEDirloQuandoLaCodaEPiena;
    [Test]
    procedure DovrebbeRifiutareUnaSorgenteNulla;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Host.Input.Intf;

function TTestD3HostSystemInput.TFakeInputFeed.Poll(const AFrame: Integer): TArray<TD3InputEvent>;
begin
  FLastFrame := AFrame;
  Result := FPending;
  FPending := nil;
end;

procedure TTestD3HostSystemInput.TFakeInputFeed.Add(const AKind: TD3InputEventKind; const AValue: Integer;
  const AValue2: Integer);
begin
  FPending := FPending + [TD3InputEvent.Make(1, AKind, AValue, AValue2)];
end;

procedure TTestD3HostSystemInput.TFakeInputPrinter.Printf(const AText: AnsiString);
begin
  FText := FText + AText;
end;

procedure TTestD3HostSystemInput.TFakeInputPrinter.DPrintf(const AText: AnsiString);
begin
  FText := FText + AText;
end;

procedure TTestD3HostSystemInput.Setup;
begin
  FFeed := TFakeInputFeed.Create;
  FFeedRef := FFeed;
  FInput := TD3SystemInput.Create(FFeedRef);
  FInputRef := FInput as IInterface;
  FState := TD3CommonState.Create;
end;

procedure TTestD3HostSystemInput.TearDown;
begin
  FInputRef := nil;
  FFeedRef := nil;
  FState.Free;
end;

function TTestD3HostSystemInput.Events: string;
var
  LEvent: TD3SysEvent;
begin
  Result := '';
  LEvent := FInput.GetEvent;
  while LEvent.EvType <> SE_NONE do
  begin
    Result := Result + Format('%d:%d:%d ', [LEvent.EvType, LEvent.EvValue, LEvent.EvValue2]);
    LEvent := FInput.GetEvent;
  end;
  Result := Trim(Result);
end;

function TTestD3HostSystemInput.Keyboard: string;
var
  LIndex: Integer;
  LKey: Integer;
  LDown: Boolean;
begin
  Result := '';
  for LIndex := 0 to FInput.PollKeyboardEvents - 1 do
    if FInput.ReturnKeyboardEvent(LIndex, LKey, LDown) then
      Result := Result + Format('%d:%d ', [LKey, Ord(LDown)]);
  FInput.EndKeyboardEvents;
  Result := Trim(Result);
end;

function TTestD3HostSystemInput.Mouse: string;
var
  LIndex: Integer;
  LAction: Integer;
  LValue: Integer;
begin
  Result := '';
  for LIndex := 0 to FInput.PollMouseEvents - 1 do
    if FInput.ReturnMouseEvent(LIndex, LAction, LValue) then
      Result := Result + Format('%d:%d ', [LAction, LValue]);
  FInput.EndMouseEvents;
  Result := Trim(Result);
end;

procedure TTestD3HostSystemInput.DovrebbeDareUnTastoAllaTastieraEAllaCoda;
begin
  FFeed.Add(iekKey, Ord('w'), 1);
  FFeed.Add(iekKey, Ord('w'), 0);
  FInput.GenerateEvents;
  Assert.AreEqual('1:119:1 1:119:0', Events);
  Assert.AreEqual('119:1 119:0', Keyboard);
  Assert.AreEqual('', Mouse);
  // a poll takes the data: the next one is empty
  Assert.AreEqual('', Keyboard);
end;

procedure TTestD3HostSystemInput.DovrebbeDareUnDatoEUnEventoPerOgniAsseDelMouse;
begin
  FFeed.Add(iekMouseMove, 5, -2);
  FFeed.Add(iekMouseMove, 0, 3);
  FInput.GenerateEvents;
  Assert.AreEqual('3:5:0 3:0:-2 3:0:3', Events);
  Assert.AreEqual(Format('%d:5 %d:-2 %d:3', [M_DELTAX, M_DELTAY, M_DELTAY]), Mouse);
end;

procedure TTestD3HostSystemInput.DovrebbeDareIPulsantiDelMouseComeAzioniETasti;
begin
  FFeed.Add(iekMouseButton, 2, 1);
  FInput.GenerateEvents;
  Assert.AreEqual(Format('1:%d:1', [K_MOUSE2]), Events);
  Assert.AreEqual(Format('%d:1', [M_ACTION2]), Mouse);
  Assert.AreEqual('', Keyboard);
end;

procedure TTestD3HostSystemInput.DovrebbeDareLaRotellaComeAzioneEComeCoppieDiTasti;
begin
  FFeed.Add(iekWheel, -2);
  FInput.GenerateEvents;
  Assert.AreEqual(Format('1:%0:d:1 1:%0:d:0 1:%0:d:1 1:%0:d:0', [K_MWHEELDOWN]), Events);
  Assert.AreEqual(Format('%d:-2', [M_DELTAZ]), Mouse);
end;

procedure TTestD3HostSystemInput.DovrebbeDareIlCarattereSoloAllaCoda;
begin
  FFeed.Add(iekChar, 97);
  FInput.GenerateEvents;
  Assert.AreEqual('2:97:0', Events);
  Assert.AreEqual('', Keyboard);
  Assert.AreEqual('', Mouse);
end;

procedure TTestD3HostSystemInput.DovrebbeChiedereIlFotogrammaSuccessivoAQuelloDelloStato;
begin
  FInput.GenerateEvents;
  Assert.AreEqual(1, FFeed.LastFrame);
  FInput.Attach(FState, nil);
  FState.FrameNumber := 41;
  FInput.GenerateEvents;
  Assert.AreEqual(42, FFeed.LastFrame);
end;

procedure TTestD3HostSystemInput.DovrebbeScartareIDatiDiUnaTastieraTroppoPiena;
var
  LIndex: Integer;
begin
  for LIndex := 1 to D3_INPUT_BUFFER_SIZE + 1 do
    FFeed.Add(iekKey, Ord('a'), LIndex and 1);
  FInput.GenerateEvents;
  // DI_BUFFEROVERFLOW: the device is acquired again and the data are lost
  Assert.AreEqual(0, FInput.PollKeyboardEvents);
  FInput.EndKeyboardEvents;
  FFeed.Add(iekKey, Ord('b'), 1);
  FInput.GenerateEvents;
  Assert.AreEqual('98:1', Keyboard);
end;

procedure TTestD3HostSystemInput.DovrebbeTogliereIlPiuVecchioEDirloQuandoLaCodaEPiena;
var
  LPrinter: TFakeInputPrinter;
  LPrinterRef: ID3Printer;
  LIndex: Integer;
  LEvent: TD3SysEvent;
begin
  LPrinter := TFakeInputPrinter.Create;
  LPrinterRef := LPrinter;
  FInput.Attach(FState, LPrinterRef);
  for LIndex := 0 to D3_MAX_QUED_EVENTS do
    FFeed.Add(iekChar, LIndex);
  FInput.GenerateEvents;
  Assert.AreEqual(AnsiString('Sys_QueEvent: overflow'#10), LPrinter.Text);
  LEvent := FInput.GetEvent;
  Assert.AreEqual(1, LEvent.EvValue);
  FInput.Attach(nil, nil);
end;

procedure TTestD3HostSystemInput.DovrebbeRifiutareUnaSorgenteNulla;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3SystemInput.Create(nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3HostSystemInput);

end.
