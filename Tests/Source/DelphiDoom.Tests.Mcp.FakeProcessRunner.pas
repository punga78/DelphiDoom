{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - esecutore di programmi finto              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FakeProcessRunner;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.ProcessRunner.Intf;

type
  /// <summary>
  ///   Esecutore finto: non avvia niente, ricorda la richiesta e scrive nella cartella della corsa
  ///   cio' che il gioco scriverebbe (il BMP di -framedump, il file di -statehash, il log degli
  ///   errori in DATA\LOGS), secondo i campi impostati dal test
  /// </summary>
  TFakeMcpProcessRunner = class(TInterfacedObject, IMcpProcessRunner)
  strict private
    FCalls: Integer;
    FLastRequest: TMcpProcessRequest;
    FExitCode: Cardinal;
    FTimedOut: Boolean;
    FErrorLog: string;
    FStateText: string;
    FWriteFrame: Boolean;
    FCrashText: string;
    FPilotReport: string;
    FWriteShot: Boolean;
    FWriteDemo: Boolean;
    class function ValueAfter(const AArguments: TArray<string>; const AOption: string;
      AOffset: Integer): string; static;
  public
    constructor Create;
    function Run(const ARequest: TMcpProcessRequest): TMcpProcessResult;
    /// <summary>Un BMP di 32 bit dall'alto come lo scrive il motore: 2 x 2, quarto byte a zero</summary>
    class function FrameBitmap: TBytes; static;
    property Calls: Integer read FCalls;
    property LastRequest: TMcpProcessRequest read FLastRequest;
    property ExitCode: Cardinal read FExitCode write FExitCode;
    property TimedOut: Boolean read FTimedOut write FTimedOut;
    property ErrorLog: string read FErrorLog write FErrorLog;
    property StateText: string read FStateText write FStateText;
    property WriteFrame: Boolean read FWriteFrame write FWriteFrame;
    property CrashText: string read FCrashText write FCrashText;
    /// <summary>Il rapporto scritto accanto al copione di -autoscript</summary>
    property PilotReport: string read FPilotReport write FPilotReport;
    /// <summary>Scrive la foto 1 del copione</summary>
    property WriteShot: Boolean read FWriteShot write FWriteShot;
    /// <summary>Scrive la demo di -record</summary>
    property WriteDemo: Boolean read FWriteDemo write FWriteDemo;
  end;

implementation

uses
  System.IOUtils;

{ TFakeMcpProcessRunner }

constructor TFakeMcpProcessRunner.Create;
begin
  inherited Create;
  FWriteFrame := True;
  FStateText := '# paritystate v1'#10'T 0 0 px=1 py=2 hp=100 lt=1'#10 +
    'T 1 0 mobj=00 px=-223 py=-16 hp=87 lt=2'#10;
end;

class function TFakeMcpProcessRunner.ValueAfter(const AArguments: TArray<string>; const AOption: string;
  AOffset: Integer): string;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AArguments) - AOffset do
    if AArguments[LIndex] = AOption then
      Exit(AArguments[LIndex + AOffset]);
  Result := '';
end;

class function TFakeMcpProcessRunner.FrameBitmap: TBytes;
const
  HEADER: array[0..53] of Byte = ($42, $4D, 70, 0, 0, 0, 0, 0, 0, 0, 54, 0, 0, 0, 40, 0, 0, 0, 2, 0, 0, 0,
    $FE, $FF, $FF, $FF, 1, 0, 32, 0, 0, 0, 0, 0, 16, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0);
  // blu, verde, rosso, non usato: rosso, verde in alto; blu, bianco in basso
  PIXELS: array[0..15] of Byte = (0, 0, $FF, 0, 0, $FF, 0, 0, $FF, 0, 0, 0, $FF, $FF, $FF, 0);
begin
  SetLength(Result, Length(HEADER) + Length(PIXELS));
  Move(HEADER[0], Result[0], Length(HEADER));
  Move(PIXELS[0], Result[Length(HEADER)], Length(PIXELS));
end;

function TFakeMcpProcessRunner.Run(const ARequest: TMcpProcessRequest): TMcpProcessResult;
var
  LLogs: string;
  LExecutableName: string;
  LScript: string;
begin
  Inc(FCalls);
  FLastRequest := ARequest;
  LExecutableName := ChangeFileExt(ExtractFileName(ARequest.Executable), '');
  if FWriteFrame and (ValueAfter(ARequest.Arguments, '-framedump', 2) <> '') then
    TFile.WriteAllBytes(ValueAfter(ARequest.Arguments, '-framedump', 2), FrameBitmap);
  LScript := ValueAfter(ARequest.Arguments, '-autoscript', 1);
  if LScript <> '' then
  begin
    TFile.WriteAllText(LScript + '.log', FPilotReport, TEncoding.ASCII);
    if FWriteShot then
      TFile.WriteAllBytes(LScript + '.1.bmp', FrameBitmap);
  end;
  if FWriteDemo and (ValueAfter(ARequest.Arguments, '-record', 1) <> '') then
    TFile.WriteAllBytes(ValueAfter(ARequest.Arguments, '-record', 1), TBytes.Create(1, 2, 3));
  if FStateText <> '' then
    TFile.WriteAllText(ValueAfter(ARequest.Arguments, '-statehash', 1), FStateText, TEncoding.ASCII);
  LLogs := TPath.Combine(ValueAfter(ARequest.Arguments, '-data', 1), 'DATA\LOGS');
  TDirectory.CreateDirectory(LLogs);
  TFile.WriteAllText(TPath.Combine(LLogs, LExecutableName + '_stderr.txt'), FErrorLog, TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(LLogs, LExecutableName + '_stdout.txt'), 'riga 1'#13#10'Halt(0)'#13#10,
    TEncoding.ASCII);
  TFile.WriteAllText(ARequest.StandardErrorFile, FErrorLog, TEncoding.ASCII);
  if FCrashText <> '' then
    TFile.WriteAllText(TPath.Combine(ExtractFilePath(ARequest.Executable), 'crash.txt'), FCrashText,
      TEncoding.ASCII);
  Result := Default(TMcpProcessResult);
  Result.ExitCode := FExitCode;
  Result.TimedOut := FTimedOut;
  Result.ElapsedMilliseconds := 10;
end;

end.
