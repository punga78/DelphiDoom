{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - a builder of the DLL seen as IWadBuilder          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Dll.ClientBuilder;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Wad.Types, DelphiDoom.Wad.Intf, DelphiDoom.Wad.Dll.Intf;

type
  /// <summary>IWadBuilder on top of an IWadDllBuilder</summary>
  TWadDllClientBuilder = class(TInterfacedObject, IWadBuilder)
    strict private
      class function PointerOf(const AData: TBytes): Pointer; static;
  private
    FDll: IWadDll;
    FBuilder: IWadDllBuilder;
  public
    /// <summary>
    /// Wraps a DLL builder.
    /// </summary>
    constructor Create(const ADll: IWadDll; const ABuilder: IWadDllBuilder);
    /// <summary>
    /// Asks the DLL for the kind.
    /// </summary>
    function GetKind: TWadKind;
    /// <summary>
    /// Sets the kind in the DLL; raises EWadException if the DLL refuses it.
    /// </summary>
    procedure SetKind(AValue: TWadKind);
    /// <summary>
    /// Asks the DLL for the lump count.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    /// Fetches the name from the DLL with the two-step length and copy protocol.
    /// </summary>
    function GetLumpName(AIndex: Integer): string;
    /// <summary>
    /// Asks the DLL for the lump size and then copies the bytes into a new array.
    /// </summary>
    function GetLumpData(AIndex: Integer): TBytes;
    /// <summary>
    /// Passes the name as UTF-8 and the bytes to the DLL.
    /// </summary>
    /// <returns>The index of the new lump.</returns>
    function AddLump(const AName: string; const AData: TBytes): Integer;
    /// <summary>
    /// Passes the name and bytes to the DLL to insert before AIndex.
    /// </summary>
    procedure InsertLump(AIndex: Integer; const AName: string; const AData: TBytes);
    /// <summary>
    /// Passes the new bytes to the DLL.
    /// </summary>
    procedure ReplaceLump(AIndex: Integer; const AData: TBytes);
    /// <summary>
    /// Passes the new name as UTF-8 to the DLL.
    /// </summary>
    procedure RenameLump(AIndex: Integer; const AName: string);
    /// <summary>
    /// Asks the DLL to remove the lump.
    /// </summary>
    procedure DeleteLump(AIndex: Integer);
    /// <summary>
    /// Asks the DLL to move the lump.
    /// </summary>
    procedure MoveLump(AFromIndex, AToIndex: Integer);
    /// <summary>
    /// Asks the DLL for the index; -1 means not found.
    /// </summary>
    function IndexOf(const AName: string): Integer;
    /// <summary>
    /// Loads the lumps of a source into the DLL builder.
    /// </summary>
    /// <remarks>Raises EWadException if the source was not made by the DLL client.</remarks>
    procedure LoadFrom(const ASource: IWadSource);
    /// <summary>
    /// Asks the DLL to remove every lump.
    /// </summary>
    procedure Clear;
    /// <summary>
    /// Asks the DLL for the serialized size, then for the bytes, and trims to what was written.
    /// </summary>
    function ToBytes: TBytes;
    /// <summary>
    /// Serializes in the DLL and writes the bytes to the stream.
    /// </summary>
    procedure SaveToStream(AStream: TStream);
    /// <summary>
    /// Asks the DLL to write the file, passing the path as UTF-8.
    /// </summary>
    procedure SaveToFile(const AFileName: string);
  end;

implementation

uses
  DelphiDoom.Wad.Dll.ClientCheck, DelphiDoom.Wad.Dll.ClientSource;

const
  STheSourceWasNotMadeByTheWAD = 'The source was not made by the WAD DLL client';

class function TWadDllClientBuilder.PointerOf(const AData: TBytes): Pointer;
begin
  if Length(AData) > 0 then
    Result := @AData[0]
  else
    Result := nil;
end;

{ TWadDllClientBuilder }

constructor TWadDllClientBuilder.Create(const ADll: IWadDll; const ABuilder: IWadDllBuilder);
begin
  inherited Create;
  FDll := ADll;
  FBuilder := ABuilder;
end;

function TWadDllClientBuilder.GetKind: TWadKind;
begin
  Result := TWadKind(FBuilder.GetKind);
end;

procedure TWadDllClientBuilder.SetKind(AValue: TWadKind);
begin
  TWadDllClientCheck.Check(FDll, FBuilder.SetKind(Ord(AValue)));
end;

function TWadDllClientBuilder.GetCount: Integer;
begin
  Result := FBuilder.GetCount;
end;

function TWadDllClientBuilder.GetLumpName(AIndex: Integer): string;
begin
  Result := TWadDllClientCheck.Text(FDll,
    function(ABuffer: PAnsiChar; ABufferSize: Cardinal; out ALength: Cardinal): Integer
    begin
      Result := FBuilder.GetLumpName(AIndex, ABuffer, ABufferSize, ALength);
    end);
end;

function TWadDllClientBuilder.GetLumpData(AIndex: Integer): TBytes;
var
  LSize: Integer;
begin
  TWadDllClientCheck.Check(FDll, FBuilder.GetLumpSize(AIndex, LSize));
  SetLength(Result, LSize);
  TWadDllClientCheck.Check(FDll, FBuilder.ReadLump(AIndex, PointerOf(Result), Cardinal(LSize)));
end;

function TWadDllClientBuilder.AddLump(const AName: string; const AData: TBytes): Integer;
var
  LName: UTF8String;
begin
  LName := UTF8String(AName);
  TWadDllClientCheck.Check(FDll, FBuilder.AddLump(PAnsiChar(LName), PointerOf(AData),
    Cardinal(Length(AData)), Result));
end;

procedure TWadDllClientBuilder.InsertLump(AIndex: Integer; const AName: string; const AData: TBytes);
var
  LName: UTF8String;
begin
  LName := UTF8String(AName);
  TWadDllClientCheck.Check(FDll, FBuilder.InsertLump(AIndex, PAnsiChar(LName), PointerOf(AData),
    Cardinal(Length(AData))));
end;

procedure TWadDllClientBuilder.ReplaceLump(AIndex: Integer; const AData: TBytes);
begin
  TWadDllClientCheck.Check(FDll, FBuilder.ReplaceLump(AIndex, PointerOf(AData), Cardinal(Length(AData))));
end;

procedure TWadDllClientBuilder.RenameLump(AIndex: Integer; const AName: string);
var
  LName: UTF8String;
begin
  LName := UTF8String(AName);
  TWadDllClientCheck.Check(FDll, FBuilder.RenameLump(AIndex, PAnsiChar(LName)));
end;

procedure TWadDllClientBuilder.DeleteLump(AIndex: Integer);
begin
  TWadDllClientCheck.Check(FDll, FBuilder.DeleteLump(AIndex));
end;

procedure TWadDllClientBuilder.MoveLump(AFromIndex, AToIndex: Integer);
begin
  TWadDllClientCheck.Check(FDll, FBuilder.MoveLump(AFromIndex, AToIndex));
end;

function TWadDllClientBuilder.IndexOf(const AName: string): Integer;
var
  LName: UTF8String;
begin
  LName := UTF8String(AName);
  TWadDllClientCheck.Check(FDll, FBuilder.IndexOf(PAnsiChar(LName), Result));
end;

procedure TWadDllClientBuilder.LoadFrom(const ASource: IWadSource);
begin
  if not (ASource is TWadDllClientSource) then
    raise EWadException.Create(STheSourceWasNotMadeByTheWAD);
  TWadDllClientCheck.Check(FDll, FBuilder.LoadFrom((ASource as TWadDllClientSource).DllSource));
end;

procedure TWadDllClientBuilder.Clear;
begin
  TWadDllClientCheck.Check(FDll, FBuilder.Clear);
end;

function TWadDllClientBuilder.ToBytes: TBytes;
var
  LSize, LWritten: Cardinal;
begin
  TWadDllClientCheck.Check(FDll, FBuilder.GetSerializedSize(LSize));
  SetLength(Result, LSize);
  TWadDllClientCheck.Check(FDll, FBuilder.Serialize(PointerOf(Result), LSize, LWritten));
  SetLength(Result, LWritten);
end;

procedure TWadDllClientBuilder.SaveToStream(AStream: TStream);
var
  LBytes: TBytes;
begin
  LBytes := ToBytes;
  AStream.WriteBuffer(LBytes[0], Length(LBytes));
end;

procedure TWadDllClientBuilder.SaveToFile(const AFileName: string);
var
  LPath: UTF8String;
begin
  LPath := UTF8String(AFileName);
  TWadDllClientCheck.Check(FDll, FBuilder.SaveToFile(PAnsiChar(LPath)));
end;

end.
