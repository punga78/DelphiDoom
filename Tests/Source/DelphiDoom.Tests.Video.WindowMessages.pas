{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the video library - the messages of the game window    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Video.WindowMessages;

{$I ..\..\Framework\Sistema\Video\DelphiDoom.Video.inc}

interface

uses
  System.Classes,
  Winapi.Windows,
  DUnitX.TestFramework,
  DelphiDoom.Video.WindowHost.Intf,
  DelphiDoom.Video.WindowMessages.Intf;

type
  [TestFixture]
  [Category('video')]
  TTestVideoWindowMessages = class(TObject)
  strict private
    FHost: IVideoWindowHost;
    FMessages: IVideoWindowMessages;
    FCalls: TStringList;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareUnHostNil;
    [Test]
    procedure DovrebbeNascondereIlCursoreELasciareIlMessaggioAWindows;
    [Test]
    procedure DovrebbeBloccareSalvaschermoERiduzioneAIcona;
    [Test]
    procedure DovrebbeBloccareLElencoDelleAttivitaSoloSeRichiesto;
    [Test]
    procedure DovrebbeDireAllHostCheIlFuocoEPersoOTornato;
    [Test]
    procedure DovrebbeNascondereLaFinestraEChiudereAllaDistruzione;
    [Test]
    procedure DovrebbeLasciareTuttoAWindowsSeIlGiocoEFinito;
    [Test]
    procedure DovrebbeRiprodurreLaVecchiaProceduraDellaFinestra;
  end;

implementation

uses
  System.SysUtils,
  Winapi.Messages,
  DelphiDoom.Video.WindowMessages;

const
  TEST_WINDOW = HWND(1234);

type
  // Writes every call of the window messages in a list
  TFakeWindowHost = class(TInterfacedObject, IVideoWindowHost)
  strict private
    FCalls: TStrings;
  public
    GameFinished: Boolean;
    constructor Create(const ACalls: TStrings);
    function IsGameFinished: Boolean;
    procedure HideCursor;
    procedure SetInBackground(const AInBackground: Boolean);
    procedure HideWindow(const AWindow: HWND);
    procedure Quit;
  end;

constructor TFakeWindowHost.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

function TFakeWindowHost.IsGameFinished: Boolean;
begin
  Result := GameFinished;
end;

procedure TFakeWindowHost.HideCursor;
begin
  FCalls.Add('cursor');
end;

procedure TFakeWindowHost.SetInBackground(const AInBackground: Boolean);
begin
  FCalls.Add('background ' + BoolToStr(AInBackground, True));
end;

procedure TFakeWindowHost.HideWindow(const AWindow: HWND);
begin
  FCalls.Add('hide ' + IntToStr(NativeUInt(AWindow)));
end;

procedure TFakeWindowHost.Quit;
begin
  FCalls.Add('quit');
end;

// The body of WindowProc as it was in i_main and gl_main, copied; the effects go to the list, True means
// that the procedure returned zero without calling DefWindowProc
function OldWindowProc(const ACalls: TStrings; const AGameFinished, ABlockTaskList: Boolean;
  const AWindow: HWND; const AMessage: UINT; const AWParam: WPARAM): Boolean;
begin
  Result := False;
  if not AGameFinished then
  begin
    case AMessage of
      WM_SETCURSOR:
        begin
          ACalls.Add('cursor');
        end;
      WM_SYSCOMMAND:
        begin
          if (AWParam = SC_SCREENSAVE) or (AWParam = SC_MINIMIZE) then
          begin
            Result := True;
            Exit;
          end;
          if ABlockTaskList and (AWParam = SC_TASKLIST) then
          begin
            Result := True;
            Exit;
          end;
        end;
      WM_SIZE:
        begin
          Result := True;
          Exit;
        end;
      WM_ACTIVATE:
        begin
          ACalls.Add('background ' + BoolToStr((LoWord(AWParam) = WA_INACTIVE) or (HiWord(AWParam) <> 0), True));
        end;
      WM_CLOSE:
        begin
          Result := True;
          Exit;
        end;
      WM_DESTROY:
        begin
          ACalls.Add('hide ' + IntToStr(NativeUInt(AWindow)));
          ACalls.Add('quit');
          Result := True;
          Exit;
        end;
    end;
  end;
end;

{ TTestVideoWindowMessages }

procedure TTestVideoWindowMessages.Setup;
begin
  FCalls := TStringList.Create;
  FHost := TFakeWindowHost.Create(FCalls);
  FMessages := TVideoWindowMessages.Create(FHost);
end;

procedure TTestVideoWindowMessages.TearDown;
begin
  FMessages := nil;
  FHost := nil;
  FreeAndNil(FCalls);
end;

function TTestVideoWindowMessages.Calls: string;
begin
  Result := FCalls.CommaText;
end;

procedure TTestVideoWindowMessages.DovrebbeRifiutareUnHostNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TVideoWindowMessages.Create(nil);
    end, EArgumentNilException);
