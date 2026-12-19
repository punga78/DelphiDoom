{******************************************************************************}
{                                                                              }
{  DelphiDoom: UDMF library - reading the values                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Udmf.ValueReader;

interface

uses
  System.SysUtils, DelphiDoom.Udmf.Intf, DelphiDoom.Scanner.Scanner, DelphiDoom.Logging.Intf;

type
  /// <summary>
  ///   The words of a text, one by one: the parser asks for the keys, the formats for the values.
  ///   A value that is not what was asked is told to the log and read as 0
  /// </summary>
  TUdmfValueReader = class(TInterfacedObject, IUdmfValueReader)
  private
    FScanner: TScriptScanner;
    FLog: ILog;
    FToken: string;
    FRaw: string;
    FLineTranslate: Boolean;
    procedure Warn(const AFormat: string; const AArguments: array of const); overload;
    function GetLineTranslate: Boolean;
  public
    /// <summary>
    /// Starts reading the text, which must already be preprocessed; the log is optional and may be nil.
    /// </summary>
    /// <param name="AText">The text after the preprocessor</param>
    /// <param name="ALog">May be nil</param>
    constructor Create(const AText: string; const ALog: ILog);
    destructor Destroy; override;
    /// <summary>The next word: Token has it in capital letters, Raw as it was written; false at the end</summary>
    function Advance: Boolean;
    /// <summary>The current word in capital letters; empty after the end of the text.</summary>
    property Token: string read FToken;
    /// <summary>The current word as it was written; empty after the end of the text.</summary>
    property Raw: string read FRaw;
    /// <summary>
    /// Whether the specials have to be translated; the parser sets it when it reads the namespace.
    /// </summary>
    property LineTranslate: Boolean read GetLineTranslate write FLineTranslate;
    /// <summary>Reads the next word and returns it in capital letters; empty at the end of the text.</summary>
    function ReadToken: string;
    /// <summary>
    /// Reads the next word as a float; logs a warning and returns 0 when it is missing or not a number.
    /// </summary>
    function ReadFloat: Single;
    /// <summary>
    /// Reads the next word as an integer; logs a warning and returns 0 when it is missing or not a number.
    /// </summary>
    function ReadInteger: Integer;
    /// <summary>
    /// Reads the next word and returns the integers it starts with, up to the first part that is not one; nil with a warning when the word is missing.
    /// </summary>
    function ReadIntegerList: TArray<Integer>;
    /// <summary>Reads the next word and returns True when it is TRUE.</summary>
    function ReadIsTrue: Boolean;
    /// <summary>Writes the text to the log as a warning; nothing happens without a log.</summary>
    procedure Warn(const AText: string); overload;
  end;

implementation

uses
  DelphiDoom.Udmf.Text;

{ TUdmfValueReader }

constructor TUdmfValueReader.Create(const AText: string; const ALog: ILog);
begin
  inherited Create;
  FScanner := TScriptScanner.Create(AText, nil);
  FLog := ALog;
end;

destructor TUdmfValueReader.Destroy;
begin
  FScanner.Free;
  inherited Destroy;
end;

procedure TUdmfValueReader.Warn(const AText: string);
begin
  if Assigned(FLog) then
    FLog.Warning(AText);
end;

procedure TUdmfValueReader.Warn(const AFormat: string; const AArguments: array of const);
begin
  if Assigned(FLog) then
    FLog.Warning(Format(AFormat, AArguments));
end;

function TUdmfValueReader.GetLineTranslate: Boolean;
begin
  Result := FLineTranslate;
end;

function TUdmfValueReader.Advance: Boolean;
begin
  Result := FScanner.GetString;
  if Result then
  begin
    FRaw := FScanner.AsString;
    FToken := TUdmfText.ToUpper(FRaw);
  end
  else
  begin
    FRaw := '';
    FToken := '';
  end;
end;

function TUdmfValueReader.ReadToken: string;
begin
  Advance;
  Result := FToken;
end;

function TUdmfValueReader.ReadFloat: Single;
begin
  Result := 0;
  if not Advance then
  begin
    Warn('TScriptEngine.MustGetFloat(): Missing float'#13#10);
    Exit;
  end;
  if not TUdmfText.TryParseFloat(FRaw, Result) then
  begin
    Result := 0;
    Warn('TScriptEngine.GetFloat(): Bad numeric constant "%s"'#13#10, [FRaw]);
  end;
end;

function TUdmfValueReader.ReadInteger: Integer;
begin
  Result := 0;
  if not Advance then
  begin
    Warn('TScriptEngine.MustGetInteger(): Missing integer'#13#10);
    Exit;
  end;
  if not TUdmfText.TryParseInteger(FRaw, Result) then
  begin
    Result := 0;
    Warn('TScriptEngine.GetInteger(): Bad numeric constant "%s"'#13#10, [FRaw]);
  end;
end;

function TUdmfValueReader.ReadIntegerList: TArray<Integer>;
var
  LScanner: TScriptScanner;
  LValue: Integer;
begin
  Result := nil;
  if not Advance then
  begin
    Warn('TScriptEngine.MustGetString(): Missing string'#13#10);
    Exit;
  end;
  // the integers up to the first word that is not one
  LScanner := TScriptScanner.Create(FRaw, nil);
  try
    while LScanner.GetString and TUdmfText.TryParseInteger(LScanner.AsString, LValue) do
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := LValue;
    end;
  finally
    LScanner.Free;
  end;
end;

function TUdmfValueReader.ReadIsTrue: Boolean;
begin
  Result := ReadToken = 'TRUE';
end;

end.