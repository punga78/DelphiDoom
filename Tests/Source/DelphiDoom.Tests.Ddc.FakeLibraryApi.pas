{******************************************************************************}
{                                                                              }
{  DelphiDoom: finto caricatore delle DLL dei compilatori (DUnitX)             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Ddc.FakeLibraryApi;

{$I ..\..\Framework\Scripting\PascalScript\PascalScriptCodegen.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  DelphiDoom.Ddc.LibraryApi.Intf;

type
  /// <summary>Che cosa scrivono le funzioni finte delle DLL e che cosa hanno ricevuto.</summary>
  TFakeExports = record
    PCode: string;
    Messages: string;
    CompileResult: Boolean;
    CompileCalls: Integer;
    ReceivedCode: string;
    UnitNames: string;
    RequestedUnits: string;
    ExportText: string;
    Disassembly: string;
    ReceivedPCode: string;
  end;

  /// <summary>IDdcLibraryApi in memoria: registra le chiamate e restituisce le funzioni finte.</summary>
  TFakeLibraryApi = class(TInterfacedObject, IDdcLibraryApi) // stile-ok: S05 il record e' il supporto di questo finto
  strict private
    FCalls: TStringList;
    FMissingExports: TStringList;
    FLibraryExists: Boolean;
    FNextHandle: HMODULE;
  public
    /// <summary>Prepara un caricatore che trova la DLL.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Registra il caricamento e da' un handle nuovo.</summary>
    function LoadLibrary(const AFileName: string): HMODULE;
    /// <summary>Registra lo scarico.</summary>
    function FreeLibrary(const AModule: HMODULE): Boolean;
    /// <summary>La funzione finta del nome chiesto; nil se e' tra le mancanti.</summary>
    function GetProcAddress(const AModule: HMODULE; const AName: string): Pointer;
    /// <summary>Quante chiamate registrate cominciano con il testo dato.</summary>
    function CountCalls(const APrefix: string): Integer;
    /// <summary>Le chiamate registrate.</summary>
    property Calls: TStringList read FCalls;
    /// <summary>Le funzioni che la DLL non ha.</summary>
    property MissingExports: TStringList read FMissingExports;
    /// <summary>False se la DLL non si carica.</summary>
    property LibraryExists: Boolean read FLibraryExists write FLibraryExists;
  end;

var
  FakeExports: TFakeExports;

implementation

// copia quanto sta nel buffer e dichiara la lunghezza che servirebbe, come le DLL vere
procedure CopyOut(const AText: string; var ABuffer: PChar; var ASize: Integer);
var
  LIndex: Integer;
begin
  LIndex := 1;
  while (LIndex <= Length(AText)) and (LIndex <= ASize) do
  begin
    ABuffer[LIndex - 1] := AText[LIndex];
    Inc(LIndex);
  end;
  ASize := Length(AText);
end;

function FakeCompile(const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer;
  var AMessages: PChar; var AMessagesSize: Integer): Boolean; stdcall;
begin
  Inc(FakeExports.CompileCalls);
  SetString(FakeExports.ReceivedCode, AInput, AInputSize);
  CopyOut(FakeExports.PCode, AOutput, AOutputSize);
  CopyOut(FakeExports.Messages, AMessages, AMessagesSize);
  Result := FakeExports.CompileResult;
end;

procedure FakeGetUnits(var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  CopyOut(FakeExports.UnitNames, AOutput, AOutputSize);
end;

procedure FakeGetUnitFunctions(const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LUnitName: string;
begin
  SetString(LUnitName, AInput, AInputSize);
  FakeExports.RequestedUnits := FakeExports.RequestedUnits + LUnitName + ';';
  CopyOut('procedure ' + LUnitName + 'Run;', AOutput, AOutputSize);
end;

procedure FakeGetText(var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  CopyOut(FakeExports.ExportText, AOutput, AOutputSize);
end;

procedure FakeGetDisassembly(const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  SetString(FakeExports.ReceivedPCode, AInput, AInputSize);
  CopyOut(FakeExports.Disassembly, AOutput, AOutputSize);
end;

{ TFakeLibraryApi }

constructor TFakeLibraryApi.Create;
begin
  inherited Create;
  FCalls := TStringList.Create;
  FMissingExports := TStringList.Create;
  FLibraryExists := True;
  FNextHandle := 1000;
end;

destructor TFakeLibraryApi.Destroy;
begin
  FMissingExports.Free;
  FCalls.Free;
  inherited;
end;

function TFakeLibraryApi.LoadLibrary(const AFileName: string): HMODULE;
begin
  FCalls.Add('load ' + AFileName);
  if not FLibraryExists then
    Exit(0);
  Inc(FNextHandle);
  Result := FNextHandle;
end;

function TFakeLibraryApi.FreeLibrary(const AModule: HMODULE): Boolean;
begin
  FCalls.Add('free ' + UIntToStr(AModule));
  Result := True;
end;

function TFakeLibraryApi.GetProcAddress(const AModule: HMODULE; const AName: string): Pointer;
begin
  FCalls.Add('proc ' + AName);
  if FMissingExports.IndexOf(AName) >= 0 then
    Exit(nil);
  if AName.StartsWith('dd_compile_') then
    Result := @FakeCompile
  else if AName.StartsWith('dd_getavailableunits_') then
    Result := @FakeGetUnits
  else if AName.StartsWith('dd_getunitfunctions_') then
    Result := @FakeGetUnitFunctions
  else if AName.StartsWith('dd_getdisassembly_') then
    Result := @FakeGetDisassembly
  else
    Result := @FakeGetText;
end;

function TFakeLibraryApi.CountCalls(const APrefix: string): Integer;
var
  LCall: string;
begin
  Result := 0;
  for LCall in FCalls do
    if LCall.StartsWith(APrefix) then
      Inc(Result);
end;

end.