end;

procedure TTestVideoWindowMessages.DovrebbeNascondereIlCursoreELasciareIlMessaggioAWindows;
var
  LAnswer: LRESULT;
begin
  Assert.IsFalse(FMessages.Handle(TEST_WINDOW, WM_SETCURSOR, 0, False, LAnswer));
  Assert.AreEqual('cursor', Calls);
end;

procedure TTestVideoWindowMessages.DovrebbeBloccareSalvaschermoERiduzioneAIcona;
var
  LAnswer: LRESULT;
begin
  Assert.IsTrue(FMessages.Handle(TEST_WINDOW, WM_SYSCOMMAND, SC_SCREENSAVE, False, LAnswer));
  Assert.IsTrue(FMessages.Handle(TEST_WINDOW, WM_SYSCOMMAND, SC_MINIMIZE, False, LAnswer));
  Assert.IsFalse(FMessages.Handle(TEST_WINDOW, WM_SYSCOMMAND, SC_KEYMENU, True, LAnswer));
  Assert.AreEqual<NativeInt>(0, LAnswer);
end;

procedure TTestVideoWindowMessages.DovrebbeBloccareLElencoDelleAttivitaSoloSeRichiesto;
var
  LAnswer: LRESULT;
begin
  Assert.IsTrue(FMessages.Handle(TEST_WINDOW, WM_SYSCOMMAND, SC_TASKLIST, True, LAnswer));
  Assert.IsFalse(FMessages.Handle(TEST_WINDOW, WM_SYSCOMMAND, SC_TASKLIST, False, LAnswer));
end;

procedure TTestVideoWindowMessages.DovrebbeDireAllHostCheIlFuocoEPersoOTornato;
var
  LAnswer: LRESULT;
begin
  Assert.IsFalse(FMessages.Handle(TEST_WINDOW, WM_ACTIVATE, WA_ACTIVE, False, LAnswer));
  Assert.IsFalse(FMessages.Handle(TEST_WINDOW, WM_ACTIVATE, WA_INACTIVE, False, LAnswer));
  // the high word tells that the window is minimized
  Assert.IsFalse(FMessages.Handle(TEST_WINDOW, WM_ACTIVATE, $10000 or WA_ACTIVE, False, LAnswer));
  Assert.AreEqual('"background False","background True","background True"', Calls);
end;

procedure TTestVideoWindowMessages.DovrebbeNascondereLaFinestraEChiudereAllaDistruzione;
var
  LAnswer: LRESULT;
begin
  Assert.IsTrue(FMessages.Handle(TEST_WINDOW, WM_DESTROY, 0, False, LAnswer));
  Assert.AreEqual('"hide 1234",quit', Calls);
end;

procedure TTestVideoWindowMessages.DovrebbeLasciareTuttoAWindowsSeIlGiocoEFinito;
var
  LAnswer: LRESULT;
  LMessage: UINT;
begin
  TFakeWindowHost(FHost).GameFinished := True;
  for LMessage := 0 to WM_USER do
    Assert.IsFalse(FMessages.Handle(TEST_WINDOW, LMessage, SC_MINIMIZE, True, LAnswer));
  Assert.AreEqual('', Calls);
end;

procedure TTestVideoWindowMessages.DovrebbeRiprodurreLaVecchiaProceduraDellaFinestra;
const
  PARAMETERS: array[0..12] of WPARAM = (0, 1, 2, $10000, $10001, $FFFFFFFF, SC_SCREENSAVE, SC_SCREENSAVE or 1,
    SC_MINIMIZE, SC_MINIMIZE or 2, SC_TASKLIST, SC_KEYMENU, SC_CLOSE);
var
  LExpected: TStringList;
  LMessage: UINT;
  LParameter: WPARAM;
  LFinished, LBlockTaskList, LAnswered: Boolean;
  LAnswer: LRESULT;
begin
  LExpected := TStringList.Create;
  try
    for LFinished := False to True do
      for LBlockTaskList := False to True do
        for LMessage := 0 to WM_USER do
          for LParameter in PARAMETERS do
          begin
            LExpected.Clear;
            FCalls.Clear;
            TFakeWindowHost(FHost).GameFinished := LFinished;
            LAnswered := FMessages.Handle(TEST_WINDOW, LMessage, LParameter, LBlockTaskList, LAnswer);
            Assert.AreEqual<Boolean>(OldWindowProc(LExpected, LFinished, LBlockTaskList, TEST_WINDOW, LMessage, LParameter),
              LAnswered);
            Assert.AreEqual(LExpected.CommaText, Calls);
            Assert.AreEqual<NativeInt>(0, LAnswer);
          end;
  finally
    LExpected.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestVideoWindowMessages);

end.
