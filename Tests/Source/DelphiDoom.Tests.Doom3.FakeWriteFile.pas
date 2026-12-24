{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - a fake file of the writer}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.FakeWriteFile;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Write.Intf;

type
  /// <summary>A file of the writer that keeps in memory what is written</summary>
  TFakeGameWriteFile = class(TInterfacedObject, IGameWriteFile)
  strict private
    FData: TBytes;
    FFlushes: Integer;
  public
    /// <summary>A fixed name</summary>
    function GetName: string;
    /// <summary>A fixed path</summary>
    function GetFullPath: string;
    /// <summary>The bytes written so far</summary>
    function GetLength: Int64;
    /// <summary>False</summary>
    function GetIsAppend: Boolean;
    /// <summary>Appends to <c>Data</c></summary>
    function Write(const ABytes: TBytes): Integer;
    /// <summary>Appends the bytes of the text</summary>
    function WriteText(const AText: AnsiString): Integer;
    /// <summary>Counts the call</summary>
    procedure Flush;
    /// <summary>What was written</summary>
    property Data: TBytes read FData;
    /// <summary>How many times <c>Flush</c> was called</summary>
    property Flushes: Integer read FFlushes;
  end;

implementation

function TFakeGameWriteFile.GetName: string;
begin
  Result := 'fake';
end;

function TFakeGameWriteFile.GetFullPath: string;
begin
  Result := 'fake';
end;

function TFakeGameWriteFile.GetLength: Int64;
begin
  Result := Length(FData);
end;

function TFakeGameWriteFile.GetIsAppend: Boolean;
begin
  Result := False;
end;

function TFakeGameWriteFile.Write(const ABytes: TBytes): Integer;
begin
  FData := FData + ABytes;
  Result := Length(ABytes);
end;

function TFakeGameWriteFile.WriteText(const AText: AnsiString): Integer;
begin
  Result := Write(BytesOf(AText));
end;

procedure TFakeGameWriteFile.Flush;
begin
  Inc(FFlushes);
end;

end.
